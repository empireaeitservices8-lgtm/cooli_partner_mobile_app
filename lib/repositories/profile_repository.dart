import '../core/network/api_endpoints.dart';
import '../models/models.dart';
import '../models/api/auth_api_models.dart';
import 'api/driver_api_repository.dart';
import 'auth_repository.dart';

abstract class ProfileRepository {
  Future<Partner> getProfile();
  Future<Partner> updateProfile({
    String? name,
    String? email,
    String? phone,
    String? city,
    WorkPreference? workPreference,
  });
  Future<bool> setOnlineStatus(bool isOnline);
  Future<BankAccount> getBankAccount({
    dynamic driverId,
    bool isRider = false,
    bool isBlackbuck = false,
  });
  Future<BankAccount> updateBankAccount(
    BankAccount account, {
    dynamic driverId,
    bool isRider = false,
    bool isBlackbuck = false,
    bool isFleetOwner = false,
  });
  Future<RatingSummary> getRatingSummary({dynamic driverId});
  Future<List<PartnerReview>> getReviews({dynamic driverId});
  Future<DriverRatingsResponse> getDriverRatingsData({
    dynamic driverId,
    bool isRider = false,
    bool isBlackbuck = false,
  });
  RatingSummary mapRatingSummary(DriverRatingsResponse response);
  List<PartnerReview> mapPartnerReviews(DriverRatingsResponse response);
}

class ApiProfileRepository implements ProfileRepository {
  final DriverApiRepository _api;
  DriverProfileModel? _cachedProfile;

  ApiProfileRepository(this._api);

