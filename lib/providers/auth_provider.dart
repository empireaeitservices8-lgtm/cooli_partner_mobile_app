import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../models/api/auth_api_models.dart';
import '../repositories/auth_repository.dart';
import '../services/fcm_service.dart';
import '../services/user_preferences_service.dart';
import '../core/network/api_endpoints.dart';
import '../core/network/api_exceptions.dart';
import 'app_providers.dart';
import 'partner_provider.dart';
import 'job_provider.dart';
import 'porter_provider.dart';
import 'ride_provider.dart';

class AuthState {
  final Partner? partner;
  final bool isLoading;
  final String? errorMessage;
  final String? pendingPhone;
  final bool isAuthenticated;
  final AuthTokenResponse? lastAuthResponse;
  final String? approvalStatus;
  final bool? isNewUser;
  final String? redirectTo;

  const AuthState({
    this.partner,
    this.isLoading = false,
    this.errorMessage,
    this.pendingPhone,
    this.isAuthenticated = false,
    this.lastAuthResponse,
    this.approvalStatus,
    this.isNewUser,
    this.redirectTo,
  });

  AuthState copyWith({
    Partner? partner,
    bool? isLoading,
    String? errorMessage,
    String? pendingPhone,
    bool? isAuthenticated,
    AuthTokenResponse? lastAuthResponse,
    String? approvalStatus,
    bool? isNewUser,
    String? redirectTo,
  }) {
    return AuthState(
      partner: partner ?? this.partner,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      pendingPhone: pendingPhone ?? this.pendingPhone,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      lastAuthResponse: lastAuthResponse ?? this.lastAuthResponse,
      approvalStatus: approvalStatus ?? this.approvalStatus,
      isNewUser: isNewUser ?? this.isNewUser,
      redirectTo: redirectTo ?? this.redirectTo,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final Ref ref;
  Future<void>? _initFuture;

  AuthNotifier(this.ref) : super(const AuthState()) {
    _initFuture = _init();
  }

  Future<void> ensureInitialized() => _initFuture ??= _init();

  Future<bool> hasSavedSession() async {
    await ensureInitialized();
    if (state.isAuthenticated) return true;
    final savedPrefs = await UserPreferencesService.getSavedAuthDetails();
    final isUnfinishedRegistration = savedPrefs['is_authenticated'] != true &&
        savedPrefs['redirect_to'] == 'registration';
    if (isUnfinishedRegistration) return false;
    final prefToken = savedPrefs['access_token'] as String?;
    final dioToken = await ref.read(dioClientProvider).getStoredAccessToken();
    return (prefToken != null && prefToken.isNotEmpty) ||
        (dioToken != null && dioToken.isNotEmpty);
  }

  Partner _partnerFromPrefs(Map<String, dynamic> savedPrefs) {
    final roleName = savedPrefs['partner_role']?.toString();
    final role = PartnerRole.values.firstWhere(
      (r) => r.name == roleName,
      orElse: () => PartnerRole.rider,
    );
    final approval = savedPrefs['approval_status']?.toString().toLowerCase();
    final status = switch (approval) {
      'pending' => PartnerStatus.pendingVerification,
      'suspended' || 'rejected' => PartnerStatus.suspended,
      _ => PartnerStatus.active,
    };
    final workPref = switch (role) {
      PartnerRole.rider => WorkPreference.rides,
      PartnerRole.porter => WorkPreference.porter,
      PartnerRole.truckDriver || PartnerRole.fleetOwner => WorkPreference.truck,
    };
    return Partner(
      id: savedPrefs['user_id']?.toString() ?? '',
      name: savedPrefs['username']?.toString() ?? '',
      phone: savedPrefs['mobile']?.toString() ?? '',
      email: savedPrefs['email']?.toString() ?? '',
      avatarUrl: ApiEndpoints.resolveMediaUrl(
        savedPrefs['profile_photo']?.toString(),
      ),
      rating: 0.0,
      totalRatings: 0,
      completedJobs: 0,
      isOnline: role == PartnerRole.fleetOwner,
      status: status,
      role: role,
      workPreference: workPref,
      city: savedPrefs['partner_city']?.toString() ?? '',
      vehicleType: savedPrefs['partner_vehicle_type']?.toString(),
      joinedAt: DateTime.now(),
    );
  }

  Future<void> _init() async {
    final savedPrefs = await UserPreferencesService.getSavedAuthDetails();
    final prefAccessToken = savedPrefs['access_token'] as String?;
    final dioAccessToken =
        await ref.read(dioClientProvider).getStoredAccessToken();
    final accessToken = (prefAccessToken != null && prefAccessToken.isNotEmpty)
        ? prefAccessToken
        : dioAccessToken;
    final prefRefreshToken = savedPrefs['refresh_token'] as String?;
    final dioRefreshToken =
        await ref.read(dioClientProvider).getStoredRefreshToken();
    final refreshToken =
        (prefRefreshToken != null && prefRefreshToken.isNotEmpty)
            ? prefRefreshToken
            : dioRefreshToken;
    final savedPhone = savedPrefs['mobile'] as String?;
    final isUnfinishedRegistration = savedPrefs['is_authenticated'] != true &&
        savedPrefs['redirect_to'] == 'registration';

    if (accessToken != null &&
        accessToken.isNotEmpty &&
        !isUnfinishedRegistration) {
      await ref.read(dioClientProvider).setTokens(
            accessToken: accessToken,
            refreshToken: refreshToken,
          );
      try {
        final partner = await ref.read(profileRepositoryProvider).getProfile();
        final approvalStatus = partner.status == PartnerStatus.active
            ? 'approved'
            : partner.status.name;
        await ref.read(partnerNotifierProvider.notifier).switchPartner(partner);
        ref
            .read(jobsNotifierProvider.notifier)
            .setFilter(partner.role.associatedJobType);
        state = state.copyWith(
          partner: partner,
          isAuthenticated: true,
          approvalStatus: approvalStatus,
          pendingPhone: savedPhone,
        );
      } catch (error) {
        final remainingToken =
            await ref.read(dioClientProvider).getStoredAccessToken();
        if (remainingToken != null && remainingToken.isNotEmpty) {
          final fallbackPartner = _partnerFromPrefs(savedPrefs);
          await ref
              .read(partnerNotifierProvider.notifier)
              .switchPartner(fallbackPartner);
          ref
              .read(jobsNotifierProvider.notifier)
              .setFilter(fallbackPartner.role.associatedJobType);
          state = state.copyWith(
            partner: fallbackPartner,
            isAuthenticated: true,
            approvalStatus: savedPrefs['approval_status'] as String?,
            pendingPhone: savedPhone,
          );
        } else {
          await UserPreferencesService.clearAuthDetails();
          state = state.copyWith(
            isAuthenticated: false,
            errorMessage:
                'Could not load your profile from the backend: $error',
            pendingPhone: savedPhone,
          );
        }
      }
    } else if (savedPhone != null && savedPhone.isNotEmpty) {
      state = state.copyWith(
        pendingPhone: savedPhone,
      );
    }
  }

  static String _cleanDigits(String phone) {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    return digits.length > 10 ? digits.substring(digits.length - 10) : digits;
  }

  Future<bool> sendOtp(String phone) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final cleanDigits = _cleanDigits(phone);
      final res = await ref
          .read(driverApiRepositoryProvider)
          .sendOtp(mobile: cleanDigits, otpType: 'login');
      state = state.copyWith(isLoading: false, pendingPhone: phone);
      return res.success;
    } catch (e) {
      String msg = 'Failed to send OTP. Please check your phone number.';
      if (e is ApiException) {
        msg = e.message;
      }
      state = state.copyWith(isLoading: false, errorMessage: msg);
      return false;
    }
  }

