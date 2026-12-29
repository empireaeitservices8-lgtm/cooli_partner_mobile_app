import 'dart:convert';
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
  final CompleteBookingResponse? lastCompleteResponse;
  final PaymentQrModel? lastPaymentQr;
  final String? remoteCancelMessage;

  const RideStateWrapper({
    this.ride,
    this.isLoading = false,
    this.error,
    this.otpVerified = false,
    this.lastOtpResponse,
    this.lastCompleteResponse,
    this.lastPaymentQr,
    this.remoteCancelMessage,
  });

  RideStateWrapper copyWith({
    Ride? ride,
    bool clearRide = false,
    bool? isLoading,
    String? error,
    bool? otpVerified,
    VerifyBookingOtpResponse? lastOtpResponse,
    CompleteBookingResponse? lastCompleteResponse,
    PaymentQrModel? lastPaymentQr,
    String? remoteCancelMessage,
    bool clearRemoteCancelMessage = false,
  }) {
    return RideStateWrapper(
      ride: clearRide ? null : (ride ?? this.ride),
      isLoading: isLoading ?? this.isLoading,
      error: error,
      otpVerified: otpVerified ?? this.otpVerified,
      lastOtpResponse: lastOtpResponse ?? this.lastOtpResponse,
      lastCompleteResponse: lastCompleteResponse ?? this.lastCompleteResponse,
      lastPaymentQr: lastPaymentQr ?? this.lastPaymentQr,
      remoteCancelMessage: clearRemoteCancelMessage
          ? null
          : (remoteCancelMessage ?? this.remoteCancelMessage),
    );
  }
}

class RideNotifier extends StateNotifier<RideStateWrapper> {
  final Ref ref;
  bool _isCheckingRemoteCancel = false;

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

    if (current != null &&
        current.state != RideState.cancelled &&
        current.state.index < RideState.completed.index &&
        acceptedRide?.id != current.id) {
      final isCancelledInHistory = jobsState.historyJobs.any(
        (j) => j.id == current.id && j.status == JobStatus.cancelled,
      );
      if (isCancelledInHistory) {
        state = state.copyWith(
          ride: current.copyWith(state: RideState.cancelled),
        );
        return;
      }
    }

