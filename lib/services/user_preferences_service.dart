import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/api/auth_api_models.dart';
import '../models/partner.dart';

/// Centralized SharedPreferences storage service for COOLI Partner App.
/// Persists authentication tokens, user profiles, partner details,
/// and live approval status across app sessions.
class UserPreferencesService {
  // Storage Keys
  static const String keyAccessToken = 'auth_access_token';
  static const String keyRefreshToken = 'auth_refresh_token';
  static const String keyUserId = 'auth_user_id';
  static const String keyUsername = 'auth_username';
  static const String keyMobile = 'auth_user_mobile';
  static const String keyEmail = 'auth_user_email';
  static const String keyUserType = 'auth_user_type';
  static const String keyProfilePhoto = 'auth_profile_photo';
  static const String keyAddress = 'auth_address';
  static const String keyIsVerified = 'auth_is_verified';
  static const String keyApprovalStatus = 'auth_approval_status';
  static const String keyRedirectTo = 'auth_redirect_to';
  static const String keyIsAuthenticated = 'auth_is_authenticated';
  static const String keyPartnerRole = 'auth_partner_role';
  static const String keyPartnerCity = 'auth_partner_city';
  static const String keyPartnerVehicleType = 'auth_partner_vehicle_type';
  static const String keyUserDataJson = 'auth_user_data_json';
  static const String keyLastVerifiedAt = 'auth_last_verified_at';
  static const String keyActiveVehicleId = 'auth_active_vehicle_id';
  static const String keyActiveVehicleDriverId = 'auth_active_vehicle_driver_id';

  /// Saves all authentication, user, and approval details after OTP verification.
  static Future<void> saveAuthDetails({
    required AuthTokenResponse tokenResponse,
    Partner? partner,
    String? phone,
    String? approvalStatus,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // 1. Tokens
      if (tokenResponse.access != null && tokenResponse.access!.isNotEmpty) {
        await prefs.setString(keyAccessToken, tokenResponse.access!);
      }
      if (tokenResponse.refresh != null && tokenResponse.refresh!.isNotEmpty) {
        await prefs.setString(keyRefreshToken, tokenResponse.refresh!);
      }

      // 2. User Info from Backend
      final user = tokenResponse.user;
      final resolvedUserId = user?.id ?? tokenResponse.userId;
      if (resolvedUserId != null) {
        await prefs.setInt(keyUserId, resolvedUserId);
      }
      if (user != null) {
        if (user.username.isNotEmpty) {
          await prefs.setString(keyUsername, user.username);
        }
        if (user.mobile.isNotEmpty) {
          await prefs.setString(keyMobile, user.mobile);
        }
        if (user.email.isNotEmpty) {
          await prefs.setString(keyEmail, user.email);
        }
        if (user.userType.isNotEmpty) {
          await prefs.setString(keyUserType, user.userType);
        }
        if (user.profilePhoto != null && user.profilePhoto!.isNotEmpty) {
          await prefs.setString(keyProfilePhoto, user.profilePhoto!);
        }
        if (user.address != null && user.address!.isNotEmpty) {
          await prefs.setString(keyAddress, user.address!);
        }
        await prefs.setBool(keyIsVerified, user.isVerified);
      }

      // 3. Fallback or additional Phone
      if (phone != null && phone.isNotEmpty) {
        final clean = phone.replaceAll(RegExp(r'\D'), '');
        final formatted = clean.length > 10 ? clean.substring(clean.length - 10) : clean;
        await prefs.setString(keyMobile, formatted);
      }

      // 4. Partner details
      if (partner != null) {
        await prefs.setString(keyPartnerRole, partner.role.name);
        await prefs.setString(keyPartnerCity, partner.city);
        if (user == null || user.username.isEmpty) {
          await prefs.setString(keyUsername, partner.name);
        }
        if (user == null || user.email.isEmpty) {
          await prefs.setString(keyEmail, partner.email);
        }
      }

      // 5. Approval Status & Routing
      final effectiveApprovalStatus = approvalStatus ??
          tokenResponse.approvalStatus ??
          (tokenResponse.isApproved ? 'approved' : 'pending');
      await prefs.setString(keyApprovalStatus, effectiveApprovalStatus);

      if (tokenResponse.redirectTo != null) {
        await prefs.setString(keyRedirectTo, tokenResponse.redirectTo!);
      }

      await prefs.setBool(keyIsAuthenticated, !tokenResponse.isNewUser);
      await prefs.setString(
          keyLastVerifiedAt, DateTime.now().toIso8601String());

      // 6. Complete raw payload for offline recovery
      final rawData = tokenResponse.rawData ?? {};
      await prefs.setString(keyUserDataJson, jsonEncode(rawData));
    } catch (e) {
      // Gracefully log storage failure
    }
  }