  Partner _mapProfile(DriverProfileModel profile) {
    final role = switch (profile.partnerType?.toLowerCase()) {
      'parcel_transportation' || 'porter' => PartnerRole.porter,
      'truck_driver' || 'truck' => PartnerRole.truckDriver,
      'fleet_owner' || 'fleet' => PartnerRole.fleetOwner,
      _ => PartnerRole.rider,
    };
    final status = ApiAuthRepository.mapPartnerStatus(profile);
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
  Future<Partner> getProfile() async {
    final profile = await _api.getDriverProfile();
    _cachedProfile = profile;
    return _mapProfile(profile);
  }

  @override
  Future<Partner> updateProfile({
    String? name,
    String? email,
    String? phone,
    String? city,
    WorkPreference? workPreference,
  }) async {
    final current = _cachedProfile ?? await _api.getDriverProfile();
    final payload = <String, dynamic>{
      if (name != null) 'username': name,
      if (email != null) 'email': email,
      if (phone != null) 'mobile': phone,
      if (city != null) 'address': city,
    };
    final updated = current.id != null && payload.isNotEmpty
        ? await _api.updateDriverProfile(current.id, payload)
        : current;
    _cachedProfile = updated;
    return _mapProfile(updated).copyWith(
      city: city,
      workPreference: workPreference,
    );
  }

  @override
  Future<bool> setOnlineStatus(bool isOnline) async {
    return _api.toggleOnline(isOnline);
  }

  BankAccount _mapBankAccountResponse(DriverBankAccountResponse bank) {
    final fullAcc = bank.bankAccountNumber;
    final masked = bank.maskedAccountNumber.isNotEmpty
        ? bank.maskedAccountNumber
        : (fullAcc.length >= 4
            ? '•••• ${fullAcc.substring(fullAcc.length - 4)}'
            : fullAcc);
    final fallbackLabel =
        bank.displayLabel.isNotEmpty ? bank.displayLabel : 'Not added';
    final hasBankDetails = bank.bankName.isNotEmpty &&
        fullAcc.isNotEmpty &&
        bank.ifscCode.isNotEmpty;

    return BankAccount(
      id: bank.driverId?.toString() ?? '',
      accountHolderName: bank.accountHolderName,
      bankName: bank.bankName.isNotEmpty ? bank.bankName : fallbackLabel,
      accountNumber: masked.isNotEmpty ? masked : fallbackLabel,
      fullAccountNumber: fullAcc,
      ifscCode: bank.ifscCode.isNotEmpty ? bank.ifscCode : fallbackLabel,
      isVerified: hasBankDetails,
      isPrimary: true,
    );
  }

  @override
  Future<BankAccount> getBankAccount({
    dynamic driverId,
    bool isRider = false,
    bool isBlackbuck = false,
  }) async {
    final bank = isBlackbuck
        ? await _api.getBlackbuckBankAccount(blackbuckId: driverId)
        : (isRider
            ? await _api.getRiderBankAccount(driverId: driverId)
            : await _api.getDriverBankAccount(driverId: driverId));
    return _mapBankAccountResponse(bank);
  }

  @override
  Future<BankAccount> updateBankAccount(
    BankAccount account, {
    dynamic driverId,
    bool isRider = false,
    bool isBlackbuck = false,
    bool isFleetOwner = false,
  }) async {
    if (isFleetOwner) {
      final updated = await _api.updateFleetBankAccount(
        bankName: account.bankName,
        bankAccountNumber: account.fullAccountNumber,
        ifscCode: account.ifscCode,
      );
      return _mapBankAccountResponse(updated);
    }
    if (isBlackbuck) {
      final updated = await _api.updateBlackbuckBankAccount(
        blackbuckId: driverId,
        bankName: account.bankName,
        bankAccountNumber: account.fullAccountNumber,
        ifscCode: account.ifscCode,
      );
      return _mapBankAccountResponse(updated);
    }
    if (isRider) {
      final updated = await _api.updateRiderBankAccount(
        driverId: driverId,
        bankName: account.bankName,
        bankAccountNumber: account.fullAccountNumber,
        ifscCode: account.ifscCode,
      );
      return _mapBankAccountResponse(updated);
    }
    final updated = await _api.updateDriverBankAccount(
      driverId: driverId,
      bankName: account.bankName,
      bankAccountNumber: account.fullAccountNumber,
      ifscCode: account.ifscCode,
    );
    return _mapBankAccountResponse(updated);
  }

  @override
  Future<DriverRatingsResponse> getDriverRatingsData({
    dynamic driverId,
    bool isRider = false,
    bool isBlackbuck = false,
  }) {
    if (isBlackbuck) {
      return _api.getBlackbuckRatings(blackbuckId: driverId);
    }
    return isRider
        ? _api.getRiderRatings(driverId: driverId)
        : _api.getDriverRatings(driverId: driverId);
  }

  @override
  RatingSummary mapRatingSummary(DriverRatingsResponse response) {
    return RatingSummary(
      overallRating: response.overallRating,
      totalReviews: response.totalReviews,
      starCounts: response.ratingBreakdown,
    );
  }

  @override
  List<PartnerReview> mapPartnerReviews(DriverRatingsResponse response) {
    return response.reviews.map((r) {
      final rating = r['rating'] ?? r['score'] ?? r['stars'] ?? 0;
      final ratingVal = double.tryParse(rating.toString()) ?? 0.0;

      String firstNonEmpty(Iterable<dynamic> values, {String fallback = ''}) {
        for (final value in values) {
          final text = value?.toString().trim() ?? '';
          if (text.isNotEmpty && text.toLowerCase() != 'null') return text;
        }
        return fallback;
      }

      final customerData = r['customer'] ?? r['user'] ?? r['customer_details'];
      final customer = customerData is Map
          ? firstNonEmpty([
              customerData['full_name'],
              customerData['name'],
              customerData['username'],
              [
                customerData['first_name'],
                customerData['last_name'],
              ].where((part) => part != null && part.toString().trim().isNotEmpty).join(' '),
            ], fallback: 'Customer')
          : firstNonEmpty([
              customerData,
              r['customer_name'],
              r['reviewer_name'],
              r['customer_username'],
            ], fallback: 'Customer');
      final booking = r['booking'] is Map
          ? Map<String, dynamic>.from(r['booking'] as Map)
          : const <String, dynamic>{};
      final serviceStr = firstNonEmpty([
        r['service_type'],
        r['job_type'],
        booking['service_type'],
        booking['job_type'],
      ]).toLowerCase();
      final jobType = switch (serviceStr) {
        'porter' || 'parcel_transportation' || 'goods' => JobType.porter,
        'truck' || 'truck_driver' || 'transport' => JobType.truck,
        _ => JobType.ride,
      };
      final date = DateTime.tryParse(
            firstNonEmpty([
              r['created_at'],
              r['date'],
              r['reviewed_at'],
              booking['completed_at'],
              booking['created_at'],
            ]),
          ) ??
          DateTime.now();

      return PartnerReview(
        id: firstNonEmpty([r['id'], r['review_id']]),
        customerName: customer,
        rating: ratingVal,
        comment: firstNonEmpty([
          r['comment'],
          r['review'],
          r['feedback'],
          r['customer_comment'],
        ]),
        jobType: jobType,
        date: date,
      );
    }).toList();
  }

  @override
  Future<RatingSummary> getRatingSummary({dynamic driverId}) async {
    final response = await getDriverRatingsData(driverId: driverId);
    return mapRatingSummary(response);
  }

  @override
  Future<List<PartnerReview>> getReviews({dynamic driverId}) async {
    final response = await getDriverRatingsData(driverId: driverId);
    return mapPartnerReviews(response);
  }
}
