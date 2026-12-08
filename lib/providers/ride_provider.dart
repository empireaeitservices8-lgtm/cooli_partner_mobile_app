import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/network/api_exceptions.dart';
import '../models/models.dart';
import '../models/api/api_models.dart';
import '../services/user_preferences_service.dart';
import 'app_providers.dart';
import 'auth_provider.dart';
import 'job_provider.dart';
import 'partner_provider.dart';

class RideStateWrapper {
  final Ride? ride;
  final bool isLoading;
  final String? error;
  final bool otpVerified;
  final VerifyBookingOtpResponse? lastOtpResponse;

  const RideStateWrapper({
    this.ride,
    this.isLoading = false,
    this.error,
    this.otpVerified = false,
    this.lastOtpResponse,
  });

  RideStateWrapper copyWith({
    Ride? ride,
    bool clearRide = false,
    bool? isLoading,
    String? error,
    bool? otpVerified,
    VerifyBookingOtpResponse? lastOtpResponse,
  }) {
    return RideStateWrapper(
      ride: clearRide ? null : (ride ?? this.ride),
      isLoading: isLoading ?? this.isLoading,
      error: error,
      otpVerified: otpVerified ?? this.otpVerified,
      lastOtpResponse: lastOtpResponse ?? this.lastOtpResponse,
    );
  }
}

class RideNotifier extends StateNotifier<RideStateWrapper> {
  final Ref ref;

  RideNotifier(this.ref) : super(const RideStateWrapper()) {
    _syncFromJobsState(ref.read(jobsNotifierProvider));
    ref.listen<JobsState>(jobsNotifierProvider, (prev, next) {
      _syncFromJobsState(next);
    });
  }

  void _syncFromJobsState(JobsState jobsState) {
    final current = state.ride;

    final acceptedRide = jobsState.acceptedJobs
        .where((j) => j.type == JobType.ride)
        .firstOrNull;
    final availableRide = jobsState.availableJobs
        .where((j) => j.type == JobType.ride)
        .firstOrNull;

    if (acceptedRide != null && (current == null || current.id == acceptedRide.id)) {
      final keepState = (current != null && current.id == acceptedRide.id)
          ? current.state
          : RideState.accepted;
      setRideFromJob(acceptedRide, overrideState: keepState);
    } else if (availableRide != null && current == null) {
      setRideFromJob(availableRide, overrideState: RideState.accepted);
    }
  }

  void setRideFromJob(Job bookingJob, {RideState? overrideState}) {
    final mapped = bookingJob.toRide(overrideState: overrideState);
    ref.read(rideRepositoryProvider).setActiveRide(mapped);
    state = state.copyWith(
      ride: mapped,
      isLoading: false,
      error: null,
      otpVerified: mapped.state.index >= RideState.tripStarted.index,
    );
  }

  Future<void> advanceToNextState() async {
    final current = state.ride;
    if (current == null) return;

    RideState next;
    switch (current.state) {
      case RideState.requested:
        next = RideState.accepted;
        break;
      case RideState.accepted:
        next = RideState.navigatingToPickup;
        break;
      case RideState.navigatingToPickup:
        next = RideState.arrivedAtPickup;
        break;
      case RideState.arrivedAtPickup:
        next = RideState.passengerPicked;
        break;
      case RideState.passengerPicked:
        next = RideState.tripStarted;
        break;
      case RideState.tripStarted:
        next = RideState.inProgress;
        break;
      case RideState.inProgress:
        next = RideState.arrivedAtDestination;
        break;
      case RideState.arrivedAtDestination:
        next = RideState.completed;
        break;
      case RideState.completed:
        next = RideState.paymentReceived;
        break;
      case RideState.paymentReceived:
        next = RideState.rated;
        break;
      case RideState.rated:
      case RideState.cancelled:
        return;
    }

    state = state.copyWith(isLoading: true);
    ref.read(rideRepositoryProvider).setActiveRide(current);
    final updated =
        await ref.read(rideRepositoryProvider).updateRideState(next);
    state = state.copyWith(ride: updated, isLoading: false);
  }

  Future<bool> verifyOtp(String otp) async {
    state = state.copyWith(isLoading: true, error: null);
    if (state.ride != null) {
      ref.read(rideRepositoryProvider).setActiveRide(state.ride!);
    }
    try {
      final res = await ref.read(rideRepositoryProvider).verifyOtpWithResponse(otp);
      if (res == null || !res.isStarted) {
        state = state.copyWith(
          isLoading: false,
          error: (res != null && res.message.isNotEmpty)
              ? res.message
              : 'Could not verify the trip PIN with the backend.',
          lastOtpResponse: res,
        );
        return false;
      }

      final updated = state.ride!.copyWith(
        state: RideState.tripStarted,
        startedAt: res.rideStartedTime ?? DateTime.now(),
      );
      state = state.copyWith(
        ride: updated,
        isLoading: false,
        otpVerified: true,
        lastOtpResponse: res,
      );
      return true;
    } catch (error) {
      final msg = error is ApiException
          ? error.message
          : 'Could not verify the trip PIN: $error';
      state = state.copyWith(
        isLoading: false,
        error: msg,
      );
      return false;
    }
  }

  Future<void> ratePassenger(double rating, String? comment) async {
    state = state.copyWith(isLoading: true);
    if (state.ride != null) {
      ref.read(rideRepositoryProvider).setActiveRide(state.ride!);
    }
    await ref.read(rideRepositoryProvider).ratePassenger(rating, comment);
    final updated =
        await ref.read(rideRepositoryProvider).updateRideState(RideState.rated);
    state = state.copyWith(ride: updated, isLoading: false);
  }

  Future<CancelBookingResponse?> cancelRide(String reason) async {
    state = state.copyWith(isLoading: true, error: null);
    final currentRide = state.ride;
    if (currentRide != null) {
      ref.read(rideRepositoryProvider).setActiveRide(currentRide);
    }
    try {
      int? userId = ref.read(authNotifierProvider).lastAuthResponse?.userId;
      if (userId == null) {
        final saved = await UserPreferencesService.getSavedAuthDetails();
        userId = saved['user_id'] as int?;
      }
      if (userId == null) {
        try {
          final profile =
              await ref.read(driverApiRepositoryProvider).getDriverProfile();
          userId = profile.userId;
        } catch (_) {}
      }
      userId ??= int.tryParse(ref.read(partnerNotifierProvider).partner.id);
      if (userId == null) {
        state = state.copyWith(
          isLoading: false,
          error: 'User ID not found. Please log in again.',
        );
        return null;
      }

      final res = await ref
          .read(rideRepositoryProvider)
          .cancelRide(reason, userId: userId);
      final updated = currentRide?.copyWith(state: RideState.cancelled);
      if (currentRide != null) {
        ref.read(jobsNotifierProvider.notifier).clearLocallyAccepted(currentRide.id);
        ref.read(jobsNotifierProvider.notifier).loadJobs();
      }
      state = state.copyWith(ride: updated, isLoading: false);
      return res;
    } catch (error) {
      final msg = error is ApiException
          ? error.message
          : 'Could not cancel ride: $error';
      state = state.copyWith(isLoading: false, error: msg);
      return null;
    }
  }

  void resetRide() {
    final current = state.ride;
    if (current != null) {
      final reset = current.copyWith(state: RideState.accepted);
      ref.read(rideRepositoryProvider).setActiveRide(reset);
      state = RideStateWrapper(ride: reset);
    } else {
      state = const RideStateWrapper();
    }
  }
}

final rideNotifierProvider =
    StateNotifierProvider<RideNotifier, RideStateWrapper>((ref) {
  return RideNotifier(ref);
});
