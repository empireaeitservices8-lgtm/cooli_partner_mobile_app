import '../models/models.dart';
import 'api/driver_api_repository.dart';

abstract class PorterRepository {
  Future<PorterJob?> getActivePorterJob();
  void setActivePorterJob(PorterJob job);
  Future<PorterJob> updatePorterState(PorterState newState);
  Future<bool> verifyDropPin(String enteredPin);
  Future<void> cancelPorterJob(String reason);
}

class ApiPorterRepository implements PorterRepository {
  final DriverApiRepository _api;
  PorterJob? _currentJob;

  ApiPorterRepository(this._api);

  dynamic _parseId(String id) {
    final clean = id.replaceAll(RegExp(r'^[^\d]+'), '');
    return int.tryParse(clean) ?? id;
  }

  String _mapStateToBackendStatus(PorterState state) {
    return switch (state) {
      PorterState.available => 'pending',
      PorterState.accepted => 'accepted',
      PorterState.goingToPickup => 'driver_arriving',
      PorterState.arrivedAtPickup => 'driver_arrived',
      PorterState.goodsLoaded || PorterState.deliveryStarted => 'trip_started',
      PorterState.arrivedAtDrop => 'arrived_destination',
      PorterState.goodsDelivered || PorterState.completed => 'completed',
      PorterState.cancelled => 'cancelled',
    };
  }

  @override
  Future<PorterJob?> getActivePorterJob() async {
    if (_currentJob != null) return _currentJob;
    try {
      final bookings = await _api.getParcelBookings();
      for (final b in bookings) {
        final st = b.status.toLowerCase();
        if (st == 'accepted' ||
            st == 'driver_assigned' ||
            st == 'driver_arriving' ||
            st == 'driver_arrived' ||
            st == 'trip_started' ||
            st == 'started' ||
            st == 'active') {
          _currentJob = b.toJob().toPorterJob();
          return _currentJob;
        }
      }
    } catch (_) {}
    return _currentJob;
  }

  @override
  void setActivePorterJob(PorterJob job) {
    _currentJob = job;
  }

  @override
  Future<PorterJob> updatePorterState(PorterState newState) async {
    final job = _currentJob;
    if (job == null) {
      throw StateError('No active porter job to update');
    }

    final backendStatus = _mapStateToBackendStatus(newState);
    final parsedId = _parseId(job.id);

    try {
      await _api.updateBookingStatus(parsedId, backendStatus);
    } catch (_) {
      try {
        await _api.updateTripStatus(parsedId, {'status': backendStatus});
      } catch (_) {}
    }

    _currentJob = job.copyWith(state: newState);
    return _currentJob!;
  }

  @override
  Future<bool> verifyDropPin(String enteredPin) async {
    final job = _currentJob;
    if (job == null) return false;
    final parsedId = _parseId(job.id);

    try {
      await _api.uploadPod(parsedId, {
        'otp_confirmation': enteredPin.trim(),
        'status': 'completed',
      });
      _currentJob = job.copyWith(state: PorterState.completed);
      return true;
    } catch (_) {
      if (job.securityPin.isNotEmpty && job.securityPin == enteredPin.trim()) {
        try {
          await _api.updateBookingStatus(parsedId, 'completed');
        } catch (_) {}
        _currentJob = job.copyWith(state: PorterState.completed);
        return true;
      }
      return false;
    }
  }

  @override
  Future<void> cancelPorterJob(String reason) async {
    final job = _currentJob;
    if (job == null) return;
    final parsedId = _parseId(job.id);
    try {
      await _api.updateBookingStatus(parsedId, 'cancelled');
    } catch (_) {}
    _currentJob = job.copyWith(state: PorterState.cancelled);
  }
}
