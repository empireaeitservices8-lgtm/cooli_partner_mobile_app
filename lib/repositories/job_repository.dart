import '../models/models.dart';
import '../models/api/api_models.dart';
import '../services/mock_data.dart';
import 'api/driver_api_repository.dart';

abstract class JobRepository {
  Future<List<Job>> getAvailableJobs({JobType? filterType});
  Future<List<Job>> getAcceptedJobs();
  Future<List<Job>> getJobHistory({JobType? filterType});
  Future<Job?> getJobById(String id);
  Future<bool> acceptJob(String jobId);
  Future<bool> declineJob(String jobId);
}

/// Production API Implementation of JobRepository
/// Strictly queries the live backend API and returns real bookings and trips.
class ApiJobRepository implements JobRepository {
  final DriverApiRepository _api;

  ApiJobRepository(this._api);

  @override
  Future<List<Job>> getAvailableJobs({JobType? filterType}) async {
    final List<BookingApiModel> rawBookings = [];

    // 1. Fetch from dedicated role endpoints matching Mohammed Nabeel's backend routes
    if (filterType == JobType.ride) {
      rawBookings.addAll(await _api.getRiderBookings());
    } else if (filterType == JobType.porter) {
      rawBookings.addAll(await _api.getParcelBookings());
    } else if (filterType == JobType.truck) {
      rawBookings.addAll(await _api.getTruckBookings());
    } else {
      // Unfiltered / Fleet Owner -> fetch all active role categories
      rawBookings.addAll(await _api.getRiderBookings());
      rawBookings.addAll(await _api.getParcelBookings());
      rawBookings.addAll(await _api.getTruckBookings());
    }

    // 2. Also check general pending requests and bookings
    try {
      final pending = await _api.getPendingBookings();
      rawBookings.addAll(pending);
    } catch (_) {}

    try {
      final all = await _api.getBookings();
      for (final b in all) {
        final st = b.status.toLowerCase();
        if (st == 'pending' || st == 'requested') {
          rawBookings.add(b);
        }
      }
    } catch (_) {}

    final Set<String> seenIds = {};
    final List<Job> result = [];

    for (final b in rawBookings) {
      final sId = b.id?.toString() ?? '';
      if (sId.isNotEmpty && !seenIds.contains(sId)) {
        seenIds.add(sId);
        final job = b.toJob(overrideStatus: JobStatus.available);
        if (filterType == null || job.type == filterType) {
          result.add(job);
        }
      }
    }

    return result;
  }

  @override
  Future<List<Job>> getAcceptedJobs() async {
    final List<BookingApiModel> allBookings = [];
    try {
      allBookings.addAll(await _api.getRiderBookings());
    } catch (_) {}
    try {
      allBookings.addAll(await _api.getParcelBookings());
    } catch (_) {}
    try {
      allBookings.addAll(await _api.getTruckBookings());
    } catch (_) {}
    try {
      allBookings.addAll(await _api.getBookings());
    } catch (_) {}

    final List<Job> accepted = [];
    final Set<String> seenIds = {};

    for (final b in allBookings) {
      final st = b.status.toLowerCase();
      if (st == 'accepted' ||
          st == 'driver_assigned' ||
          st == 'driver_arriving' ||
          st == 'driver_arrived' ||
          st == 'trip_started' ||
          st == 'active' ||
          st == 'started') {
        final job = b.toJob(
          overrideStatus: (st == 'trip_started' || st == 'started' || st == 'active')
              ? JobStatus.active
              : JobStatus.accepted,
        );
        if (!seenIds.contains(job.id)) {
          seenIds.add(job.id);
          accepted.add(job);
        }
      }
    }

    // Also include active trips from /api/trips/
    try {
      final trips = await _api.getTrips();
      for (final t in trips) {
        final st = t.status.toLowerCase();
        if (st == 'started' || st == 'active' || st == 'driver_arrived') {
          final job = t.toJob();
          if (job != null && !seenIds.contains(job.id)) {
            seenIds.add(job.id);
            accepted.add(job);
          }
        }
      }
    } catch (_) {}

    return accepted;
  }

  @override
  Future<List<Job>> getJobHistory({JobType? filterType}) async {
    final List<BookingApiModel> allBookings = [];
    try {
      if (filterType == JobType.ride) {
        allBookings.addAll(await _api.getRiderBookings());
      } else if (filterType == JobType.porter) {
        allBookings.addAll(await _api.getParcelBookings());
      } else if (filterType == JobType.truck) {
        allBookings.addAll(await _api.getTruckBookings());
      } else {
        allBookings.addAll(await _api.getRiderBookings());
        allBookings.addAll(await _api.getParcelBookings());
        allBookings.addAll(await _api.getTruckBookings());
      }
    } catch (_) {}

    try {
      allBookings.addAll(await _api.getBookings());
    } catch (_) {}

    final List<Job> history = [];
    final Set<String> seenIds = {};

    for (final b in allBookings) {
      final st = b.status.toLowerCase();
      if (st == 'completed' || st == 'trip_completed') {
        final job = b.toJob(overrideStatus: JobStatus.completed);
        if (filterType == null || job.type == filterType) {
          if (!seenIds.contains(job.id)) {
            seenIds.add(job.id);
            history.add(job);
          }
        }
      }
    }

    try {
      final trips = await _api.getTrips();
      for (final t in trips) {
        if (t.status.toLowerCase() == 'completed') {
          final job = t.toJob(overrideStatus: JobStatus.completed);
          if (job != null && !seenIds.contains(job.id)) {
            if (filterType == null || job.type == filterType) {
              seenIds.add(job.id);
              history.add(job);
            }
          }
        }
      }
    } catch (_) {}

    return history;
  }

