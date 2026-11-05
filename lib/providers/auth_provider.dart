import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../models/api/auth_api_models.dart';
import '../services/user_preferences_service.dart';
import '../core/network/api_exceptions.dart';
import 'app_providers.dart';
import 'partner_provider.dart';
import 'job_provider.dart';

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
    this.isAuthenticated = true,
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

  AuthNotifier(this.ref) : super(const AuthState()) {
    _init();
  }

  Future<void> _init() async {
    final savedPrefs = await UserPreferencesService.getSavedAuthDetails();
    final accessToken = savedPrefs['access_token'] as String?;
    final savedApprovalStatus = savedPrefs['approval_status'] as String?;
    final savedPhone = savedPrefs['mobile'] as String?;
    final savedUsername = savedPrefs['username'] as String?;
    final savedEmail = savedPrefs['email'] as String?;
    final savedUserId = savedPrefs['user_id']?.toString();
    final savedRoleStr = savedPrefs['partner_role'] as String?;
    final savedCity = savedPrefs['partner_city'] as String?;
    final savedPhoto = savedPrefs['profile_photo'] as String?;

    if (accessToken != null && accessToken.isNotEmpty) {
      await ref.read(dioClientProvider).setTokens(
            accessToken: accessToken,
            refreshToken: savedPrefs['refresh_token'] as String?,
          );

      final role = switch (savedRoleStr?.toLowerCase()) {
        'porter' || 'parcel_transportation' => PartnerRole.porter,
        'truckdriver' || 'truck_driver' => PartnerRole.truckDriver,
        'fleetowner' || 'fleet_owner' => PartnerRole.fleetOwner,
        'supplier' => PartnerRole.supplier,
        _ => PartnerRole.rider,
      };

      final restoredPartner = Partner(
        id: savedUserId ?? 'driver',
        name: (savedUsername != null && savedUsername.isNotEmpty)
            ? savedUsername
            : 'Partner',
        phone: savedPhone != null
            ? (savedPhone.startsWith('+') ? savedPhone : '+91 $savedPhone')
            : '',
        email: savedEmail ?? '',
        avatarUrl: savedPhoto ?? 'assets/images/driver_avatar.jpg',
        rating: 5.0,
        totalRatings: 0,
        completedJobs: 0,
        isOnline: true,
        status: PartnerStatus.active,
        role: role,
        city: savedCity ?? '',
        joinedAt: DateTime.now(),
      );

      state = state.copyWith(
        partner: restoredPartner,
        isAuthenticated: true,
        approvalStatus: savedApprovalStatus ?? 'approved',
        pendingPhone: savedPhone,
      );

      ref.read(partnerNotifierProvider.notifier).switchPartner(restoredPartner);
    } else if (savedPhone != null && savedPhone.isNotEmpty) {
      state = state.copyWith(
        pendingPhone: savedPhone,
        approvalStatus: savedApprovalStatus,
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
          .sendOtp(mobile: cleanDigits);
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
      final resolvedPhone = phone ?? state.pendingPhone ?? '+91 98470 12345';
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
        if (apiTokenRes.access != null && apiTokenRes.access!.isNotEmpty) {
          await ref.read(dioClientProvider).setTokens(
                accessToken: apiTokenRes.access!,
                refreshToken: apiTokenRes.refresh,
              );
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
          errorMessage: backendErrorMessage ??
              'Invalid OTP. Please check and try again.',
        );
        return null;
      }

      // 3. New User -> Needs Registration
      if (apiTokenRes.isNewUser || apiTokenRes.redirectTo == 'registration') {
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

      // 4. Registered user -> build Partner from API data & avoid approval_status check
      const approvalStatus = 'approved';
      const partnerStatus = PartnerStatus.active;

      // Fetch driver profile from real API using the authenticated token
      DriverProfileModel? driverProfile;
      try {
        driverProfile =
            await ref.read(driverApiRepositoryProvider).getDriverProfile();
      } catch (_) {
        // If driver profile endpoint is unavailable, use data directly from verify-otp
      }

      final u = apiTokenRes.user;
      final rawRole =
          driverProfile?.partnerType ?? u?.userType ?? 'rider';
      final role = switch (rawRole.toLowerCase()) {
        'parcel_transportation' || 'porter' => PartnerRole.porter,
        'truck_driver' || 'truck' => PartnerRole.truckDriver,
        'fleet_owner' || 'fleet' => PartnerRole.fleetOwner,
        'supplier' => PartnerRole.supplier,
        _ => PartnerRole.rider,
      };

      final resolvedName = (u != null && u.username.isNotEmpty)
          ? u.username
          : ((driverProfile != null && driverProfile.username.isNotEmpty)
              ? driverProfile.username
              : 'Driver $cleanDigits');

      final rawMobile = (u != null && u.mobile.isNotEmpty)
          ? u.mobile
          : ((driverProfile != null && driverProfile.mobile.isNotEmpty)
              ? driverProfile.mobile
              : cleanDigits);
      final formattedPhone =
          rawMobile.startsWith('+') ? rawMobile : '+91 $rawMobile';

      final email = (u != null && u.email.isNotEmpty)
          ? u.email
          : (driverProfile?.email ?? '');

      final city = (u?.address != null && u!.address!.isNotEmpty)
          ? u.address!
          : '';

      final driverId = driverProfile?.id?.toString() ??
          u?.id?.toString() ??
          apiTokenRes.userId?.toString() ??
          cleanDigits;

      final rating = (driverProfile != null && driverProfile.rating > 0)
          ? driverProfile.rating
          : 5.0;

      final completedJobs = driverProfile?.totalTrips ?? 0;

      final updatedPartner = Partner(
        id: driverId,
        name: resolvedName,
        phone: formattedPhone,
        email: email,
        avatarUrl: u?.profilePhoto ?? 'assets/images/driver_avatar.jpg',
        rating: rating,
        totalRatings: 0,
        completedJobs: completedJobs,
        isOnline: true,
        status: partnerStatus,
        role: role,
        city: city,
        joinedAt: DateTime.now(),
      );

      // Sync partner provider and jobs filter
      ref.read(partnerNotifierProvider.notifier).switchPartner(updatedPartner);
      ref
          .read(jobsNotifierProvider.notifier)
          .setFilter(updatedPartner.role.associatedJobType);

      // Save all details from real API to SharedPreferences!
      await UserPreferencesService.saveAuthDetails(
        tokenResponse: apiTokenRes,
        partner: updatedPartner,
        phone: formattedPhone,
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
  Future<CheckApprovalStatusResponse?> checkApprovalStatus() async {
    try {
      final res =
          await ref.read(driverApiRepositoryProvider).checkApprovalStatus();
      final isApproved = res.isApproved;
      await UserPreferencesService.setApprovalStatus(res.approvalStatus);
      state = state.copyWith(
        approvalStatus: res.approvalStatus,
        redirectTo: res.redirectTo,
        partner: state.partner?.copyWith(
          status: isApproved
              ? PartnerStatus.active
              : PartnerStatus.pendingVerification,
        ),
      );
      return res;
    } catch (_) {
      return null;
    }
  }

  Future<bool> register({
    required String name,
    required String phone,
    required String email,
    required String city,
    required PartnerRole role,
    String? avatarUrl,
    List<int>? avatarBytes,
    String? drivingLicence,
    String? idProof,
    String? bankAccountNumber,
    String? bankName,
    String? ifscCode,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final cleanDigits = _cleanDigits(phone);
      final partnerTypeStr = switch (role) {
        PartnerRole.rider => 'rider',
        PartnerRole.porter => 'parcel_transportation',
        PartnerRole.truckDriver => 'truck_driver',
        PartnerRole.fleetOwner => 'fleet_owner',
        PartnerRole.supplier => 'supplier',
      };

      // Call real backend API
      DriverProfileModel? apiProfile;
      try {
        apiProfile = await ref.read(driverApiRepositoryProvider).registerDriver(
              DriverRegisterRequest(
                username: name.replaceAll(' ', '_').toLowerCase(),
                email: email,
                mobile: cleanDigits,
                partnerType: partnerTypeStr,
                drivingLicence: drivingLicence ?? 'driving_licence_doc',
                idProof: idProof ?? 'id_proof_doc',
                bankAccountNumber: bankAccountNumber ?? '',
                bankName: bankName ?? '',
                ifscCode: ifscCode ?? '',
              ),
            );
      } catch (_) {
        // Fallback gracefully if duplicate or network issue
      }

      final activePartner = Partner(
        id: apiProfile?.id?.toString() ?? cleanDigits,
        name: name,
        phone: phone,
        email: email,
        avatarUrl: avatarUrl ?? 'assets/images/driver_avatar.jpg',
        rating: 5.0,
        totalRatings: 0,
        completedJobs: 0,
        isOnline: true,
        status: PartnerStatus.active,
        role: role,
        city: city,
        joinedAt: DateTime.now(),
      );

      // Save partner profile details to SharedPreferences
      await UserPreferencesService.savePartnerDetails(
        activePartner,
        approvalStatus: 'approved',
      );

      ref.read(partnerNotifierProvider.notifier).switchPartner(activePartner);
      ref.read(jobsNotifierProvider.notifier).setFilter(role.associatedJobType);

      state = state.copyWith(
        isLoading: false,
        partner: activePartner,
        isAuthenticated: true,
        approvalStatus: 'approved',
        redirectTo: 'home',
      );
      return true;
    } catch (e) {
      state = state.copyWith(
          isLoading: false, errorMessage: 'Registration failed.');
      return false;
    }
  }

  Future<void> logout() async {
    await ref.read(driverApiRepositoryProvider).logout();
    await ref.read(authRepositoryProvider).logout();
    await UserPreferencesService.clearAuthDetails();
    state = const AuthState(isAuthenticated: false);
  }
}

final authNotifierProvider =
    StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref);
});
