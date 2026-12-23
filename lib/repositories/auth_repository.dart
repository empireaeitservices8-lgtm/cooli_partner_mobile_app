import '../core/network/api_endpoints.dart';
import '../models/models.dart';
import '../models/api/auth_api_models.dart';
import 'api/driver_api_repository.dart';

abstract class AuthRepository {
  Future<bool> sendOtp(String phoneNumber);
  Future<Partner?> verifyOtp(String phoneNumber, String otp);
  Future<Partner?> getCurrentPartner();
  Future<bool> isRegistered(String phoneNumber);
  Future<bool> isVerificationCompleted(String phoneNumber);
  Future<Partner?> getPartnerByPhone(String phoneNumber);
  Future<Partner> completeVerification(String phoneNumber);
  Future<Partner> registerPartner({
    required String name,
    required String phone,
    required String email,
    required String city,
    required PartnerRole role,
    String? avatarUrl,
  });
  Future<void> logout();
}

class ApiAuthRepository implements AuthRepository {
  final DriverApiRepository _api;

  ApiAuthRepository(this._api);

  static String _cleanDigits(String phone) {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    return digits.length > 10 ? digits.substring(digits.length - 10) : digits;
  }

  static PartnerStatus mapPartnerStatus(DriverProfileModel profile) {
    if (profile.isApproved) {
      return PartnerStatus.active;
    }
    final normalized =
        (profile.approvalStatus ?? profile.verificationStatus ?? '')
            .trim()
            .toLowerCase();
    return switch (normalized) {
      'approved' || 'active' || 'verified' => PartnerStatus.active,
      'pending' ||
      'pending_approval' ||
      'under_review' =>
        PartnerStatus.pendingVerification,
      'suspended' || 'rejected' => PartnerStatus.suspended,
      _ => switch (profile.verificationStatus?.trim().toLowerCase()) {
          'approved' || 'active' || 'verified' => PartnerStatus.active,
          'pending' ||
          'pending_approval' ||
          'under_review' =>
            PartnerStatus.pendingVerification,
          'suspended' || 'rejected' => PartnerStatus.suspended,
          _ => PartnerStatus.active,
        },
    };
  }

  static Partner mapProfileToPartner(DriverProfileModel profile) {
    final role = switch (profile.partnerType?.toLowerCase()) {
      'parcel_transportation' || 'porter' => PartnerRole.porter,
      'truck_driver' || 'truck' => PartnerRole.truckDriver,
      'fleet_owner' || 'fleet' => PartnerRole.fleetOwner,
      _ => PartnerRole.rider,
    };
    final status = mapPartnerStatus(profile);
    final rawMobile = profile.mobile;
    final formattedPhone = rawMobile.isEmpty
        ? ''
        : (rawMobile.startsWith('+') ? rawMobile : '+91 $rawMobile');

    return Partner(
      id: profile.id?.toString() ?? '',
      name: profile.username,
      phone: formattedPhone,
      email: profile.email,
      avatarUrl: ApiEndpoints.resolveMediaUrl(profile.profilePhoto),
      rating: profile.rating,
      totalRatings: profile.totalTrips,
      completedJobs: profile.totalTrips,
      isOnline: profile.isOnline,
      status: status,
      role: role,
      workPreference: switch (role) {
        PartnerRole.rider => WorkPreference.rides,
        PartnerRole.porter => WorkPreference.porter,
        PartnerRole.truckDriver => WorkPreference.truck,
        PartnerRole.fleetOwner => WorkPreference.truck,
      },
      city: '',
      activeVehicleId: profile.primaryVehicleId,
      vehicleType: profile.vehicleType ??
          (profile.partnerType?.toLowerCase().contains('rental') == true
              ? 'rental'
              : null),
      joinedAt: DateTime.now(),
    );
  }

  @override
  Future<bool> sendOtp(String phoneNumber) async {
    final res = await _api.sendOtp(mobile: _cleanDigits(phoneNumber));
    return res.success;
  }

  @override
  Future<bool> isRegistered(String phoneNumber) async {
    try {
      final status = await _api.checkApprovalStatus();
      return status.user != null || status.driver != null;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> isVerificationCompleted(String phoneNumber) async {
    try {
      final status = await _api.checkApprovalStatus();
      return status.isApproved;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<Partner?> getPartnerByPhone(String phoneNumber) async {
    return getCurrentPartner();
  }

  @override
  Future<Partner?> verifyOtp(String phoneNumber, String otp) async {
    final tokenRes = await _api.verifyOtp(
      mobile: _cleanDigits(phoneNumber),
      otp: otp,
    );
    if (tokenRes.isNewUser || tokenRes.redirectTo == 'registration') {
      return null;
    }
    return getCurrentPartner();
  }

  @override
  Future<Partner?> getCurrentPartner() async {
    try {
      final profile = await _api.getDriverProfile();
      return mapProfileToPartner(profile);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Partner> registerPartner({
    required String name,
    required String phone,
    required String email,
    required String city,
    required PartnerRole role,
    String? avatarUrl,
  }) async {
    final partnerTypeStr = switch (role) {
      PartnerRole.rider => 'rider',
      PartnerRole.porter => 'parcel_transportation',
      PartnerRole.truckDriver => 'truck_driver',
      PartnerRole.fleetOwner => 'fleet_owner',
    };
    final profile = await _api.registerDriver(
      DriverRegisterRequest(
        username: name.replaceAll(' ', '_').toLowerCase(),
        email: email,
        mobile: _cleanDigits(phone),
        partnerType: partnerTypeStr,
      ),
    );
    return mapProfileToPartner(profile)
        .copyWith(city: city, avatarUrl: avatarUrl);
  }

  @override
  Future<Partner> completeVerification(String phoneNumber) async {
    final partner = await getCurrentPartner();
    if (partner != null) return partner;
    throw Exception('Unable to fetch verified partner profile from backend.');
  }

  @override
  Future<void> logout() async {
    await _api.logout();
  }
}
