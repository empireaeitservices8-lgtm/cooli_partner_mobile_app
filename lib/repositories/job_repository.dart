import '../core/network/api_exceptions.dart';
import '../models/models.dart';
import '../models/api/api_models.dart';
import 'api/driver_api_repository.dart';

abstract class JobRepository {
  Set<String> get lastCancelledBookingIds => const {};
  Future<List<Job>> getAvailableJobs({JobType? filterType});
  Future<List<Job>> getAcceptedJobs({bool isFleetOwner = false});
  Future<List<Job>> getJobHistory({JobType? filterType});
  Future<Job?> getJobById(String id);
  Future<AcceptBookingResponse?> acceptJobWithResponse(
    String jobId, {
    JobType? jobType,
  });
  Future<bool> acceptJob(String jobId);
  Future<bool> declineJob(String jobId);
}

/// Production API Implementation of JobRepository
/// Strictly queries the live backend API and returns real bookings and trips.
class ApiJobRepository implements JobRepository {
  final DriverApiRepository _api;
  Set<String> _lastCancelledBookingIds = const {};

  ApiJobRepository(this._api);

  @override
  Set<String> get lastCancelledBookingIds => _lastCancelledBookingIds;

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
    final Set<String> cancelledIds = {};
    try {
      final pollResult = await _api.getPendingBookingsPollResult();
      rawBookings.addAll(pollResult.pendingRequests);
      for (final id in pollResult.cancelledBookingIds) {
        cancelledIds.add(id);
        final digits = id.replaceAll(RegExp(r'^[^\d]+'), '');
        if (digits.isNotEmpty) cancelledIds.add(digits);
      }
    } catch (_) {}
    _lastCancelledBookingIds = cancelledIds;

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
      final st = b.status.toLowerCase();
      if (st.contains('cancel') ||
          st == 'completed' ||
          st == 'trip_completed') {
        continue;
      }
      final sId = b.id?.toString() ?? '';
      if (sId.isNotEmpty && !seenIds.contains(sId)) {
        seenIds.add(sId);
        final job = b.toJob(overrideStatus: JobStatus.available);
        if (cancelledIds.isNotEmpty && job.matchesBookingIds(cancelledIds)) {
          continue;
        }
        if (filterType == null || job.type == filterType) {
          result.add(job);
        }
      }
    }

    return result;
  }

  @override
  Future<List<Job>> getAcceptedJobs({bool isFleetOwner = false}) async {
    if (isFleetOwner) {
      final assignedLoads = await _api.getFleetAssignedLoads();
      final List<Job> accepted = [];
      final Set<String> seenIds = {};
      for (final b in assignedLoads) {
        final st = b.status.toLowerCase();
        if (st == 'cancelled' ||
            st == 'completed' ||
            st == 'trip_completed' ||
            st == 'delivered') {
          continue;
        }
        final job = b.toJob(
          overrideStatus: (st == 'trip_started' ||
                  st == 'started' ||
                  st == 'active' ||
                  st == 'traveling' ||
                  st == 'in_transit')
              ? JobStatus.active
              : JobStatus.accepted,
        );
        if (!seenIds.contains(job.id)) {
          seenIds.add(job.id);
          accepted.add(job);
        }
      }
      return accepted;
    }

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
  Future<AcceptBookingResponse?> acceptJobWithResponse(
    String jobId, {
    JobType? jobType,
  }) async {
    final cleanId = jobId.replaceAll(RegExp(r'^[^\d]+'), '');
    final numId = int.tryParse(cleanId);
    if (numId != null) {
      try {
        if (jobType == JobType.porter) {
          return await _api.acceptParcelBooking(numId);
        }
        return await _api.acceptDriverRequest(numId);
      } on ApiException {
        rethrow;
      } catch (_) {}
    }
    return null;
  }

  @override
  Future<bool> acceptJob(String jobId) async {
    final res = await acceptJobWithResponse(jobId);
    return res != null && (res.isAccepted || res.bookingId != null);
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
