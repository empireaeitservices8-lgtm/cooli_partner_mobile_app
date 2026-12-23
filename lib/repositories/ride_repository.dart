import '../models/models.dart';
import '../models/api/api_models.dart';
import 'api/driver_api_repository.dart';

abstract class RideRepository {
  Future<Ride?> getActiveRide();
  void setActiveRide(Ride ride);
  Future<Ride> updateRideState(RideState newState);
  Future<VerifyBookingOtpResponse?> verifyOtpWithResponse(String enteredOtp);
  Future<bool> verifyOtp(String enteredOtp);
  Future<CompleteBookingResponse?> completeRide({String upiId = ''});
  Future<PaymentQrModel?> getPaymentQr({String upiId = ''});
  Future<bool> ratePassenger(double rating, String? comment);
  Future<CancelBookingResponse?> cancelRide(
    String reason, {
    required int userId,
  });
  Future<CancelBookingResponse?> fetchRemoteCancellation(String rideId);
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

  Ride _applyBackendBookingAmounts(
    Ride ride,
    BookingApiModel booking, {
    required RideState newState,
  }) {
    final raw = booking.raw ?? {};
    final total = BookingApiModel.firstPositiveDouble(raw, const [
          'final_fare',
          'actual_fare',
          'total_amount',
          'total_fare',
          'fare_amount',
          'fare',
          'amount',
          'estimated_fare',
        ]) ??
        (booking.fareAmount > 0 ? booking.fareAmount : ride.totalFare);

    final rawCommission = BookingApiModel.firstNonNegativeDouble(raw, const [
      'commission',
      'platform_commission',
      'platform_fee',
      'admin_commission',
    ]);
    final rawNet = BookingApiModel.firstNonNegativeDouble(raw, const [
      'net_earnings',
      'driver_earnings',
      'partner_payout',
      'partner_earnings',
      'payout_amount',
      'net_amount',
    ]);

    final netEarnings = rawNet ??
        (rawCommission != null
            ? (total - rawCommission).clamp(0.0, double.infinity)
            : (total > 0 ? total : ride.netEarnings));
    final commission = rawCommission ??
        (total >= netEarnings ? (total - netEarnings) : ride.commission);

    final baseFare = BookingApiModel.firstPositiveDouble(
          raw,
          const ['base_fare'],
        ) ??
        (total > 0 ? (total * 0.4).roundToDouble() : ride.baseFare);
    final distanceFare = BookingApiModel.firstPositiveDouble(
          raw,
          const ['distance_fare'],
        ) ??
        (total > 0
            ? (total - baseFare).clamp(0.0, double.infinity)
            : ride.distanceFare);
    final distanceKm = BookingApiModel.firstPositiveDouble(
          raw,
          const ['distance', 'actual_distance', 'distance_travelled'],
        ) ??
        ride.distanceKm;

    return ride.copyWith(
      state: newState,
      totalFare: total,
      netEarnings: netEarnings,
      commission: commission,
      baseFare: baseFare,
      distanceFare: distanceFare,
      distanceKm: distanceKm,
      startedAt: newState == RideState.tripStarted ? DateTime.now() : ride.startedAt,
      endedAt: newState == RideState.completed ? DateTime.now() : ride.endedAt,
    );
  }

  @override
  Future<Ride> updateRideState(RideState newState) async {
    final ride = _currentRide;
    if (ride == null) {
      throw StateError('No active ride to update');
    }

    if (newState == RideState.completed) {
      await completeRide();
      return _currentRide!;
    }

    final backendStatus = _mapStateToBackendStatus(newState);
    final parsedId = _parseId(ride.id);

    BookingApiModel? updatedBooking;
    try {
      updatedBooking = await _api.updateBookingStatus(parsedId, backendStatus);
    } catch (_) {
      try {
        final trip = await _api.updateTripStatus(parsedId, {'status': backendStatus});
        final tripRaw = trip.raw;
        if (tripRaw != null) {
          updatedBooking = BookingApiModel.fromJson(tripRaw);
        }
      } catch (_) {}
    }

    if (newState == RideState.completed) {
      final fetched = await _api.getBookingById(parsedId);
      if (fetched != null &&
          (fetched.fareAmount > 0 || updatedBooking == null)) {
        updatedBooking = fetched;
      }
    }

    if (updatedBooking != null &&
        (updatedBooking.fareAmount > 0 || updatedBooking.raw != null)) {
      _currentRide = _applyBackendBookingAmounts(
        ride,
        updatedBooking,
        newState: newState,
      );
      return _currentRide!;
    }

    _currentRide = ride.copyWith(
      state: newState,
      startedAt: newState == RideState.tripStarted ? DateTime.now() : ride.startedAt,
      endedAt: newState == RideState.completed ? DateTime.now() : ride.endedAt,
    );
    return _currentRide!;
  }

  @override
  Future<CompleteBookingResponse?> completeRide({String upiId = ''}) async {
    final ride = _currentRide;
    if (ride == null) {
      throw StateError('No active ride to complete');
    }
    final parsedId = _parseId(ride.id);
    final res = await _api.completeBooking(parsedId, upiId: upiId);

    final total = res.finalAmount > 0 ? res.finalAmount : ride.totalFare;
    final commission = res.commission;
    final netEarnings = res.netEarnings > 0
        ? res.netEarnings
        : (total - commission).clamp(0.0, double.infinity);
    final baseFare = BookingApiModel.firstPositiveDouble(
          res.raw,
          const ['base_fare'],
        ) ??
        (total > 0 ? (total * 0.4).roundToDouble() : ride.baseFare);
    final distanceFare = BookingApiModel.firstPositiveDouble(
          res.raw,
          const ['distance_fare'],
        ) ??
        (total > 0
            ? (total - baseFare).clamp(0.0, double.infinity)
            : ride.distanceFare);

    _currentRide = ride.copyWith(
      state: RideState.completed,
      totalFare: total,
      netEarnings: netEarnings,
      commission: commission,
      baseFare: baseFare,
      distanceFare: distanceFare,
      endedAt: res.rideCompletedTime ?? DateTime.now(),
    );
    return res;
  }

  @override
  Future<PaymentQrModel?> getPaymentQr({String upiId = ''}) async {
    final ride = _currentRide;
    if (ride == null) {
      throw StateError('No active ride found');
    }
    final parsedId = _parseId(ride.id);
    return _api.getBookingPaymentQr(parsedId, upiId: upiId);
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

  @override
  Future<CancelBookingResponse?> fetchRemoteCancellation(String rideId) async {
    final parsedId = _parseId(rideId);
    BookingApiModel? booking = await _api.getBookingById(parsedId);
    if (booking == null) {
      try {
        final bookings = await _api.getBookings();
        booking = bookings
            .where((b) => b.id?.toString() == parsedId.toString())
            .firstOrNull;
      } catch (_) {}
    }
    if (booking == null) return null;

    final statusLower = booking.status.toLowerCase();
    if (!statusLower.contains('cancel')) return null;

    final raw = booking.raw ?? {};
    final reason = (raw['cancellation_reason'] ??
            raw['cancel_reason'] ??
            raw['reason'] ??
            '')
        .toString()
        .trim();
    final message = (raw['message'] ?? raw['detail'] ?? '').toString().trim();

    _currentRide = _currentRide?.copyWith(state: RideState.cancelled);
    return CancelBookingResponse(
      reason: reason == 'null' ? '' : reason,
      message: message == 'null' ? '' : message,
    );
  }
}