  Future<bool> isPhoneRegistered(String phone) async {
    return ref.read(authRepositoryProvider).isRegistered(phone);
  }

  Future<bool> isPhoneVerificationCompleted(String phone) async {
    return ref.read(authRepositoryProvider).isVerificationCompleted(phone);
  }

  Future<Partner?> getPartnerByPhone(String phone) async {
    return ref.read(authRepositoryProvider).getPartnerByPhone(phone);
  }

  Future<Partner?> completeVerification(String phone) async {
    state = state.copyWith(isLoading: true);
    try {
      final verifiedPartner =
          await ref.read(authRepositoryProvider).completeVerification(phone);
      state = state.copyWith(isLoading: false, partner: verifiedPartner);
      return verifiedPartner;
    } catch (e) {
      state = state.copyWith(
          isLoading: false, errorMessage: 'Failed to complete verification.');
      return null;
    }
  }

  /// Verifies OTP using the CoolieDriver API.
  /// Avoids mock data and uses real data returned by the backend.
  Future<AuthTokenResponse?> verifyOtp(
    String otp, {
    String? phone,
    String otpType = 'login',
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final resolvedPhone = phone ?? state.pendingPhone;
      if (resolvedPhone == null || resolvedPhone.trim().isEmpty) {
        throw StateError('A phone number is required to verify the OTP.');
      }
      final cleanDigits = _cleanDigits(resolvedPhone);

      AuthTokenResponse? apiTokenRes;
      String? backendErrorMessage;

      // 1. Call Real Backend API
      try {
        apiTokenRes = await ref.read(driverApiRepositoryProvider).verifyOtp(
              mobile: cleanDigits,
              otp: otp,
              otpType: otpType,
            );
        if (apiTokenRes.isApproved &&
            apiTokenRes.access != null &&
            apiTokenRes.access!.isNotEmpty) {
          await ref.read(dioClientProvider).setTokens(
                accessToken: apiTokenRes.access!,
                refreshToken: apiTokenRes.refresh,
              );
        } else if (!apiTokenRes.isNewUser &&
            apiTokenRes.redirectTo != 'registration') {
          await ref.read(dioClientProvider).clearTokens();
          await UserPreferencesService.clearJwtTokens();
          final statusToken = apiTokenRes.statusToken;
          if (statusToken != null && statusToken.isNotEmpty) {
            await UserPreferencesService.savePendingStatusSession(
              statusToken: statusToken,
              driverId: apiTokenRes.driverId,
              mobile: cleanDigits,
              approvalStatus: apiTokenRes.approvalStatus ??
                  (apiTokenRes.isRejected ? 'rejected' : 'pending'),
              redirectTo: apiTokenRes.redirectTo ??
                  (apiTokenRes.isRejected ? 'rejected' : 'pending_approval'),
            );
          }
          state = state.copyWith(
            isLoading: false,
            isAuthenticated: false,
            approvalStatus: apiTokenRes.approvalStatus ??
                (apiTokenRes.isRejected ? 'rejected' : 'pending'),
            redirectTo: apiTokenRes.redirectTo ??
                (apiTokenRes.isRejected ? 'rejected' : 'pending_approval'),
            lastAuthResponse: apiTokenRes,
            errorMessage: apiTokenRes.isRejected ? apiTokenRes.message : null,
          );
          return apiTokenRes;
        }
      } catch (err) {
        if (err is ApiException) {
          backendErrorMessage = err.message;
        } else {
          backendErrorMessage = err.toString();
        }
      }

      // 2. Reject and display backend error - strictly avoid any mock data fallback
      if (apiTokenRes == null) {
        state = state.copyWith(
          isLoading: false,
          errorMessage:
              backendErrorMessage ?? 'Invalid OTP. Please check and try again.',
        );
        return null;
      }

      // 3. New User -> Needs Registration
      if (apiTokenRes.isNewUser || apiTokenRes.redirectTo == 'registration') {
        await UserPreferencesService.clearStatusToken();
        await UserPreferencesService.saveAuthDetails(
          tokenResponse: apiTokenRes,
          phone: resolvedPhone,
          approvalStatus: 'pending',
        );
        state = state.copyWith(
          isLoading: false,
          errorMessage: null,
          pendingPhone: resolvedPhone,
          isAuthenticated: false,
          lastAuthResponse: apiTokenRes,
          approvalStatus: 'pending',
          isNewUser: true,
          redirectTo: 'registration',
        );
        return apiTokenRes;
      }

      // Registered-user details must come from the authenticated profile API,
      // falling back to verified user details from verify-otp if profile fetch fails.
      Partner updatedPartner;
      try {
        updatedPartner =
            await ref.read(profileRepositoryProvider).getProfile();
      } catch (_) {
        final savedPrefs = await UserPreferencesService.getSavedAuthDetails();
        final rawMap = apiTokenRes.rawData;
        final rawDriver =
            rawMap?['driver'] is Map ? rawMap!['driver'] as Map : null;
        final rawPartnerType = (rawMap?['partner_type'] ??
                rawDriver?['partner_type'] ??
                savedPrefs['partner_role'])
            ?.toString()
            .toLowerCase();
        final role = switch (rawPartnerType) {
          'parcel_transportation' || 'porter' => PartnerRole.porter,
          'truck_driver' || 'truckdriver' || 'truck' => PartnerRole.truckDriver,
          'fleet_owner' || 'fleetowner' || 'fleet' => PartnerRole.fleetOwner,
          'rider' => PartnerRole.rider,
          _ => PartnerRole.values.firstWhere(
              (r) => r.name == savedPrefs['partner_role']?.toString(),
              orElse: () => PartnerRole.rider,
            ),
        };
        final rawMobile = apiTokenRes.user?.mobile ?? cleanDigits;
        final formattedPhone = rawMobile.isEmpty
            ? ''
            : (rawMobile.startsWith('+') ? rawMobile : '+91 $rawMobile');
        final status = switch (apiTokenRes.approvalStatus) {
          'pending' => PartnerStatus.pendingVerification,
          'rejected' || 'suspended' => PartnerStatus.suspended,
          _ => PartnerStatus.active,
        };
        updatedPartner = Partner(
          id: (apiTokenRes.user?.id ?? apiTokenRes.userId)?.toString() ?? '',
          name: apiTokenRes.user?.username ?? '',
          phone: formattedPhone,
          email: apiTokenRes.user?.email ?? '',
          avatarUrl: apiTokenRes.user?.profilePhoto ?? '',
          rating: 0.0,
          totalRatings: 0,
          completedJobs: 0,
          isOnline: role == PartnerRole.fleetOwner,
          status: status,
          role: role,
          workPreference: switch (role) {
            PartnerRole.rider => WorkPreference.rides,
            PartnerRole.porter => WorkPreference.porter,
            PartnerRole.truckDriver ||
            PartnerRole.fleetOwner =>
              WorkPreference.truck,
          },
          city: apiTokenRes.user?.address ??
              savedPrefs['partner_city']?.toString() ??
              '',
          joinedAt: DateTime.now(),
        );
      }
      final approvalStatus = updatedPartner.status == PartnerStatus.active
          ? 'approved'
          : updatedPartner.status.name;

      // Always default to offline on fresh login before syncing partner state.
      ref.read(partnerNotifierProvider.notifier).resetToOfflineDefault();
      await ref
          .read(partnerNotifierProvider.notifier)
          .switchPartner(updatedPartner);
      ref
          .read(jobsNotifierProvider.notifier)
          .setFilter(updatedPartner.role.associatedJobType);

      // Save all details from real API to SharedPreferences!
      await UserPreferencesService.saveAuthDetails(
        tokenResponse: apiTokenRes,
        partner: updatedPartner,
        phone: updatedPartner.phone,
        approvalStatus: approvalStatus,
      );

      state = state.copyWith(
        isLoading: false,
        partner: updatedPartner,
        isAuthenticated: true,
        lastAuthResponse: apiTokenRes,
        approvalStatus: approvalStatus,
        isNewUser: false,
        redirectTo: 'home',
      );
      unawaited(FcmService.instance.initialize(ref.read(driverApiRepositoryProvider)));
      return apiTokenRes;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Verification failed. Please try again.',
      );
      return null;
    }
  }

  /// Checks driver approval status from the backend
  Future<CheckApprovalStatusResponse?> checkApprovalStatus({
    String? statusToken,
  }) async {
    try {
      final resolvedToken =
          statusToken ?? await UserPreferencesService.getStatusToken();
      final res = await ref
          .read(driverApiRepositoryProvider)
          .checkApprovalStatus(statusToken: resolvedToken);
      if (res.isApproved) {
        await completeApprovalLogin(res);
        return res;
      }
      final nextStatus = res.isRejected ? 'rejected' : 'pending';
      await UserPreferencesService.setApprovalStatus(nextStatus);
      state = state.copyWith(
        isAuthenticated: false,
        approvalStatus: res.approvalStatus,
        redirectTo: res.redirectTo,
        errorMessage: res.isRejected ? res.message : null,
        partner: state.partner?.copyWith(
          status: PartnerStatus.pendingVerification,
        ),
      );
      return res;
    } catch (_) {
      return null;
    }
  }

  Future<void> completeApprovalLogin(CheckApprovalStatusResponse res) async {
    final access = res.access?.trim();
    final refresh = res.refresh?.trim();
    if (access != null && access.isNotEmpty) {
      await ref.read(dioClientProvider).setTokens(
            accessToken: access,
            refreshToken: (refresh != null && refresh.isNotEmpty)
                ? refresh
                : null,
          );
    }
    Partner? approvedPartner = state.partner;
    if (res.driver != null) {
      approvedPartner = ApiAuthRepository.mapProfileToPartner(res.driver!)
          .copyWith(status: PartnerStatus.active);
    } else if (approvedPartner != null) {
      approvedPartner = approvedPartner.copyWith(status: PartnerStatus.active);
    }

    if (approvedPartner != null) {
      if (approvedPartner.role != PartnerRole.fleetOwner) {
        approvedPartner = approvedPartner.copyWith(isOnline: false);
      }
      ref.read(partnerNotifierProvider.notifier).resetToOfflineDefault();
      await UserPreferencesService.savePartnerDetails(
        approvedPartner,
        approvalStatus: 'approved',
        accessToken: access,
        refreshToken: refresh,
        userId: res.user?.id ?? res.driver?.userId,
        isAuthenticated: true,
        redirectTo: 'home',
      );
      await ref
          .read(partnerNotifierProvider.notifier)
          .switchPartner(approvedPartner);
      ref
          .read(jobsNotifierProvider.notifier)
          .setFilter(approvedPartner.role.associatedJobType);
    } else {
      await UserPreferencesService.setApprovalStatus('approved');
    }
    await UserPreferencesService.clearStatusToken();
    state = state.copyWith(
      isLoading: false,
      isAuthenticated: true,
      approvalStatus: 'approved',
      redirectTo: 'home',
      partner: approvedPartner,
      errorMessage: null,
    );
    unawaited(FcmService.instance.initialize(ref.read(driverApiRepositoryProvider)));
  }

  Future<({String route, String? message})> evaluateStartupSession() async {
    await ensureInitialized();
    final savedPrefs = await UserPreferencesService.getSavedAuthDetails();
    final isUnfinishedRegistration = savedPrefs['is_authenticated'] != true &&
        savedPrefs['redirect_to'] == 'registration';
    if (isUnfinishedRegistration) {
      return (route: '/login', message: null);
    }

    final dioToken = await ref.read(dioClientProvider).getStoredAccessToken();
    final prefToken = savedPrefs['access_token'] as String?;
    final accessToken = (dioToken != null && dioToken.isNotEmpty)
        ? dioToken
        : ((prefToken != null && prefToken.isNotEmpty) ? prefToken : null);
    final statusToken = await UserPreferencesService.getStatusToken();

    if (accessToken != null) {
      try {
        final res = await ref
            .read(driverApiRepositoryProvider)
            .checkApprovalStatus();
        if (res.isApproved) {
          await completeApprovalLogin(res);
          return (route: '/home', message: null);
        }
        await ref.read(dioClientProvider).clearTokens();
        await UserPreferencesService.clearJwtTokens();
        final nextStatusToken = res.statusToken ?? statusToken;
        if (nextStatusToken != null && nextStatusToken.isNotEmpty) {
          await UserPreferencesService.savePendingStatusSession(
            statusToken: nextStatusToken,
            driverId: res.driverId,
            approvalStatus: res.isRejected ? 'rejected' : 'pending',
            redirectTo: res.redirectTo,
          );
          return (
            route: res.isRejected ? '/rejected' : '/pending-approval',
            message: res.message,
          );
        }
        return (route: '/login', message: res.message);
      } catch (_) {
        await ref.read(dioClientProvider).clearTokens();
        await UserPreferencesService.clearJwtTokens();
        if (statusToken == null || statusToken.isEmpty) {
          return (route: '/login', message: null);
        }
      }
    }

    if (statusToken != null && statusToken.isNotEmpty) {
      try {
        final res = await ref
            .read(driverApiRepositoryProvider)
            .checkApprovalStatus(statusToken: statusToken);
        if (res.isApproved && res.access != null && res.access!.isNotEmpty) {
          await completeApprovalLogin(res);
          return (route: '/home', message: null);
        }
        if (res.isRejected) {
          await UserPreferencesService.setApprovalStatus('rejected');
          return (route: '/rejected', message: res.message);
        }
        await UserPreferencesService.setApprovalStatus('pending');
        return (route: '/pending-approval', message: res.message);
      } on ApiException catch (e) {
        if (e.statusCode == 401 || e.statusCode == 404) {
          await UserPreferencesService.clearStatusToken();
          return (route: '/login', message: null);
        }
        return (route: '/pending-approval', message: null);
      } catch (_) {
        return (route: '/pending-approval', message: null);
      }
    }

    return (route: '/login', message: null);
  }

  Future<bool> register({
    required String name,
    required String phone,
    required String email,
    required String city,
    required PartnerRole role,
    String? avatarUrl,
    String? profilePhoto,
    String? drivingLicence,
    String? idProof,
    String? bankAccountNumber,
    String? bankName,
    String? ifscCode,
    String? vehicleType,
    int? vehicleTypeId,
    String? vehicleTypeDisplay,
    String? vehicleNumber,
    String? brand,
    String? model,
    String? makeModel,
    String? capacity,
    String? fuelType,
    String? rcBookNumber,
    String? rcDocument,
    String? insuranceDocument,
    String? panNumber,
    String? panCard,
    String? aadhaarNumber,
    String? aadhaarCard,
    String? aadhaarBack,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final rawPhone =
          _cleanDigits(phone).isNotEmpty ? phone : (state.pendingPhone ?? '');
      final cleanDigits = _cleanDigits(rawPhone);
      final partnerTypeStr = switch (role) {
        PartnerRole.rider => 'rider',
        PartnerRole.porter => 'parcel_transportation',
        PartnerRole.truckDriver => 'truck_driver',
        PartnerRole.fleetOwner => 'fleet_owner',
      };

      // Call real backend API (/api/register/driver/) and use returned profile
      final registeredProfile =
          await ref.read(driverApiRepositoryProvider).registerDriver(
                DriverRegisterRequest(
                  username: name.replaceAll(' ', '_').toLowerCase(),
                  email: email,
                  mobile: cleanDigits,
                  partnerType: partnerTypeStr,
                  profilePhoto: profilePhoto,
                  drivingLicence: drivingLicence ?? '',
                  idProof: idProof,
                  bankAccountNumber: bankAccountNumber ?? '',
                  bankName: bankName ?? '',
                  ifscCode: ifscCode ?? '',
                  vehicleType: vehicleType ?? '',
                  vehicleTypeId: vehicleTypeId,
                  vehicleTypeDisplay: vehicleTypeDisplay ?? '',
                  vehicleNumber: vehicleNumber ?? '',
                  brand: brand ?? '',
                  model: model ?? '',
                  makeModel: makeModel ?? '',
                  capacity: capacity ?? '',
                  fuelType: fuelType ?? '',
                  rcBookNumber: rcBookNumber ?? '',
                  rcDocument: rcDocument ?? '',
                  insuranceDocument: insuranceDocument,
                  panNumber: panNumber,
                  panCard: panCard,
                  aadhaarNumber: aadhaarNumber,
                  aadhaarCard: aadhaarCard,
                  aadhaarBack: aadhaarBack,
                ),
              );
      final resolvedAccessToken = registeredProfile.accessToken;
      final resolvedRefreshToken = registeredProfile.refreshToken;
      final hasValidTokens =
          resolvedAccessToken != null && resolvedAccessToken.isNotEmpty;
      final normalizedApproval =
          registeredProfile.approvalStatus?.toLowerCase() ??
              registeredProfile.verificationStatus?.toLowerCase() ??
              'pending';
      final normalizedRedirect =
          registeredProfile.redirectTo?.toLowerCase() ?? 'pending_approval';
      final isApproved = registeredProfile.isApproved ||
          normalizedApproval == 'approved' ||
          normalizedRedirect == 'home';

      final mappedBase = ApiAuthRepository.mapProfileToPartner(
        registeredProfile,
      );
      final resolvedAvatar = mappedBase.avatarUrl.isNotEmpty
          ? mappedBase.avatarUrl
          : ApiEndpoints.resolveMediaUrl(avatarUrl);
      final resolvedVehicleType =
          (mappedBase.vehicleType != null &&
                  mappedBase.vehicleType!.trim().isNotEmpty)
              ? mappedBase.vehicleType
              : (vehicleType?.trim().isNotEmpty == true
                  ? vehicleType!.trim()
                  : vehicleTypeDisplay?.trim());
      final mappedPartner = mappedBase.copyWith(
        city: city,
        avatarUrl: resolvedAvatar,
        vehicleType: resolvedVehicleType,
      );
      final activePartner = role == PartnerRole.fleetOwner
          ? mappedPartner.copyWith(isOnline: isApproved)
          : (role == PartnerRole.porter
              ? mappedPartner.copyWith(isOnline: false)
              : mappedPartner);

      if (isApproved && hasValidTokens) {
        await ref.read(dioClientProvider).setTokens(
              accessToken: resolvedAccessToken,
              refreshToken: resolvedRefreshToken,
            );
        await UserPreferencesService.clearStatusToken();
        await UserPreferencesService.savePartnerDetails(
          activePartner,
          approvalStatus: 'approved',
          accessToken: resolvedAccessToken,
          refreshToken: resolvedRefreshToken,
          userId: registeredProfile.userId,
          isAuthenticated: true,
          redirectTo: 'home',
        );
        if (activePartner.activeVehicleId != null &&
            activePartner.activeVehicleId!.isNotEmpty) {
          await UserPreferencesService.setActiveVehicleId(
            activePartner.activeVehicleId!,
            driverId: activePartner.id,
          );
        }

        if (role == PartnerRole.porter) {
          ref.read(partnerNotifierProvider.notifier).resetToOfflineDefault();
        }
        await ref.read(partnerNotifierProvider.notifier).switchPartner(
              role == PartnerRole.porter && registeredProfile.isOnline
                  ? mappedPartner
                  : activePartner,
            );
        ref
            .read(jobsNotifierProvider.notifier)
            .setFilter(activePartner.role.associatedJobType);

        state = state.copyWith(
          isLoading: false,
          partner: activePartner,
          isAuthenticated: true,
          approvalStatus: 'approved',
          redirectTo: 'home',
        );
        return true;
      }

      // Pending or rejected registration: clear JWT tokens and save status_token
      await ref.read(dioClientProvider).clearTokens();
      await UserPreferencesService.clearJwtTokens();
      await UserPreferencesService.savePartnerDetails(
        activePartner.copyWith(
          isOnline: false,
          status: PartnerStatus.pendingVerification,
        ),
        approvalStatus: normalizedApproval,
        accessToken: null,
        refreshToken: null,
        userId: registeredProfile.userId,
        isAuthenticated: false,
        redirectTo: normalizedRedirect,
      );
      final statusToken = registeredProfile.statusToken;
      if (statusToken != null && statusToken.isNotEmpty) {
        await UserPreferencesService.savePendingStatusSession(
          statusToken: statusToken,
          driverId: registeredProfile.id,
          mobile: cleanDigits,
          approvalStatus: normalizedApproval,
          redirectTo: normalizedRedirect,
        );
      }

      state = state.copyWith(
        isLoading: false,
        partner: activePartner.copyWith(
          isOnline: false,
          status: PartnerStatus.pendingVerification,
        ),
        isAuthenticated: false,
        approvalStatus: normalizedApproval,
        redirectTo: normalizedRedirect,
      );
      return true;
    } catch (e) {
      String msg = 'Registration failed.';
      if (e is ApiException) {
        final lower = e.message.toLowerCase();
        final isDuplicatePhone = (lower.contains('mobile') ||
                lower.contains('phone') ||
                lower.contains('number') ||
                lower.contains('user')) &&
            (lower.contains('already') ||
                lower.contains('exists') ||
                lower.contains('registered') ||
                lower.contains('taken') ||
                lower.contains('unique'));
        msg = isDuplicatePhone
            ? 'This phone number is already registered.'
            : (e.message.trim().isNotEmpty ? e.message : msg);
      }
      state = state.copyWith(isLoading: false, errorMessage: msg);
      return false;
    }
  }

  Future<String?> logout() async {
    final partner = ref.read(partnerNotifierProvider).partner;
    String? logoutMessage;
    ref.read(partnerNotifierProvider.notifier).resetToOfflineDefault();
    if (partner.role == PartnerRole.porter ||
        partner.role == PartnerRole.rider) {
      try {
        final api = ref.read(driverApiRepositoryProvider);
        final res = partner.role == PartnerRole.rider
            ? await api.riderLogout(driverId: partner.id)
            : await api.driverLogout(driverId: partner.id);
        logoutMessage = res?.message;
      } catch (_) {
        await ref.read(driverApiRepositoryProvider).logout();
      }
    } else if (partner.role == PartnerRole.fleetOwner) {
      try {
        final res =
            await ref.read(driverApiRepositoryProvider).fleetLogout();
        logoutMessage = res?.message;
      } catch (_) {
        await ref.read(driverApiRepositoryProvider).logout();
      }
    } else {
      await ref.read(driverApiRepositoryProvider).logout();
    }
    await ref.read(authRepositoryProvider).logout();
    await UserPreferencesService.clearAuthDetails();
    ref.read(rideNotifierProvider.notifier).clearRide();
    ref.read(porterNotifierProvider.notifier).clearJob();
    ref.read(jobsNotifierProvider.notifier).clearAllJobs();
    state = const AuthState(isAuthenticated: false);
    return logoutMessage;
  }

  Future<void> deleteAccount() async {
    final partner = ref.read(partnerNotifierProvider).partner;
    await ref
        .read(driverApiRepositoryProvider)
        .deleteAccount(driverId: partner.id);
    await ref.read(driverApiRepositoryProvider).logout();
    await UserPreferencesService.clearAuthDetails();
    ref.read(partnerNotifierProvider.notifier).clearPartner();
    ref.read(rideNotifierProvider.notifier).clearRide();
    ref.read(porterNotifierProvider.notifier).clearJob();
    ref.read(jobsNotifierProvider.notifier).clearAllJobs();
    state = const AuthState(isAuthenticated: false);
  }
}

final authNotifierProvider =
    StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref);
});