  /// Saves or updates partner profile data in preferences
  static Future<void> savePartnerDetails(
    Partner partner, {
    String? approvalStatus,
    String? accessToken,
    String? refreshToken,
    int? userId,
    bool? isAuthenticated,
    String? redirectTo,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (accessToken != null && accessToken.isNotEmpty) {
        await prefs.setString(keyAccessToken, accessToken);
      }
      if (refreshToken != null && refreshToken.isNotEmpty) {
        await prefs.setString(keyRefreshToken, refreshToken);
      }
      if (userId != null) {
        await prefs.setInt(keyUserId, userId);
      }
      await prefs.setString(keyUsername, partner.name);
      await prefs.setString(keyMobile, partner.phone);
      await prefs.setString(keyEmail, partner.email);
      await prefs.setString(keyPartnerRole, partner.role.name);
      await prefs.setString(keyPartnerCity, partner.city);
      if (partner.vehicleType != null &&
          partner.vehicleType!.trim().isNotEmpty) {
        await prefs.setString(
            keyPartnerVehicleType, partner.vehicleType!.trim());
      } else {
        await prefs.remove(keyPartnerVehicleType);
      }
      if (partner.avatarUrl.trim().isNotEmpty) {
        await prefs.setString(keyProfilePhoto, partner.avatarUrl.trim());
      } else {
        await prefs.remove(keyProfilePhoto);
      }
      if (approvalStatus != null) {
        await prefs.setString(keyApprovalStatus, approvalStatus);
      }
      if (isAuthenticated != null) {
        await prefs.setBool(keyIsAuthenticated, isAuthenticated);
      }
      if (redirectTo != null) {
        await prefs.setString(keyRedirectTo, redirectTo);
      }
    } catch (_) {}
  }

