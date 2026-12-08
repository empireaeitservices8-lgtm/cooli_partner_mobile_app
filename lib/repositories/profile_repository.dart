import '../models/models.dart';
import '../models/api/auth_api_models.dart';
import 'api/driver_api_repository.dart';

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
  Future<BankAccount> getBankAccount();
  Future<BankAccount> updateBankAccount(BankAccount account);
  Future<RatingSummary> getRatingSummary();
  Future<List<PartnerReview>> getReviews();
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
    final status = switch (profile.verificationStatus?.toLowerCase()) {
      'pending' => PartnerStatus.pendingVerification,
      'suspended' || 'rejected' => PartnerStatus.suspended,
      _ => PartnerStatus.active,
    };
    final rawMobile = profile.mobile;
    final formattedPhone = rawMobile.isEmpty
        ? ''
        : (rawMobile.startsWith('+') ? rawMobile : '+91 $rawMobile');

    return Partner(
      id: profile.id?.toString() ?? '',
      name: profile.username,
      phone: formattedPhone,
      email: profile.email,
      avatarUrl: '',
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

  @override
  Future<BankAccount> getBankAccount() async {
    final profile = await _api.getDriverProfile();
    _cachedProfile = profile;
    final fullAcc = profile.bankAccountNumber ?? '';
    final masked = fullAcc.length >= 4
        ? '•••• ${fullAcc.substring(fullAcc.length - 4)}'
        : fullAcc;
    return BankAccount(
      id: profile.id?.toString() ?? '',
      accountHolderName: profile.username,
      bankName: profile.bankName ?? '',
      accountNumber: masked,
      fullAccountNumber: fullAcc,
      ifscCode: profile.ifscCode ?? '',
      isVerified: profile.verificationStatus?.toLowerCase() == 'approved',
      isPrimary: true,
    );
  }

  @override
  Future<BankAccount> updateBankAccount(BankAccount account) async {
    final current = _cachedProfile ?? await _api.getDriverProfile();
    if (current.id != null) {
      await _api.updateDriverProfile(current.id, {
        'bank_name': account.bankName,
        'bank_account_number': account.fullAccountNumber,
        'ifsc_code': account.ifscCode,
      });
    }
    return account;
  }

  @override
  Future<RatingSummary> getRatingSummary() async {
    final reviews = await getReviews();
    if (reviews.isEmpty) {
      final profile = await _api.getDriverProfile();
      return RatingSummary(
        overallRating: profile.rating,
        totalReviews: 0,
        starCounts: const {5: 0, 4: 0, 3: 0, 2: 0, 1: 0},
      );
    }

    final counts = <int, int>{5: 0, 4: 0, 3: 0, 2: 0, 1: 0};
    double totalScore = 0.0;
    for (final r in reviews) {
      final bucket = r.rating.round().clamp(1, 5);
      counts[bucket] = (counts[bucket] ?? 0) + 1;
      totalScore += r.rating;
    }

    return RatingSummary(
      overallRating: totalScore / reviews.length,
      totalReviews: reviews.length,
      starCounts: counts,
    );
  }

  @override
  Future<List<PartnerReview>> getReviews() async {
    final rawList = await _api.getRatings();
    return rawList.map((r) {
      final rating = r['rating'] ?? r['score'];
      final ratingVal = double.tryParse(rating?.toString() ?? '');
      if (ratingVal == null) {
        throw FormatException('Rating response is missing a valid score.');
      }

      final customerData = r['customer'];
      final customer = customerData is Map
          ? (customerData['username'] ?? customerData['name'] ?? '')
              .toString()
          : (r['customer_name'] ?? r['reviewer_name'] ?? '').toString();
      final serviceStr =
          (r['service_type'] ?? r['job_type'] ?? '').toString().toLowerCase();
      final jobType = switch (serviceStr) {
        'porter' || 'parcel_transportation' || 'goods' => JobType.porter,
        'truck' || 'truck_driver' || 'transport' => JobType.truck,
        _ => JobType.ride,
      };
      final date = DateTime.tryParse(
        (r['created_at'] ?? r['date'])?.toString() ?? '',
      );
      if (date == null) {
        throw FormatException('Rating response is missing a valid date.');
      }

      return PartnerReview(
        id: r['id']?.toString() ?? '',
        customerName: customer,
        rating: ratingVal,
        comment: (r['comment'] ?? r['review'] ?? r['feedback'] ?? '').toString(),
        jobType: jobType,
        date: date,
      );
    }).toList();
  }
}