    if (acceptedRide != null && (current == null || current.id == acceptedRide.id)) {
      final keepState = (current != null && current.id == acceptedRide.id)
          ? current.state
          : RideState.accepted;
      setRideFromJob(acceptedRide, overrideState: keepState);
    } else if (jobsState.hasLoadedFromBackend &&
        acceptedRide == null &&
        current != null &&
        current.state != RideState.cancelled &&
        current.state.index < RideState.completed.index) {
      state = state.copyWith(clearRide: true);
    }
  }

  void clearRide() {
    state = const RideStateWrapper();
  }

  void setRideFromJob(Job bookingJob, {RideState? overrideState}) {
    final mapped = bookingJob.toRide(overrideState: overrideState);
    ref.read(rideRepositoryProvider).setActiveRide(mapped);
    state = state.copyWith(
      ride: mapped,
      isLoading: false,
      error: null,
      otpVerified: mapped.state.index >= RideState.tripStarted.index,
      clearRemoteCancelMessage: true,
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

    state = state.copyWith(isLoading: true, error: null);
    ref.read(rideRepositoryProvider).setActiveRide(current);
    if (next == RideState.completed) {
      try {
        final upiId = await _resolveDriverUpiId();
        final completeRes =
            await ref.read(rideRepositoryProvider).completeRide(upiId: upiId);
        final updated = await ref.read(rideRepositoryProvider).getActiveRide();
        ref.read(jobsNotifierProvider.notifier).clearLocallyAccepted(current.id);
        ref.read(jobsNotifierProvider.notifier).loadJobs();
        state = state.copyWith(
          ride: updated ?? current.copyWith(state: RideState.completed),
          lastCompleteResponse: completeRes,
          lastPaymentQr: completeRes?.paymentQr,
          isLoading: false,
          error: null,
        );
      } catch (error) {
        final msg = error is ApiException
            ? error.message
            : 'Could not complete ride: $error';
        state = state.copyWith(isLoading: false, error: msg);
      }
      return;
    }

    final updated =
        await ref.read(rideRepositoryProvider).updateRideState(next);
    state = state.copyWith(ride: updated, isLoading: false);
  }

  Future<String> _resolveDriverUpiId() async {
    String upiId = state.lastPaymentQr?.upiId ??
        state.lastCompleteResponse?.paymentQr?.upiId ??
        '';
    if (upiId.isEmpty) {
      final saved = await UserPreferencesService.getSavedAuthDetails();
      final rawJsonStr = saved['raw_json'] as String?;
      if (rawJsonStr != null && rawJsonStr.isNotEmpty) {
        try {
          final decoded = jsonDecode(rawJsonStr);
          if (decoded is Map) {
            upiId = decoded['upi_id']?.toString().trim() ?? '';
          }
        } catch (_) {}
      }
    }
    if (upiId.isEmpty) {
      try {
        final profile =
            await ref.read(driverApiRepositoryProvider).getDriverProfile();
        upiId = profile.upiId?.trim() ?? '';
      } catch (_) {}
    }
    return upiId;
  }

  Future<PaymentQrModel?> fetchPaymentQr() async {
    final current = state.ride;
    if (current != null) {
      ref.read(rideRepositoryProvider).setActiveRide(current);
    }
    state = state.copyWith(isLoading: true, error: null);
    try {
      final upiId = await _resolveDriverUpiId();
      final qr = await ref.read(rideRepositoryProvider).getPaymentQr(upiId: upiId);
      state = state.copyWith(
        lastPaymentQr: qr,
        isLoading: false,
        error: null,
      );
      return qr;
    } catch (error) {
      final msg = error is ApiException
          ? error.message
          : 'Could not fetch payment QR: $error';
      state = state.copyWith(isLoading: false, error: msg);
      return null;
    }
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

  void clearActiveRide() {
    state = const RideStateWrapper();
  }

  Future<String?> checkRemoteCancellation({String? fallbackMessage}) async {
    final current = state.ride;
    if (current == null ||
        current.state == RideState.cancelled ||
        current.state.index >= RideState.completed.index ||
        _isCheckingRemoteCancel) {
      return null;
    }

    _isCheckingRemoteCancel = true;
    try {
      final cancelInfo =
          await ref.read(rideRepositoryProvider).fetchRemoteCancellation(current.id);
      if (cancelInfo != null) {
        final msg = cancelInfo.reason.isNotEmpty
            ? 'Ride cancelled by customer: ${cancelInfo.reason}'
            : (cancelInfo.message.isNotEmpty
                ? cancelInfo.message
                : (fallbackMessage != null && fallbackMessage.isNotEmpty
                    ? fallbackMessage
                    : 'Customer cancelled the ride.'));
        ref.read(jobsNotifierProvider.notifier).clearLocallyAccepted(current.id);
        ref.read(jobsNotifierProvider.notifier).loadJobs();
        state = state.copyWith(
          ride: current.copyWith(state: RideState.cancelled),
          remoteCancelMessage: msg,
          isLoading: false,
        );
        return msg;
      }
    } catch (_) {
    } finally {
      _isCheckingRemoteCancel = false;
    }
    return null;
  }

  void notifyRemoteCancelled(String message) {
    final current = state.ride;
    if (current == null ||
        current.state == RideState.cancelled ||
        current.state.index >= RideState.completed.index) {
      return;
    }
    ref.read(jobsNotifierProvider.notifier).clearLocallyAccepted(current.id);
    ref.read(jobsNotifierProvider.notifier).loadJobs();
    state = state.copyWith(
      ride: current.copyWith(state: RideState.cancelled),
      remoteCancelMessage: message,
      isLoading: false,
    );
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