  /// Updates only the approval status (e.g. after check-approval-status API)
  static Future<void> setApprovalStatus(String status) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(keyApprovalStatus, status.toLowerCase());
    } catch (_) {}
  }

  /// Reads the saved approval status
  static Future<String?> getApprovalStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(keyApprovalStatus);
    } catch (_) {
      return null;
    }
  }

  static const String keyStatusToken = 'status_token';
  static const String keyDriverId = 'driver_id';
  static const String keyIsApproved = 'is_approved';

  static Future<void> savePendingStatusSession({
    required String statusToken,
    dynamic driverId,
    String? mobile,
    String approvalStatus = 'pending',
    String? redirectTo,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(keyAccessToken);
      await prefs.remove(keyRefreshToken);
      await prefs.remove('cooli_access_token');
      await prefs.remove('cooli_refresh_token');
      await prefs.setBool(keyIsAuthenticated, false);
      await prefs.setBool(keyIsApproved, false);
      await prefs.setString(keyStatusToken, statusToken.trim());
      if (driverId != null && driverId.toString().trim().isNotEmpty) {
        await prefs.setString(keyDriverId, driverId.toString().trim());
      }
      if (mobile != null && mobile.trim().isNotEmpty) {
        await prefs.setString(keyMobile, mobile.trim());
      }
      await prefs.setString(keyApprovalStatus, approvalStatus.toLowerCase());
      if (redirectTo != null && redirectTo.trim().isNotEmpty) {
        await prefs.setString(keyRedirectTo, redirectTo.trim().toLowerCase());
      }
    } catch (_) {}
  }

  static Future<String?> getStatusToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(keyStatusToken)?.trim();
      return (token != null && token.isNotEmpty) ? token : null;
    } catch (_) {
      return null;
    }
  }

  static Future<void> clearStatusToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(keyStatusToken);
    } catch (_) {}
  }

  static Future<void> clearJwtTokens() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(keyAccessToken);
      await prefs.remove(keyRefreshToken);
      await prefs.remove('cooli_access_token');
      await prefs.remove('cooli_refresh_token');
      await prefs.setBool(keyIsAuthenticated, false);
    } catch (_) {}
  }

  /// Returns true if approval status is 'pending'
  static Future<bool> isApprovalPending() async {
    final status = await getApprovalStatus();
    return status == 'pending';
  }

  /// Retrieves all saved auth and profile details as a Map
  static Future<Map<String, dynamic>> getSavedAuthDetails() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return {
        'access_token': prefs.getString(keyAccessToken),
        'refresh_token': prefs.getString(keyRefreshToken),
        'user_id': prefs.getInt(keyUserId),
        'username': prefs.getString(keyUsername),
        'mobile': prefs.getString(keyMobile),
        'email': prefs.getString(keyEmail),
        'user_type': prefs.getString(keyUserType),
        'profile_photo': prefs.getString(keyProfilePhoto),
        'address': prefs.getString(keyAddress),
        'is_verified': prefs.getBool(keyIsVerified) ?? false,
        'approval_status': prefs.getString(keyApprovalStatus) ?? 'pending',
        'redirect_to': prefs.getString(keyRedirectTo),
        'is_authenticated': prefs.getBool(keyIsAuthenticated) ?? false,
        'is_approved': prefs.getBool(keyIsApproved) ?? false,
        'status_token': prefs.getString(keyStatusToken),
        'driver_id': prefs.getString(keyDriverId),
        'partner_role': prefs.getString(keyPartnerRole),
        'partner_city': prefs.getString(keyPartnerCity),
        'partner_vehicle_type': prefs.getString(keyPartnerVehicleType),
        'last_verified_at': prefs.getString(keyLastVerifiedAt),
        'raw_json': prefs.getString(keyUserDataJson),
      };
    } catch (_) {
      return {};
    }
  }

  static Future<void> setActiveVehicleId(
    String vehicleId, {
    String? driverId,
  }) async {
    final cleanId = vehicleId.trim();
    if (cleanId.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(keyActiveVehicleId, cleanId);
      if (driverId != null && driverId.trim().isNotEmpty) {
        await prefs.setString(keyActiveVehicleDriverId, driverId.trim());
      } else {
        await prefs.remove(keyActiveVehicleDriverId);
      }
    } catch (_) {}
  }

  static Future<String?> getActiveVehicleId({String? driverId}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedDriverId = prefs.getString(keyActiveVehicleDriverId)?.trim();
      final requestedDriverId = driverId?.trim();
      if (requestedDriverId != null &&
          requestedDriverId.isNotEmpty &&
          savedDriverId != null &&
          savedDriverId.isNotEmpty &&
          savedDriverId != requestedDriverId) {
        return null;
      }
      final id = prefs.getString(keyActiveVehicleId)?.trim();
      return (id != null && id.isNotEmpty) ? id : null;
    } catch (_) {
      return null;
    }
  }

  /// Clears all stored credentials upon logout
  static Future<void> clearAuthDetails() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(keyAccessToken);
      await prefs.remove(keyRefreshToken);
      await prefs.remove(keyUserId);
      await prefs.remove(keyUsername);
      await prefs.remove(keyMobile);
      await prefs.remove(keyEmail);
      await prefs.remove(keyUserType);
      await prefs.remove(keyProfilePhoto);
      await prefs.remove(keyAddress);
      await prefs.remove(keyIsVerified);
      await prefs.remove(keyApprovalStatus);
      await prefs.remove(keyRedirectTo);
      await prefs.remove(keyIsAuthenticated);
      await prefs.remove(keyPartnerRole);
      await prefs.remove(keyPartnerCity);
      await prefs.remove(keyPartnerVehicleType);
      await prefs.remove(keyUserDataJson);
      await prefs.remove(keyLastVerifiedAt);
      await prefs.remove(keyActiveVehicleId);
      await prefs.remove(keyActiveVehicleDriverId);
      await prefs.remove(keyStatusToken);
      await prefs.remove(keyDriverId);
      await prefs.remove(keyIsApproved);
      await prefs.remove('cooli_access_token');
      await prefs.remove('cooli_refresh_token');
    } catch (_) {}
  }
}
