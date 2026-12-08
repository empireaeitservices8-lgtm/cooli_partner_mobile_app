import '../models/models.dart';
import '../models/api/api_models.dart';
import 'api/driver_api_repository.dart';

abstract class RideRepository {
  Future<Ride?> getActiveRide();
  void setActiveRide(Ride ride);
  Future<Ride> updateRideState(RideState newState);
  Future<VerifyBookingOtpResponse?> verifyOtpWithResponse(String enteredOtp);
  Future<bool> verifyOtp(String enteredOtp);
  Future<bool> ratePassenger(double rating, String? comment);
  Future<CancelBookingResponse?> cancelRide(
    String reason, {
    required int userId,
  });
}

class ApiRideRepository implements RideRepository {
  final DriverApiRepository _api;
  Ride? _currentRide;

  ApiRideRepository(this._api);

  dynamic _parseId(String id) {
    final clean = id.replaceAll(RegExp(r'^[^\d]+'), '');
    return int.tryParse(clean) ?? id;
  }

  String _mapStateToBackendStatus(RideState state) {
    return switch (state) {
      RideState.requested => 'pending',
      RideState.accepted => 'accepted',
      RideState.navigatingToPickup => 'driver_arriving',
      RideState.arrivedAtPickup => 'driver_arrived',
      RideState.passengerPicked => 'trip_started',
      RideState.tripStarted || RideState.inProgress => 'trip_started',
      RideState.arrivedAtDestination => 'arrived_destination',
      RideState.completed || RideState.paymentReceived || RideState.rated => 'completed',
      RideState.cancelled => 'cancelled',
    };
  }

  @override
  Future<Ride?> getActiveRide() async {
    if (_currentRide != null) return _currentRide;
    try {
      final bookings = await _api.getRiderBookings();
      for (final b in bookings) {
        final st = b.status.toLowerCase();
        if (st == 'accepted' ||
            st == 'driver_assigned' ||
            st == 'driver_arriving' ||
            st == 'driver_arrived' ||
            st == 'trip_started' ||
            st == 'started' ||
            st == 'active') {
          _currentRide = b.toJob().toRide();
          return _currentRide;
        }
      }
    } catch (_) {}
    return _currentRide;
  }

  @override
  void setActiveRide(Ride ride) {
    _currentRide = ride;
  }

  @override
  Future<Ride> updateRideState(RideState newState) async {
    final ride = _currentRide;
    if (ride == null) {
      throw StateError('No active ride to update');
    }

    final backendStatus = _mapStateToBackendStatus(newState);
    final parsedId = _parseId(ride.id);

    try {
      await _api.updateBookingStatus(parsedId, backendStatus);
    } catch (_) {
      try {
        await _api.updateTripStatus(parsedId, {'status': backendStatus});
      } catch (_) {}
    }

    _currentRide = ride.copyWith(
      state: newState,
      startedAt: newState == RideState.tripStarted ? DateTime.now() : ride.startedAt,
      endedAt: newState == RideState.completed ? DateTime.now() : ride.endedAt,
    );
    return _currentRide!;
  }

  @override
  Future<VerifyBookingOtpResponse?> verifyOtpWithResponse(
      String enteredOtp) async {
    final ride = _currentRide;
    if (ride == null) return null;
    final parsedId = _parseId(ride.id);

    final res = await _api.verifyBookingOtp(parsedId, enteredOtp);
    if (res.isStarted) {
      _currentRide = ride.copyWith(
        state: RideState.tripStarted,
        startedAt: res.rideStartedTime ?? DateTime.now(),
      );
    }
    return res;
  }

  @override
  Future<bool> verifyOtp(String enteredOtp) async {
    final res = await verifyOtpWithResponse(enteredOtp);
    return res != null && res.isStarted;
  }

  @override
  Future<bool> ratePassenger(double rating, String? comment) async {
    final ride = _currentRide;
    if (ride == null) return false;
    final parsedId = _parseId(ride.id);
    try {
      await _api.submitRating({
        'booking': parsedId,
        'rating': rating,
        if (comment != null && comment.isNotEmpty) 'comment': comment,
      });
    } catch (_) {}
    _currentRide = ride.copyWith(state: RideState.rated);
    return true;
  }

  @override
  Future<CancelBookingResponse?> cancelRide(
    String reason, {
    required int userId,
  }) async {
    final ride = _currentRide;
    if (ride == null) return null;
    final parsedId = _parseId(ride.id);
    final res = await _api.cancelBooking(
      parsedId,
      userId: userId,
      reason: reason,
    );
    _currentRide = ride.copyWith(state: RideState.cancelled);
    return res;
  }
}