  @override
  Future<Job?> getJobById(String id) async {
    final cleanId = id.replaceAll(RegExp(r'^[^\d]+'), '');
    final numId = int.tryParse(cleanId);
    if (numId != null) {
      try {
        final bookings = await _api.getBookings();
        final b = bookings.where((item) => item.id == numId).firstOrNull;
        if (b != null) return b.toJob();
      } catch (_) {}
    }
    return null;
  }

  @override
  Future<bool> acceptJob(String jobId) async {
    final cleanId = jobId.replaceAll(RegExp(r'^[^\d]+'), '');
    final numId = int.tryParse(cleanId);
    if (numId != null) {
      try {
        final ok = await _api.acceptBooking(numId);
        if (ok) return true;
      } catch (_) {}
      try {
        await _api.updateBookingStatus(numId, 'accepted');
        return true;
      } catch (_) {}
    }
    return false;
  }

  @override
  Future<bool> declineJob(String jobId) async {
    final cleanId = jobId.replaceAll(RegExp(r'^[^\d]+'), '');
    final numId = int.tryParse(cleanId);
    if (numId != null) {
      try {
        return await _api.rejectBooking(numId);
      } catch (_) {}
    }
    return false;
  }
}

class MockJobRepository implements JobRepository {
  final List<Job> _jobs = List.from(MockData.availableJobs);
  final List<Job> _accepted = [];
  final List<Job> _history = [];

  @override
  Future<List<Job>> getAvailableJobs({JobType? filterType}) async {
    await Future.delayed(const Duration(milliseconds: 300));
    if (filterType == null) {
      return _jobs.where((j) => j.status == JobStatus.available).toList();
    }
    return _jobs.where((j) => j.status == JobStatus.available && j.type == filterType).toList();
  }

  @override
  Future<List<Job>> getAcceptedJobs() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return _accepted;
  }

  @override
  Future<List<Job>> getJobHistory({JobType? filterType}) async {
    await Future.delayed(const Duration(milliseconds: 300));
    if (_history.isEmpty) {
      // Seed initial history
      _history.addAll([
        Job(
          id: 'hist-01',
          type: JobType.ride,
          status: JobStatus.completed,
          pickup: MockData.locKochi,
          destination: MockData.locErnakulam,
          distanceKm: 12.4,
          estimatedMinutes: 28,
          grossFare: 420.0,
          netEarnings: 380.0,
          customerName: 'Anand Nair',
          customerPhone: '+91 94471 20984',
          customerRating: 4.8,
          vehicleRequired: 'Hatchback',
          createdAt: DateTime.now().subtract(const Duration(days: 1)),
          completedAt: DateTime.now().subtract(const Duration(days: 1)),
        ),
        Job(
          id: 'hist-02',
          type: JobType.porter,
          status: JobStatus.completed,
          pickup: MockData.locKochi,
          destination: MockData.locKakkanad,
          distanceKm: 16.8,
          estimatedMinutes: 38,
          grossFare: 950.0,
          netEarnings: 850.0,
          customerName: 'TechSolutions Hub',
          customerPhone: '+91 98460 77123',
          customerRating: 4.9,
          vehicleRequired: 'Tata Ace',
          packageDetails: 'Electronics & Servers',
          weightKg: 120.0,
          createdAt: DateTime.now().subtract(const Duration(days: 2)),
          completedAt: DateTime.now().subtract(const Duration(days: 2)),
        ),
        Job(
          id: 'hist-03',
          type: JobType.truck,
          status: JobStatus.completed,
          pickup: MockData.locKochi,
          destination: MockData.locThrissur,
          distanceKm: 78.5,
          estimatedMinutes: 120,
          grossFare: 3900.0,
          netEarnings: 3500.0,
          customerName: 'Kerala Agro Exporters',
          customerPhone: '+91 97455 33412',
          customerRating: 4.8,
          vehicleRequired: 'Mini Truck',
          packageDetails: 'Fresh produce crates',
          weightKg: 1000.0,
          createdAt: DateTime.now().subtract(const Duration(days: 4)),
          completedAt: DateTime.now().subtract(const Duration(days: 4)),
        ),
      ]);
    }

    if (filterType == null) return _history;
    return _history.where((j) => j.type == filterType).toList();
  }

  @override
  Future<Job?> getJobById(String id) async {
    await Future.delayed(const Duration(milliseconds: 200));
    try {
      return _jobs.firstWhere((j) => j.id == id);
    } catch (_) {
      try {
        return _accepted.firstWhere((j) => j.id == id);
      } catch (_) {
        return null;
      }
    }
  }

  @override
  Future<bool> acceptJob(String jobId) async {
    await Future.delayed(const Duration(milliseconds: 400));
    final index = _jobs.indexWhere((j) => j.id == jobId);
    if (index != -1) {
      final updated = _jobs[index].copyWith(
        status: JobStatus.accepted,
        acceptedAt: DateTime.now(),
      );
      _jobs.removeAt(index);
      _accepted.add(updated);
      return true;
    }
    return false;
  }

  @override
  Future<bool> declineJob(String jobId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _jobs.removeWhere((j) => j.id == jobId);
    return true;
  }
}
