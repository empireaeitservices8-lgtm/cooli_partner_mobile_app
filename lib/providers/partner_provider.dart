import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/network/api_logger.dart';
import '../core/network/connectivity_provider.dart';
import '../models/models.dart';
import '../models/api/auth_api_models.dart';
import '../repositories/auth_repository.dart';
import '../services/user_preferences_service.dart';
import 'app_providers.dart';
import 'vehicle_provider.dart';
import 'job_provider.dart';
import 'location_provider.dart';
import 'porter_provider.dart';
import 'ride_provider.dart';

Partner _emptyPartner() => Partner(
      id: '',
      name: '',
      phone: '',
      email: '',
      avatarUrl: '',
      rating: 0.0,
      totalRatings: 0,
      completedJobs: 0,
      isOnline: false,
      status: PartnerStatus.pendingVerification,
      workPreference: WorkPreference.rides,
      role: PartnerRole.rider,
      city: '',
      joinedAt: DateTime.now(),
    );

class PartnerState {
  final Partner partner;
  final bool isLoading;
  final String? error;

  const PartnerState({
    required this.partner,
    this.isLoading = false,
    this.error,
  });

  PartnerState copyWith({
    Partner? partner,
    bool? isLoading,
    String? error,
  }) {
    return PartnerState(
      partner: partner ?? this.partner,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class PartnerNotifier extends StateNotifier<PartnerState> {
  final Ref ref;
  bool _hasUserToggledOnline = false;
  bool _isTogglingOnline = false;
  bool _isLoadingProfile = false;

  PartnerNotifier(this.ref)
      : super(PartnerState(partner: _emptyPartner(), isLoading: true)) {
    loadProfile();
  }

  bool get _hasActiveTripSession {
    final activeRide = ref.read(rideNotifierProvider).ride;
    if (activeRide != null &&
        activeRide.state != RideState.completed &&
        activeRide.state != RideState.cancelled) {
      return true;
    }
    final activePorter = ref.read(porterNotifierProvider).job;
    if (activePorter != null && activePorter.state != PorterState.completed) {
      return true;
    }
    final acceptedJobs = ref.read(jobsNotifierProvider).acceptedJobs;
    return acceptedJobs.any(
      (j) =>
          (j.type == JobType.ride || j.type == JobType.porter) &&
          (j.status == JobStatus.accepted || j.status == JobStatus.active),
    );
  }

  Partner _resolveEffectivePartner(Partner source) {
    if (source.role == PartnerRole.fleetOwner) {
      return source.copyWith(isOnline: true);
    }
    if (_hasUserToggledOnline) {
      return source.copyWith(isOnline: state.partner.isOnline);
    }
    if (_hasActiveTripSession) {
      return source.copyWith(isOnline: true);
    }
    return source.copyWith(isOnline: false);
  }

  Future<void> _syncBackendOnlineState(Partner source) async {
    if (source.role == PartnerRole.fleetOwner) {
      if (!source.isOnline) {
        try {
          await ref.read(profileRepositoryProvider).setOnlineStatus(true);
        } catch (_) {}
      }
      return;
    }
    if (!_hasUserToggledOnline && source.isOnline && !_hasActiveTripSession) {
      try {
        await ref.read(profileRepositoryProvider).setOnlineStatus(false);
      } catch (_) {}
    }
  }

  Future<void> loadProfile() async {
    if (_isLoadingProfile) return;
    _isLoadingProfile = true;
    state = state.copyWith(isLoading: true, error: null);
    try {
      Partner? profile;
      Object? profileError;
      try {
        profile = await ref.read(profileRepositoryProvider).getProfile();
      } catch (e) {
        profileError = e;
      }

      try {
        final approvalRes =
            await ref.read(driverApiRepositoryProvider).checkApprovalStatus();
        final approvalStatus = approvalRes.isApproved
            ? PartnerStatus.active
            : (approvalRes.isRejected
                ? PartnerStatus.suspended
                : (approvalRes.isPending
                    ? PartnerStatus.pendingVerification
                    : null));
        if (profile == null && approvalRes.driver != null) {
          profile = ApiAuthRepository.mapProfileToPartner(approvalRes.driver!);
        }
        if (profile != null && approvalStatus != null) {
          profile = profile.copyWith(status: approvalStatus);
        }
      } catch (_) {}

      if (profile == null) {
        throw profileError ?? Exception('Could not load partner profile');
      }

      if (profile.vehicleType == null || profile.vehicleType!.trim().isEmpty) {
        final existingType = state.partner.vehicleType?.trim();
        if (existingType != null && existingType.isNotEmpty) {
          profile = profile.copyWith(vehicleType: existingType);
        } else {
          final savedAuth = await UserPreferencesService.getSavedAuthDetails();
          final savedType =
              savedAuth['partner_vehicle_type']?.toString().trim();
          if (savedType != null && savedType.isNotEmpty) {
            profile = profile.copyWith(vehicleType: savedType);
          }
        }
      }
      final effectiveProfile = _resolveEffectivePartner(profile);
      ApiConsoleLogger.isFleetMode =
          effectiveProfile.role == PartnerRole.fleetOwner;
      ApiConsoleLogger.isBlackbuckMode =
          effectiveProfile.role == PartnerRole.truckDriver;
      ApiConsoleLogger.isRiderMode =
          effectiveProfile.role == PartnerRole.rider;
      final approvalLabel = switch (effectiveProfile.status) {
        PartnerStatus.active || PartnerStatus.offline => 'approved',
        PartnerStatus.pendingVerification => 'pending',
        PartnerStatus.suspended => 'rejected',
      };
      await UserPreferencesService.setApprovalStatus(approvalLabel);
      state = state.copyWith(
          partner: effectiveProfile, isLoading: false, error: null);
      await _syncBackendOnlineState(profile);
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: 'Could not load partner profile: $error',
      );
    } finally {
      _isLoadingProfile = false;
    }
  }

  Future<bool> toggleOnlineStatus({bool? isOnline}) async {
    if (state.partner.role == PartnerRole.fleetOwner) {
      if (!state.partner.isOnline) {
        state = state.copyWith(
          partner: state.partner.copyWith(isOnline: true),
          error: null,
        );
      }
      try {
        await ref.read(profileRepositoryProvider).setOnlineStatus(true);
      } catch (_) {}
      return true;
    }
    if (_isTogglingOnline) return false;
    _isTogglingOnline = true;
    _hasUserToggledOnline = true;
    final previousStatus = state.partner.isOnline;
    final nextStatus = isOnline ?? !previousStatus;
    state = state.copyWith(
      partner: state.partner.copyWith(isOnline: nextStatus),
      error: null,
    );
    try {
      final confirmedStatus =
          await ref.read(profileRepositoryProvider).setOnlineStatus(nextStatus);
      state = state.copyWith(
        partner: state.partner.copyWith(isOnline: confirmedStatus),
        error: null,
      );
      if (confirmedStatus) {
        final loc = ref.read(locationNotifierProvider).currentLocation;
        if (loc != null) {
          try {
            await ref
                .read(driverApiRepositoryProvider)
                .updateLocation(lat: loc.latitude, lng: loc.longitude);
          } catch (_) {}
        }
      } else {
        ref.read(jobsNotifierProvider.notifier).dismissIncomingJob();
      }
      ref.read(jobsNotifierProvider.notifier).loadJobs();
      return true;
    } catch (_) {
      final keepOnline =
          ConnectivityMonitor.instance.isReconnecting && _hasActiveTripSession;
      state = state.copyWith(
        partner: state.partner.copyWith(
          isOnline: keepOnline ? true : previousStatus,
        ),
        error: keepOnline
            ? null
            : 'Could not update availability status. Please try again.',
      );
      return keepOnline;
    } finally {
      _isTogglingOnline = false;
    }
  }

  void resetToOfflineDefault() {
    _hasUserToggledOnline = false;
    final keepOnline = state.partner.role == PartnerRole.fleetOwner;
    state = state.copyWith(
      partner: state.partner.copyWith(isOnline: keepOnline),
    );
  }

  void clearPartner() {
    _hasUserToggledOnline = false;
    ref.read(rideNotifierProvider.notifier).clearRide();
    ref.read(porterNotifierProvider.notifier).clearJob();
    ref.read(jobsNotifierProvider.notifier).clearAllJobs();
    state = PartnerState(partner: _emptyPartner());
  }

  Future<void> switchPartner(Partner partner) async {
    final previousId = state.partner.id.trim();
    final nextId = partner.id.trim();
    if (previousId.isNotEmpty && nextId.isNotEmpty && previousId != nextId) {
      ref.read(rideNotifierProvider.notifier).clearRide();
      ref.read(porterNotifierProvider.notifier).clearJob();
      ref.read(jobsNotifierProvider.notifier).clearAllJobs();
    }
    final effectivePartner = _resolveEffectivePartner(partner);
    ApiConsoleLogger.isFleetMode =
        effectivePartner.role == PartnerRole.fleetOwner;
    ApiConsoleLogger.isBlackbuckMode =
        effectivePartner.role == PartnerRole.truckDriver;
    ApiConsoleLogger.isRiderMode = effectivePartner.role == PartnerRole.rider;
    ApiConsoleLogger.isPorterMode = effectivePartner.role == PartnerRole.porter;
    state = state.copyWith(partner: effectivePartner);
    await _syncBackendOnlineState(partner);
    await ref
        .read(vehicleNotifierProvider.notifier)
        .loadVehicles(effectivePartner);
    if (effectivePartner.activeVehicleId != null) {
      ref
          .read(vehicleNotifierProvider.notifier)
          .setActiveVehicle(effectivePartner.activeVehicleId!);
    }
  }

  Future<void> setWorkPreference(WorkPreference pref) async {
    state =
        state.copyWith(partner: state.partner.copyWith(workPreference: pref));
    try {
      await ref
          .read(profileRepositoryProvider)
          .updateProfile(workPreference: pref);
    } catch (_) {}
  }

  Future<void> updateProfile(
      {String? name, String? email, String? city}) async {
    state = state.copyWith(isLoading: true);
    try {
      final updated = await ref.read(profileRepositoryProvider).updateProfile(
            name: name,
            email: email,
            city: city,
          );
      state = state.copyWith(partner: updated, isLoading: false);
    } catch (e) {
      state =
          state.copyWith(isLoading: false, error: 'Could not update profile');
    }
  }
}

final partnerNotifierProvider =
    StateNotifierProvider<PartnerNotifier, PartnerState>((ref) {
  return PartnerNotifier(ref);
});

// Shortcut provider for online status
final isOnlineProvider = Provider<bool>((ref) {
  return ref.watch(partnerNotifierProvider).partner.isOnline;
});

// Backend-driven profile data providers
final bankAccountProvider = FutureProvider<BankAccount>((ref) async {
  final partner = ref.read(partnerNotifierProvider).partner;
  final account = await ref.watch(profileRepositoryProvider).getBankAccount(
        driverId: partner.id,
        isRider: partner.role == PartnerRole.rider,
        isBlackbuck: partner.role == PartnerRole.truckDriver,
      );
  if (account.accountHolderName.isEmpty && partner.name.isNotEmpty) {
    return BankAccount(
      id: account.id,
      accountHolderName: partner.name,
      bankName: account.bankName,
      accountNumber: account.accountNumber,
      fullAccountNumber: account.fullAccountNumber,
      ifscCode: account.ifscCode,
      isVerified: account.isVerified,
      isPrimary: account.isPrimary,
    );
  }
  return account;
});

final driverRatingsProvider =
    FutureProvider<DriverRatingsResponse>((ref) async {
  final partner = ref.read(partnerNotifierProvider).partner;
  return ref.watch(profileRepositoryProvider).getDriverRatingsData(
        driverId: partner.id,
        isRider: partner.role == PartnerRole.rider,
        isBlackbuck: partner.role == PartnerRole.truckDriver,
      );
});

final ratingSummaryProvider = FutureProvider<RatingSummary>((ref) async {
  final res = await ref.watch(driverRatingsProvider.future);
  return ref.read(profileRepositoryProvider).mapRatingSummary(res);
});

final partnerReviewsProvider = FutureProvider<List<PartnerReview>>((ref) async {
  final res = await ref.watch(driverRatingsProvider.future);
  return ref.read(profileRepositoryProvider).mapPartnerReviews(res);
});

final driverSafetySosProvider =
    FutureProvider<DriverSafetySosResponse>((ref) async {
  final driverId = ref.read(partnerNotifierProvider).partner.id;
  return ref
      .watch(driverApiRepositoryProvider)
      .getDriverSafetySos(driverId: driverId);
});

final driverSupportProvider =
    FutureProvider<DriverSupportResponse>((ref) async {
  final partner = ref.read(partnerNotifierProvider).partner;
  final api = ref.watch(driverApiRepositoryProvider);
  return partner.role == PartnerRole.rider
      ? api.getRiderSupport(driverId: partner.id)
      : api.getDriverSupport(driverId: partner.id);
});
