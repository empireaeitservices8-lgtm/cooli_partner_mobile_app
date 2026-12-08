import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../models/api/auth_api_models.dart';
import '../repositories/auth_repository.dart';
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

  AuthNotifier(this.ref) : super(const AuthState()) {
    _init();
  }

  Future<void> _init() async {
    final savedPrefs = await UserPreferencesService.getSavedAuthDetails();
    final accessToken = savedPrefs['access_token'] as String?;
    final savedPhone = savedPrefs['mobile'] as String?;

    if (accessToken != null && accessToken.isNotEmpty) {
      await ref.read(dioClientProvider).setTokens(
            accessToken: accessToken,
            refreshToken: savedPrefs['refresh_token'] as String?,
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
        state = state.copyWith(
          isAuthenticated: false,
          errorMessage: 'Could not load your profile from the backend: $error',
          pendingPhone: savedPhone,
        );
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

      // Registered-user details must come from the authenticated profile API.
      final updatedPartner =
          await ref.read(profileRepositoryProvider).getProfile();
      final approvalStatus = updatedPartner.status == PartnerStatus.active
          ? 'approved'
          : updatedPartner.status.name;

      // Sync partner provider and jobs filter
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
      final rawPhone = _cleanDigits(phone).isNotEmpty
          ? phone
          : (state.pendingPhone ?? '');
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
                  drivingLicence: drivingLicence ?? '',
                  idProof: idProof ?? '',
                  bankAccountNumber: bankAccountNumber ?? '',
                  bankName: bankName ?? '',
                  ifscCode: ifscCode ?? '',
                ),
              );
      final activePartner = ApiAuthRepository.mapProfileToPartner(
        registeredProfile,
      ).copyWith(
        city: city,
        avatarUrl: avatarUrl ?? '',
      );
      final approvalStatus = registeredProfile.verificationStatus ??
          (activePartner.status == PartnerStatus.active
              ? 'approved'
              : activePartner.status.name);

      // Save partner profile details to SharedPreferences
      await UserPreferencesService.savePartnerDetails(
        activePartner,
        approvalStatus: approvalStatus,
      );

      await ref
          .read(partnerNotifierProvider.notifier)
          .switchPartner(activePartner);
      ref
          .read(jobsNotifierProvider.notifier)
          .setFilter(activePartner.role.associatedJobType);

      state = state.copyWith(
        isLoading: false,
        partner: activePartner,
        isAuthenticated: true,
        approvalStatus: approvalStatus,
        redirectTo: 'home',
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

  Future<void> logout() async {
    ref.read(partnerNotifierProvider.notifier).resetToOfflineDefault();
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
