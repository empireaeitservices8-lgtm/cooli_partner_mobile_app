import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/network/api_logger.dart';
import '../models/models.dart';
import '../models/api/auth_api_models.dart';
import '../services/user_preferences_service.dart';
import 'app_providers.dart';
import 'vehicle_provider.dart';
import 'job_provider.dart';
import 'location_provider.dart';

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

  PartnerNotifier(this.ref)
      : super(PartnerState(partner: _emptyPartner(), isLoading: true)) {
    loadProfile();
  }

  Future<void> loadProfile() async {
    try {
      var profile = await ref.read(profileRepositoryProvider).getProfile();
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
      final effectiveProfile = _hasUserToggledOnline
          ? profile.copyWith(isOnline: state.partner.isOnline)
          : profile.copyWith(isOnline: false);
      ApiConsoleLogger.isFleetMode =
          effectiveProfile.role == PartnerRole.fleetOwner;
      state = state.copyWith(
          partner: effectiveProfile, isLoading: false, error: null);
      if (!_hasUserToggledOnline && profile.isOnline) {
        try {
          await ref.read(profileRepositoryProvider).setOnlineStatus(false);
        } catch (_) {}
      }
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: 'Could not load partner profile: $error',
      );
    }
  }

  Future<bool> toggleOnlineStatus({bool? isOnline}) async {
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
      state = state.copyWith(
        partner: state.partner.copyWith(isOnline: previousStatus),
        error: 'Could not update availability status. Please try again.',
      );
      return false;
    } finally {
      _isTogglingOnline = false;
    }
  }

  void resetToOfflineDefault() {
    _hasUserToggledOnline = false;
    state = state.copyWith(partner: state.partner.copyWith(isOnline: false));
  }

  Future<void> switchPartner(Partner partner) async {
    final effectivePartner = _hasUserToggledOnline
        ? partner.copyWith(isOnline: state.partner.isOnline)
        : partner.copyWith(isOnline: false);
    ApiConsoleLogger.isFleetMode =
        effectivePartner.role == PartnerRole.fleetOwner;
    state = state.copyWith(partner: effectivePartner);
    if (!_hasUserToggledOnline && partner.isOnline) {
      try {
        await ref.read(profileRepositoryProvider).setOnlineStatus(false);
      } catch (_) {}
    }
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
