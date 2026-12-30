import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'package:dio/dio.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../../core/network/api_endpoints.dart';
import '../../core/network/api_exceptions.dart';
import '../../core/network/dio_client.dart';
import '../../models/api/api_models.dart';
import '../../services/user_preferences_service.dart';

abstract class DriverApiRepository {
  // Auth
  Future<SendOtpResponse> sendOtp(
      {required String mobile, String otpType = 'login'});
  Future<AuthTokenResponse> verifyOtp(
      {required String mobile, required String otp, String otpType = 'login'});
  Future<DriverProfileModel> registerDriver(DriverRegisterRequest request);
  Future<void> deleteAccount({required dynamic driverId});
  Future<CheckApprovalStatusResponse> checkApprovalStatus({String? statusToken});
  Future<dynamic> approveDriver(dynamic driverId);
  Future<dynamic> rejectDriver(dynamic driverId, {String? reason});
  Future<DriverLogoutResponse?> driverLogout({dynamic driverId});
  Future<DriverLogoutResponse?> riderLogout({dynamic driverId});
  Future<DriverLogoutResponse?> fleetLogout();
  Future<void> logout();

  // Driver Management
  Future<DriverProfileModel> getDriverProfile();
  Future<DriverProfileModel> getDriverProfileDetails({dynamic driverId});
  Future<DriverProfileModel> getFleetProfileDetails({dynamic driverId});
  Future<DriverProfileModel> getRiderProfileDetails({dynamic driverId});
  Future<DriverProfileModel> getBlackbuckProfileDetails({dynamic blackbuckId});
  Future<DriverDocumentsResponse> getDriverDocuments({dynamic driverId});
  Future<DriverDocumentsResponse> getFleetDocuments({dynamic driverId});
  Future<DriverDocumentsResponse> getRiderDocuments({dynamic driverId});
  Future<DriverDocumentsResponse> getBlackbuckDocuments({dynamic blackbuckId});
  Future<DriverBankAccountResponse> getDriverBankAccount({dynamic driverId});
  Future<DriverBankAccountResponse> getRiderBankAccount({dynamic driverId});
  Future<DriverBankAccountResponse> getBlackbuckBankAccount({
    dynamic blackbuckId,
  });
  Future<DriverBankAccountResponse> updateDriverBankAccount({
    required dynamic driverId,
    required String bankName,
    required String bankAccountNumber,
    required String ifscCode,
  });
  Future<DriverBankAccountResponse> updateFleetBankAccount({
    required String bankName,
    required String bankAccountNumber,
    required String ifscCode,
  });
  Future<DriverBankAccountResponse> updateBlackbuckBankAccount({
    required dynamic blackbuckId,
    required String bankName,
    required String bankAccountNumber,
    required String ifscCode,
  });
  Future<DriverBankAccountResponse> updateRiderBankAccount({
    required dynamic driverId,
    required String bankName,
    required String bankAccountNumber,
    required String ifscCode,
  });
  Future<DriverRatingsResponse> getDriverRatings({dynamic driverId});
  Future<DriverRatingsResponse> getRiderRatings({dynamic driverId});
  Future<DriverRatingsResponse> getBlackbuckRatings({dynamic blackbuckId});
  Future<DriverSafetySosResponse> getDriverSafetySos({dynamic driverId});
  Future<DriverSupportResponse> getDriverSupport({dynamic driverId});
  Future<DriverSupportResponse> getRiderSupport({dynamic driverId});
  Future<CreateDriverSupportTicketResponse> createDriverSupportTicket({
    required dynamic driverId,
    required String category,
    required String subject,
    required String description,
  });
  Future<DriverPrivacyPolicyResponse> getDriverPrivacyPolicy();
  Future<DriverPrivacyPolicyResponse> getRiderPrivacyPolicy();
  Future<DriverProfileModel> updateDriverProfile(
      dynamic id, Map<String, dynamic> data);
  Future<bool> updateLocation({required double lat, required double lng});
  Future<bool> toggleOnline(bool isOnline);
  Future<DriverDashboardModel> getDashboard();

  // Vehicle Management
  Future<List<RideVehicleType>> getRideVehicleTypes();
  Future<List<RideVehicleType>> getPorterVehicleTypes();
  Future<List<RideVehicleType>> getTransportVehicleTypes();
  Future<List<VehicleApiModel>> getVehicles();
  Future<List<VehicleApiModel>> getRentalVehicles();
  Future<List<VehicleApiModel>> getPorterVehicles({dynamic driverId});
  Future<List<VehicleApiModel>> getRiderVehicles({dynamic driverId});
  Future<VehicleApiModel> getVehicleById(dynamic vehicleId);
  Future<VehicleApiModel> getRentalVehicleById(dynamic vehicleId);
  Future<VehicleApiModel> getPorterVehicleById(dynamic vehicleId);
  Future<VehicleApiModel> getRiderVehicleById(dynamic vehicleId);
  Future<VehicleApiModel> addVehicle(VehicleApiModel vehicle);
  Future<VehicleApiModel> addRentalVehicle(VehicleApiModel vehicle);
  Future<VehicleApiModel> addFleetVehicle(VehicleApiModel vehicle);
  Future<VehicleApiModel> updateFleetVehicle(
      dynamic id, Map<String, dynamic> data);
  Future<VehicleApiModel> updateVehicle(dynamic id, Map<String, dynamic> data);
  Future<bool> updateVehicleStatus(dynamic id, String status);
  Future<bool> deleteVehicle(dynamic id);
  Future<bool> assignDriverToVehicle(dynamic id, Map<String, dynamic> data);

  // Bookings
  Future<void> syncFcmToken({String? token});
  Future<PendingBookingsPollResult> getPendingBookingsPollResult({
    bool singleEndpointOnly = false,
  });
  Future<BookingStatusResponse?> getBookingAvailabilityStatus(
    dynamic bookingId, {
    bool isRide = true,
    bool isParcel = false,
    bool singleEndpointOnly = false,
  });
  Future<List<BookingApiModel>> getPendingBookings();
  Future<List<BookingApiModel>> getRiderBookings();
  Future<List<BookingApiModel>> getParcelBookings();
  Future<List<BookingApiModel>> getTruckBookings();
  Future<AcceptBookingResponse> acceptDriverRequest(dynamic bookingId);
  Future<AcceptBookingResponse> acceptParcelBooking(dynamic bookingId);
  Future<ParcelWorkflowResponse> getParcelBookingWorkflow(dynamic bookingId);
  Future<ParcelWorkflowResponse> updateParcelBookingStatus(
    dynamic bookingId,
    String status,
  );
  Future<ParcelWorkflowResponse> markParcelGoodsLoaded(dynamic bookingId);
  Future<ParcelWorkflowResponse> markParcelInTransit(dynamic bookingId);
  Future<ParcelWorkflowResponse> verifyParcelReceiverPin(
    dynamic bookingId,
    String pin,
  );
  Future<bool> acceptBooking(dynamic id);
  Future<bool> rejectBooking(dynamic id);
  Future<BookingApiModel> updateBookingStatus(
    dynamic id,
    String status, {
    bool forceConsoleLog = false,
  });
  Future<BookingApiModel?> getBookingById(dynamic id);
  Future<VerifyBookingOtpResponse> verifyBookingOtp(
      dynamic bookingId, String otp);
  Future<CompleteBookingResponse> completeBooking(
    dynamic bookingId, {
    String upiId = '',
  });
  Future<PaymentQrModel> getBookingPaymentQr(
    dynamic bookingId, {
    String upiId = '',
  });
  Future<CancelBookingResponse> cancelDriverRide(
    dynamic bookingId, {
    required String reason,
  });
  Future<CancelBookingResponse> cancelBooking(
    dynamic bookingId, {
    required int userId,
    required String reason,
  });
  Future<dynamic> cancelGoodsBooking(
    dynamic bookingId, {
    dynamic driverId,
    String reason = 'Cancelled by driver',
  });
  Future<List<BookingApiModel>> getBookings();

  // Trips
  Future<List<TripApiModel>> getTrips();
  Future<TripApiModel> updateTripStatus(
    dynamic id,
    Map<String, dynamic> data, {
    bool forceConsoleLog = false,
  });
  Future<TripApiModel> uploadPod(
    dynamic id,
    Map<String, dynamic> podData, {
    bool forceConsoleLog = false,
  });

  // Wallet & Earnings
  Future<WalletApiModel> getWallet();
  Future<bool> withdrawEarnings(double amount);
  Future<EarningsSummaryModel> getEarningsSummary({
    int? month,
    int? year,
    String? date,
  });
  Future<List<Map<String, dynamic>>> getEarnings({
    int? month,
    int? year,
    String? date,
  });
  Future<PorterEarningsResponse> getRiderEarnings({
    dynamic driverId,
  });
  Future<PorterEarningsResponse> getPorterEarnings({
    dynamic driverId,
    required int month,
    required int year,
    bool showAllMonth = true,
  });
  Future<PorterEarningsResponse> getBlackbuckEarnings({
    required int userId,
    required int month,
    required int year,
    required String date,
  });
  Future<PorterEarningsResponse> getFleetEarnings({
    dynamic fleetOwnerId,
    required int month,
    required int year,
    required String date,
  });
  Future<List<WalletTransactionModel>> getWalletTransactions();

  // Loads & Quotations
  Future<List<LoadApiModel>> getLoads();
  Future<LoadApiModel?> getLoadById(dynamic loadId);
  Future<List<LoadApiModel>> getAvailableLoads();
  Future<List<LoadApiModel>> searchLoads({
    required String pickup,
    required String delivery,
    required String vehicleType,
  });
  Future<QuotationApiModel> submitQuotation(
      {required dynamic loadId, required double quotedPrice});
  Future<LoadBidResponse> submitLoadBid({
    required dynamic loadId,
    required String driverMobileNumber,
    required String driverName,
    required String truckNumber,
    required String truckType,
    required num bidAmount,
    required int etaHours,
  });
  Future<LoadBidResponse> submitFleetLoadBid({
    required dynamic loadId,
    required String bidAmount,
    required int etaHours,
    dynamic vehicleId,
    required String transporterName,
  });
  Future<Map<String, dynamic>> acceptFleetLoad({
    required dynamic loadId,
    dynamic vehicleId,
    required num finalFare,
    required String truckNumber,
    required String truckType,
  });
  Future<Map<String, dynamic>> acceptFleetBid({
    required dynamic bidId,
    dynamic vehicleId,
    required num finalFare,
    required String truckNumber,
    required String truckType,
  });
  Future<ParcelWorkflowResponse> getFleetCargoWorkflow(dynamic bookingOrLoadId);
  Future<ParcelWorkflowResponse> markFleetCargoGoingToPickup(
      dynamic bookingOrLoadId);
  Future<ParcelWorkflowResponse> markFleetCargoArrivedAtPickup(
      dynamic bookingOrLoadId);
  Future<ParcelWorkflowResponse> markFleetCargoGoodsLoaded(
      dynamic bookingOrLoadId);
  Future<ParcelWorkflowResponse> markFleetCargoInTransit(
      dynamic bookingOrLoadId);
  Future<ParcelWorkflowResponse> verifyFleetCargoReceiverPin(
      dynamic bookingOrLoadId);
  Future<ParcelWorkflowResponse> completeFleetCargoDelivery(
      dynamic bookingOrLoadId);
  Future<FleetCargoLocationResponse> getFleetCargoCustomerLocation(
      dynamic bookingOrLoadId);
  Future<List<BookingApiModel>> getFleetAssignedLoads();
  Future<FleetBidDetailsResponse?> getFleetBidDetails(dynamic bidId);
  Future<List<LoadBidModel>> getMyLoadBids();
  Future<List<QuotationApiModel>> getQuotations();
  Future<bool> acceptQuotation(dynamic id);

  // Notifications
  Future<List<NotificationApiModel>> getNotifications();
  Future<bool> markNotificationRead(dynamic id);
  Future<bool> markAllNotificationsRead();

  // Ratings & Support
  Future<List<Map<String, dynamic>>> getRatings();
  Future<bool> submitRating(Map<String, dynamic> data);
  Future<List<Map<String, dynamic>>> getSupportTickets();
  Future<Map<String, dynamic>> createSupportTicket(Map<String, dynamic> data);
  Future<Map<String, dynamic>> replySupportTicket(
      dynamic id, Map<String, dynamic> data);
}

/// Concrete Implementation using DioClient with full console logging
class DriverApiRepositoryImpl implements DriverApiRepository {
  final DioClient _client;

  DriverApiRepositoryImpl({DioClient? client})
      : _client = client ?? DioClient();

  Future<String?> _getFcmToken() async {
    if (defaultTargetPlatform != TargetPlatform.android) return null;

    try {
      return await FirebaseMessaging.instance.getToken();
    } on FirebaseException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  // ──────────────────────────── Authentication ────────────────────────────
  @override
  Future<SendOtpResponse> sendOtp({
    required String mobile,
    String otpType = 'login',
  }) async {
    final response = await _client.post(
      ApiEndpoints.sendOtp,
      data: {'mobile': mobile, 'otp_type': otpType},
    );
    return SendOtpResponse.fromJson(response.data);
  }

  @override
  Future<AuthTokenResponse> verifyOtp({
    required String mobile,
    required String otp,
    String otpType = 'login',
  }) async {
    final cleanDigits = mobile.replaceAll(RegExp(r'\D'), '');
    final formattedMobile = cleanDigits.length > 10
        ? cleanDigits.substring(cleanDigits.length - 10)
        : cleanDigits;
    final fcmToken = await _getFcmToken();
    final requestData = VerifyOtpRequest(
      mobile: formattedMobile,
      otp: otp.trim(),
      otpType: otpType,
      fcmToken: fcmToken,
    ).toJson();

    try {
      final response = await _client.post(
        ApiEndpoints.verifyOtp,
        data: requestData,
      );

      final resData = response.data;
      final tokenRes = AuthTokenResponse.fromJson(
        resData is Map<String, dynamic> ? resData : <String, dynamic>{},
      );

      // Save tokens if returned and approved
      if (tokenRes.access != null && tokenRes.access!.isNotEmpty) {
        await _client.setTokens(
          accessToken: tokenRes.access!,
          refreshToken: tokenRes.refresh,
        );
      }
      return tokenRes;
    } on ApiException catch (err) {
      if (err.statusCode == 403 && err.data is Map) {
        final payload = Map<String, dynamic>.from(err.data as Map);
        final tokenRes = AuthTokenResponse.fromJson(payload);
        if (tokenRes.isPending ||
            tokenRes.isRejected ||
            (tokenRes.statusToken != null &&
                tokenRes.statusToken!.isNotEmpty)) {
          await _client.clearTokens();
          return tokenRes;
        }
      }
      rethrow;
    }
  }

  @override
  Future<DriverProfileModel> registerDriver(
      DriverRegisterRequest request) async {
    final fcmToken = await _getFcmToken();
    final response = await _client.post(
      ApiEndpoints.registerDriver,
      data: request.toJson(fcmToken: fcmToken),
    );
    final data = response.data;
    if (data is Map<String, dynamic>) {
      if (data['success'] == false ||
          data['status'] == false ||
          data['error'] != null) {
        final msg = (data['error'] ??
                data['message'] ??
                data['detail'] ??
                'Registration failed.')
            .toString();
        throw ApiException(
          message: msg,
          statusCode: response.statusCode,
          data: data,
          endpoint: ApiEndpoints.registerDriver,
        );
      }
      final profile = DriverProfileModel.fromJson(data);
      if (profile.accessToken != null && profile.accessToken!.isNotEmpty) {
        await _client.setTokens(
          accessToken: profile.accessToken!,
          refreshToken: profile.refreshToken,
        );
      }
      return profile;
    }
    throw ApiException(
      message: 'Unexpected registration response format.',
      statusCode: response.statusCode,
      data: data,
      endpoint: ApiEndpoints.registerDriver,
    );
  }

  @override
  Future<void> deleteAccount({required dynamic driverId}) async {
    final id = driverId?.toString().trim() ?? '';
    if (id.isEmpty) {
      throw ArgumentError.value(driverId, 'driverId', 'Must not be empty.');
    }

    final response =
        await _client.delete(ApiEndpoints.deleteDriverProfile(id));
    final data = response.data;
    if (data is Map &&
        (data['success'] == false ||
            data['status'] == false ||
            data['error'] != null)) {
      throw ApiException(
        message: (data['error'] ?? data['message'] ?? data['detail'] ??
                'Account deletion failed.')
            .toString(),
        statusCode: response.statusCode,
        data: data,
        endpoint: ApiEndpoints.deleteDriverProfile(id),
      );
    }
  }

  @override
  Future<CheckApprovalStatusResponse> checkApprovalStatus({
    String? statusToken,
  }) async {
    final cleanStatusToken = statusToken?.trim();
    final useStatusToken =
        cleanStatusToken != null && cleanStatusToken.isNotEmpty;
    final response = await _client.get(
      ApiEndpoints.checkApprovalStatus,
      queryParameters:
          useStatusToken ? {'status_token': cleanStatusToken} : null,
      options: useStatusToken
          ? Options(
              headers: const {'no-auth': true},
              extra: const {'requiresAuth': false},
            )
          : null,
    );
    final data = response.data;
    return CheckApprovalStatusResponse.fromJson(
      data is Map<String, dynamic> ? data : <String, dynamic>{},
    );
  }

  @override
  Future<dynamic> approveDriver(dynamic driverId) async {
    final response = await _client.post(
      ApiEndpoints.approveDriver(driverId),
      data: {},
    );
    return response.data;
  }

  @override
  Future<dynamic> rejectDriver(dynamic driverId, {String? reason}) async {
    final response = await _client.post(
      ApiEndpoints.rejectDriver(driverId),
      data: reason != null && reason.isNotEmpty ? {'reason': reason} : {},
    );
    return response.data;
  }

  Future<DriverLogoutResponse?> _performLogout(
    String endpoint, {
    dynamic driverId,
    bool sendDriverId = true,
  }) async {
    dynamic resolvedDriverId = driverId;
    if (sendDriverId &&
        (resolvedDriverId == null ||
            resolvedDriverId.toString().trim().isEmpty)) {
      try {
        final fallback = await getDriverProfile();
        resolvedDriverId = fallback.id;
      } catch (_) {}
    }
    final parsedDriverId = sendDriverId
        ? int.tryParse(resolvedDriverId?.toString() ?? '') ?? resolvedDriverId
        : null;
    DriverLogoutResponse? logoutRes;
    try {
      final response = sendDriverId
          ? await _client.post(
              endpoint,
              data: {
                if (parsedDriverId != null &&
                    parsedDriverId.toString().trim().isNotEmpty)
                  'driver_id': parsedDriverId,
              },
            )
          : await _client.post(endpoint);
      final data = response.data;
      if (data is Map<String, dynamic>) {
        logoutRes = DriverLogoutResponse.fromJson(data);
      } else if (data is Map) {
        logoutRes =
            DriverLogoutResponse.fromJson(Map<String, dynamic>.from(data));
      }
    } finally {
      await _client.clearTokens();
    }
    return logoutRes;
  }

  @override
  Future<DriverLogoutResponse?> driverLogout({dynamic driverId}) =>
      _performLogout(ApiEndpoints.driverLogout, driverId: driverId);

  @override
  Future<DriverLogoutResponse?> riderLogout({dynamic driverId}) =>
      _performLogout(ApiEndpoints.riderLogout, driverId: driverId);

  @override
  Future<DriverLogoutResponse?> fleetLogout() =>
      _performLogout(ApiEndpoints.fleetLogout, sendDriverId: false);

  @override
  Future<void> logout() async {
    await _client.clearTokens();
  }

  // ──────────────────────── Driver Management ────────────────────────────
  @override
  Future<DriverProfileModel> getDriverProfile() async {
    String? savedDriverId;
    try {
      final savedAuth = await UserPreferencesService.getSavedAuthDetails();
      final rawId = savedAuth['partner_id']?.toString().trim();
      if (rawId != null && rawId.isNotEmpty) {
        savedDriverId = rawId;
      }
    } catch (_) {}

    bool hasProfileIdentity(DriverProfileModel model) =>
        model.id != null ||
        model.userId != null ||
        model.username.trim().isNotEmpty ||
        model.mobile.trim().isNotEmpty;

    DriverProfileModel? pickFromList(List<dynamic> list) {
      DriverProfileModel? fallback;
      for (final item in list) {
        if (item is Map) {
          final model =
              DriverProfileModel.fromJson(Map<String, dynamic>.from(item));
          if (!hasProfileIdentity(model)) continue;
          fallback ??= model;
          if (savedDriverId != null &&
              model.id?.toString().trim() == savedDriverId) {
            return model;
          }
        }
      }
      return fallback;
    }

    DriverProfileModel? parseProfilePayload(dynamic data) {
      if (data is List && data.isNotEmpty) {
        return pickFromList(data);
      } else if (data is Map) {
        final map = Map<String, dynamic>.from(data);
        final listCandidate = map['results'] ?? map['data'];
        if (listCandidate is List) {
          return pickFromList(listCandidate);
        }
        final model = DriverProfileModel.fromJson(map);
        return hasProfileIdentity(model) ? model : null;
      }
      return null;
    }

    if (savedDriverId != null && _client.isAuthenticated) {
      try {
        final res = await _client.get(ApiEndpoints.driverById(savedDriverId));
        final parsed = parseProfilePayload(res.data);
        if (parsed != null) {
          if (parsed.accessToken != null && parsed.accessToken!.isNotEmpty) {
            await _client.setTokens(
              accessToken: parsed.accessToken!,
              refreshToken: parsed.refreshToken,
            );
          }
          return parsed;
        }
      } catch (_) {}
    }

    try {
      final response = await _client.get(ApiEndpoints.drivers);
      final parsed = parseProfilePayload(response.data);
      if (parsed != null) {
        if (parsed.accessToken != null && parsed.accessToken!.isNotEmpty) {
          await _client.setTokens(
            accessToken: parsed.accessToken!,
            refreshToken: parsed.refreshToken,
          );
        }
        return parsed;
      }
    } catch (_) {
      if (!_client.isAuthenticated) rethrow;
    }

    if (_client.isAuthenticated) {
      for (final endpoint in [
        ApiEndpoints.driverProfile(),
        ApiEndpoints.fleetProfile,
        ApiEndpoints.riderProfile(),
        ApiEndpoints.blackbuckProfile(),
      ]) {
        try {
          final res = await _client.get(endpoint);
          final parsed = parseProfilePayload(res.data);
          if (parsed != null) {
            return parsed;
          }
        } catch (_) {}
      }
    }

    throw Exception('Empty driver profile response');
  }

  Map<String, dynamic>? _extractProfileMap(dynamic data) {
    if (data is Map) {
      final map = Map<String, dynamic>.from(data);
      final listCandidate = map['results'] ?? map['data'];
      if (listCandidate is List &&
          listCandidate.isNotEmpty &&
          listCandidate.first is Map) {
        return Map<String, dynamic>.from(listCandidate.first as Map);
      }
      if (listCandidate is Map) {
        return Map<String, dynamic>.from(listCandidate);
      }
      return map;
    }
    if (data is List && data.isNotEmpty && data.first is Map) {
      return Map<String, dynamic>.from(data.first as Map);
    }
    return null;
  }

  Future<Map<String, dynamic>> _resolveAndFetchDriverMap(
    String Function({dynamic driverId}) endpointBuilder, {
    dynamic driverId,
    required String errorMessage,
  }) async {
    dynamic resolvedDriverId = driverId;
    if (resolvedDriverId == null ||
        resolvedDriverId.toString().trim().isEmpty) {
      try {
        final fallback = await getDriverProfile();
        resolvedDriverId = fallback.id;
      } catch (_) {}
    }
    try {
      final response = await _client.get(
        endpointBuilder(driverId: resolvedDriverId),
      );
      final extracted = _extractProfileMap(response.data);
      if (extracted != null) {
        return extracted;
      }
    } catch (_) {
      final fallback = await getDriverProfile();
      if (fallback.id != null ||
          fallback.username.isNotEmpty ||
          fallback.mobile.isNotEmpty) {
        return {
          'id': fallback.id,
          'user': {
            'id': fallback.userId,
            'username': fallback.username,
            'email': fallback.email,
            'mobile': fallback.mobile,
            'profile_photo': fallback.profilePhoto,
            'address': fallback.address,
            'is_verified': fallback.isVerified,
          },
          'full_name': fallback.fullName,
          'partner_type': fallback.partnerType,
          'partner_label': fallback.partnerLabel,
          'verification_status': fallback.verificationStatus,
          'approval_status': fallback.approvalStatus,
          'is_approved': fallback.isApproved,
          'total_trips': fallback.totalTrips,
          'rating': fallback.rating.toString(),
          'vehicle_type': fallback.vehicleType,
          'is_online': fallback.isOnline,
        };
      }
      rethrow;
    }
    throw Exception(errorMessage);
  }

  @override
  Future<DriverProfileModel> getDriverProfileDetails({dynamic driverId}) async {
    final map = await _resolveAndFetchDriverMap(
      ApiEndpoints.driverProfile,
      driverId: driverId,
      errorMessage: 'Empty driver profile details response',
    );
    return DriverProfileModel.fromJson(map);
  }

  @override
  Future<DriverProfileModel> getFleetProfileDetails({dynamic driverId}) async {
    try {
      final response = await _client.get(ApiEndpoints.fleetProfile);
      final extracted = _extractProfileMap(response.data);
      if (extracted != null) {
        return DriverProfileModel.fromJson(extracted);
      }
    } catch (_) {}
    try {
      return await getDriverProfileDetails(driverId: driverId);
    } catch (_) {}
    return getDriverProfile();
  }

  @override
  Future<DriverProfileModel> getRiderProfileDetails({dynamic driverId}) async {
    final map = await _resolveAndFetchDriverMap(
      ApiEndpoints.riderProfile,
      driverId: driverId,
      errorMessage: 'Empty rider profile details response',
    );
    return DriverProfileModel.fromJson(map);
  }

  @override
  Future<DriverProfileModel> getBlackbuckProfileDetails({
    dynamic blackbuckId,
  }) async {
    final map = await _resolveAndFetchDriverMap(
      ({dynamic driverId}) =>
          ApiEndpoints.blackbuckProfile(blackbuckId: driverId),
      driverId: blackbuckId,
      errorMessage: 'Empty BlackBuck profile details response',
    );
    return DriverProfileModel.fromJson(map);
  }

  @override
  Future<DriverDocumentsResponse> getDriverDocuments({dynamic driverId}) async {
    final map = await _resolveAndFetchDriverMap(
      ApiEndpoints.driverDocuments,
      driverId: driverId,
      errorMessage: 'Empty driver documents response',
    );
    return DriverDocumentsResponse.fromJson(map);
  }

  @override
  Future<DriverDocumentsResponse> getFleetDocuments({dynamic driverId}) async {
    final map = await _resolveAndFetchDriverMap(
      ({dynamic driverId}) => ApiEndpoints.fleetDocuments(driverId: driverId),
      driverId: driverId,
      errorMessage: 'Empty fleet documents response',
    );
    return DriverDocumentsResponse.fromJson(map);
  }

  @override
  Future<DriverDocumentsResponse> getRiderDocuments({dynamic driverId}) async {
    final map = await _resolveAndFetchDriverMap(
      ApiEndpoints.riderDocuments,
      driverId: driverId,
      errorMessage: 'Empty rider documents response',
    );
    return DriverDocumentsResponse.fromJson(map);
  }

  @override
  Future<DriverDocumentsResponse> getBlackbuckDocuments({
    dynamic blackbuckId,
  }) async {
    final map = await _resolveAndFetchDriverMap(
      ({dynamic driverId}) =>
          ApiEndpoints.blackbuckDocuments(blackbuckId: driverId),
      driverId: blackbuckId,
      errorMessage: 'Empty BlackBuck documents response',
    );
    return DriverDocumentsResponse.fromJson(map);
  }

  @override
  Future<DriverBankAccountResponse> getDriverBankAccount({
    dynamic driverId,
  }) async {
    final map = await _resolveAndFetchDriverMap(
      ApiEndpoints.driverBankAccount,
      driverId: driverId,
      errorMessage: 'Empty driver bank account response',
    );
    return DriverBankAccountResponse.fromJson(map);
  }

  @override
  Future<DriverBankAccountResponse> getRiderBankAccount({
    dynamic driverId,
  }) async {
    final map = await _resolveAndFetchDriverMap(
      ApiEndpoints.riderBankAccount,
      driverId: driverId,
      errorMessage: 'Empty rider bank account response',
    );
    return DriverBankAccountResponse.fromJson(map);
  }

  @override
  Future<DriverBankAccountResponse> getBlackbuckBankAccount({
    dynamic blackbuckId,
  }) async {
    final map = await _resolveAndFetchDriverMap(
      ({dynamic driverId}) =>
          ApiEndpoints.blackbuckBankAccount(blackbuckId: driverId),
      driverId: blackbuckId,
      errorMessage: 'Empty BlackBuck bank account response',
    );
    return DriverBankAccountResponse.fromJson(map);
  }

  @override
  Future<DriverBankAccountResponse> updateDriverBankAccount({
    required dynamic driverId,
    required String bankName,
    required String bankAccountNumber,
    required String ifscCode,
  }) async {
    final parsedDriverId = int.tryParse(driverId?.toString() ?? '') ?? driverId;
    final response = await _client.patch(
      ApiEndpoints.driverBankAccount(),
      data: {
        'driver_id': parsedDriverId,
        'bank_name': bankName,
        'bank_account_number': bankAccountNumber,
        'ifsc_code': ifscCode,
      },
    );
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return DriverBankAccountResponse.fromJson(data);
    }
    if (data is Map) {
      return DriverBankAccountResponse.fromJson(
        Map<String, dynamic>.from(data),
      );
    }
    throw Exception('Empty driver bank account update response');
  }

  @override
  Future<DriverBankAccountResponse> updateFleetBankAccount({
    required String bankName,
    required String bankAccountNumber,
    required String ifscCode,
  }) async {
    final response = await _client.patch(
      ApiEndpoints.fleetBankAccount,
      data: {
        'bank_account_number': bankAccountNumber,
        'bank_name': bankName,
        'ifsc_code': ifscCode,
      },
    );
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return DriverBankAccountResponse.fromJson(data);
    }
    if (data is Map) {
      return DriverBankAccountResponse.fromJson(
        Map<String, dynamic>.from(data),
      );
    }
    throw Exception('Empty fleet bank account update response');
  }

  @override
  Future<DriverBankAccountResponse> updateBlackbuckBankAccount({
    required dynamic blackbuckId,
    required String bankName,
    required String bankAccountNumber,
    required String ifscCode,
  }) async {
    final response = await _client.patch(
      ApiEndpoints.blackbuckBankAccount(blackbuckId: blackbuckId),
      data: {
        'bank_name': bankName,
        'bank_account_number': bankAccountNumber,
        'ifsc_code': ifscCode,
      },
    );
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return DriverBankAccountResponse.fromJson(data);
    }
    if (data is Map) {
      return DriverBankAccountResponse.fromJson(
        Map<String, dynamic>.from(data),
      );
    }
    throw Exception('Empty BlackBuck bank account update response');
  }

  @override
  Future<DriverBankAccountResponse> updateRiderBankAccount({
    required dynamic driverId,
    required String bankName,
    required String bankAccountNumber,
    required String ifscCode,
  }) async {
    dynamic resolvedDriverId = driverId;
    if (resolvedDriverId == null ||
        resolvedDriverId.toString().trim().isEmpty) {
      try {
        final fallback = await getDriverProfile();
        resolvedDriverId = fallback.id;
      } catch (_) {}
    }
    final parsedDriverId =
        int.tryParse(resolvedDriverId?.toString() ?? '') ?? resolvedDriverId;
    final response = await _client.patch(
      ApiEndpoints.updateRiderBankAccount,
      data: {
        'driver_id': parsedDriverId,
        'bank_name': bankName,
        'bank_account_number': bankAccountNumber,
        'ifsc_code': ifscCode,
      },
    );
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return DriverBankAccountResponse.fromJson(data);
    }
    if (data is Map) {
      return DriverBankAccountResponse.fromJson(
          Map<String, dynamic>.from(data));
    }
    throw Exception('Empty rider bank account update response');
  }

  @override
  Future<DriverRatingsResponse> getDriverRatings({dynamic driverId}) async {
    final map = await _resolveAndFetchDriverMap(
      ApiEndpoints.driverRatings,
      driverId: driverId,
      errorMessage: 'Empty driver ratings response',
    );
    return DriverRatingsResponse.fromJson(map);
  }

  @override
  Future<DriverRatingsResponse> getRiderRatings({dynamic driverId}) async {
    final map = await _resolveAndFetchDriverMap(
      ApiEndpoints.riderRatings,
      driverId: driverId,
      errorMessage: 'Empty rider ratings response',
    );
    return DriverRatingsResponse.fromJson(map);
  }

  @override
  Future<DriverRatingsResponse> getBlackbuckRatings({
    dynamic blackbuckId,
  }) async {
    final map = await _resolveAndFetchDriverMap(
      ({dynamic driverId}) =>
          ApiEndpoints.blackbuckRatings(blackbuckId: driverId),
      driverId: blackbuckId,
      errorMessage: 'Empty BlackBuck ratings response',
    );
    return DriverRatingsResponse.fromJson(map);
  }

  @override
  Future<DriverSafetySosResponse> getDriverSafetySos({dynamic driverId}) async {
    final map = await _resolveAndFetchDriverMap(
      ApiEndpoints.driverSafetySos,
      driverId: driverId,
      errorMessage: 'Empty driver safety SOS response',
    );
    return DriverSafetySosResponse.fromJson(map);
  }

  @override
  Future<DriverSupportResponse> getDriverSupport({dynamic driverId}) async {
    final map = await _resolveAndFetchDriverMap(
      ApiEndpoints.driverSupport,
      driverId: driverId,
      errorMessage: 'Empty driver support response',
    );
    return DriverSupportResponse.fromJson(map);
  }

  @override
  Future<DriverSupportResponse> getRiderSupport({dynamic driverId}) async {
    final map = await _resolveAndFetchDriverMap(
      ApiEndpoints.riderSupport,
      driverId: driverId,
      errorMessage: 'Empty rider support response',
    );
    return DriverSupportResponse.fromJson(map);
  }

  @override
  Future<CreateDriverSupportTicketResponse> createDriverSupportTicket({
    required dynamic driverId,
    required String category,
    required String subject,
    required String description,
  }) async {
    dynamic resolvedDriverId = driverId;
    if (resolvedDriverId == null ||
        resolvedDriverId.toString().trim().isEmpty) {
      try {
        final fallback = await getDriverProfile();
        resolvedDriverId = fallback.id;
      } catch (_) {}
    }
    final parsedDriverId =
        int.tryParse(resolvedDriverId?.toString() ?? '') ?? resolvedDriverId;
    final response = await _client.post(
      ApiEndpoints.createDriverSupportTicket,
      data: {
        'driver_id': parsedDriverId,
        'category': category,
        'subject': subject,
        'description': description,
      },
    );
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return CreateDriverSupportTicketResponse.fromJson(data);
    }
    if (data is Map) {
      return CreateDriverSupportTicketResponse.fromJson(
          Map<String, dynamic>.from(data));
    }
    return const CreateDriverSupportTicketResponse(
      message: 'Support ticket created successfully',
    );
  }

  Future<DriverPrivacyPolicyResponse> _fetchPrivacyPolicy(
      String endpoint) async {
    final response = await _client.get(endpoint);
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return DriverPrivacyPolicyResponse.fromJson(data);
    }
    if (data is Map) {
      return DriverPrivacyPolicyResponse.fromJson(
          Map<String, dynamic>.from(data));
    }
    throw Exception('Empty privacy policy response');
  }

  @override
  Future<DriverPrivacyPolicyResponse> getDriverPrivacyPolicy() =>
      _fetchPrivacyPolicy(ApiEndpoints.driverPrivacyPolicy);

  @override
  Future<DriverPrivacyPolicyResponse> getRiderPrivacyPolicy() =>
      _fetchPrivacyPolicy(ApiEndpoints.riderPrivacyPolicy);

  @override
  Future<DriverProfileModel> updateDriverProfile(
    dynamic id,
    Map<String, dynamic> data,
  ) async {
    final response = await _client.put(
      ApiEndpoints.driverById(id),
      data: data,
    );
    return DriverProfileModel.fromJson(response.data);
  }

  @override
  Future<bool> updateLocation(
      {required double lat, required double lng}) async {
    final response = await _client.post(
      ApiEndpoints.updateLocation,
      data: {'lat': lat.toString(), 'lng': lng.toString()},
    );
    return response.statusCode == 200 || response.statusCode == 201;
  }

  @override
  Future<bool> toggleOnline(bool isOnline) async {
    final response = await _client.post(
      ApiEndpoints.toggleOnline,
      data: {'is_online': isOnline},
    );
    final data = response.data;
    if (data is Map) {
      final raw = data['is_online'] ??
          (data['driver'] is Map ? (data['driver'] as Map)['is_online'] : null);
      if (raw is bool) return raw;
      if (raw is num) return raw != 0;
      if (raw != null) {
        final str = raw.toString().toLowerCase().trim();
        if (str == 'true' || str == '1') return true;
        if (str == 'false' || str == '0') return false;
      }
    }
    return isOnline;
  }

  @override
  Future<DriverDashboardModel> getDashboard() async {
    final response = await _client.get(ApiEndpoints.driverDashboard);
    return DriverDashboardModel.fromJson(
      response.data is Map<String, dynamic>
          ? response.data
          : <String, dynamic>{},
    );
  }

  // ──────────────────────── Vehicle Management ───────────────────────────
  Future<List<RideVehicleType>> _fetchVehicleTypes(String endpoint) async {
    try {
      final response = await _client.get(
        endpoint,
        options: Options(
          extra: {'requiresAuth': false},
          validateStatus: (status) => status != null && status < 500,
        ),
      );
      final data = response.data;
      if (response.statusCode == 200 && data is List) {
        return data
            .map((e) => RideVehicleType.fromJson(
                e is Map<String, dynamic> ? e : <String, dynamic>{}))
            .where((vt) => vt.isActive)
            .toList();
      }
    } catch (_) {}
    return [];
  }

  @override
  Future<List<RideVehicleType>> getRideVehicleTypes() =>
      _fetchVehicleTypes(ApiEndpoints.rideVehicleTypes);

  @override
  Future<List<RideVehicleType>> getPorterVehicleTypes() =>
      _fetchVehicleTypes(ApiEndpoints.porterVehicleTypes);

  @override
  Future<List<RideVehicleType>> getTransportVehicleTypes() =>
      _fetchVehicleTypes(ApiEndpoints.transportVehicleTypes);

  List<VehicleApiModel> _parseVehicleListResponse(dynamic data) {
    if (data is List) {
      return data
          .whereType<Map>()
          .map((e) => VehicleApiModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    if (data is Map) {
      final map = Map<String, dynamic>.from(data);
      final listCandidate = map['data'] ?? map['results'] ?? map['vehicles'];
      if (listCandidate is List) {
        return listCandidate
            .whereType<Map>()
            .map((e) => VehicleApiModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      if (map.containsKey('id') ||
          map.containsKey('vehicle_id') ||
          map.containsKey('vehicle_number') ||
          map['vehicle'] is Map) {
        return [VehicleApiModel.fromJson(map)];
      }
    }
    return [];
  }

  @override
  Future<List<VehicleApiModel>> getVehicles() async {
    final response = await _client.get(ApiEndpoints.vehicles);
    return _parseVehicleListResponse(response.data);
  }

  @override
  Future<List<VehicleApiModel>> getRentalVehicles() async {
    final response = await _client.get(ApiEndpoints.rentalVehicles);
    return _parseVehicleListResponse(response.data);
  }

  Future<List<VehicleApiModel>> _fetchPartnerVehiclesList(
    String Function({dynamic driverId}) endpointBuilder, {
    dynamic driverId,
  }) async {
    dynamic resolvedDriverId = driverId;
    if (resolvedDriverId == null ||
        resolvedDriverId.toString().trim().isEmpty) {
      try {
        final fallback = await getDriverProfile();
        resolvedDriverId = fallback.id;
      } catch (_) {}
    }
    final response =
        await _client.get(endpointBuilder(driverId: resolvedDriverId));
    return _parseVehicleListResponse(response.data);
  }

  @override
  Future<List<VehicleApiModel>> getPorterVehicles({dynamic driverId}) =>
      _fetchPartnerVehiclesList(
        ApiEndpoints.porterVehicles,
        driverId: driverId,
      );

  @override
  Future<List<VehicleApiModel>> getRiderVehicles({dynamic driverId}) =>
      _fetchPartnerVehiclesList(
        ApiEndpoints.riderVehicles,
        driverId: driverId,
      );

  Future<VehicleApiModel> _fetchVehicleByEndpoint(
    String endpoint,
    String errorMessage,
  ) async {
    final response = await _client.get(endpoint);
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return VehicleApiModel.fromJson(data);
    }
    if (data is Map) {
      return VehicleApiModel.fromJson(Map<String, dynamic>.from(data));
    }
    throw Exception(errorMessage);
  }

  @override
  Future<VehicleApiModel> getPorterVehicleById(dynamic vehicleId) =>
      _fetchVehicleByEndpoint(
        ApiEndpoints.porterVehicleById(vehicleId),
        'Empty porter vehicle response',
      );

  @override
  Future<VehicleApiModel> getVehicleById(dynamic vehicleId) =>
      _fetchVehicleByEndpoint(
        ApiEndpoints.vehicleById(vehicleId),
        'Empty vehicle response',
      );

  @override
  Future<VehicleApiModel> getRentalVehicleById(dynamic vehicleId) =>
      _fetchVehicleByEndpoint(
        ApiEndpoints.rentalVehicleById(vehicleId),
        'Empty rental vehicle response',
      );

  @override
  Future<VehicleApiModel> getRiderVehicleById(dynamic vehicleId) =>
      _fetchVehicleByEndpoint(
        ApiEndpoints.riderVehicleById(vehicleId),
        'Empty rider vehicle response',
      );

  @override
  Future<VehicleApiModel> addVehicle(VehicleApiModel vehicle) async {
    dynamic postData = vehicle.toJson();

    // If documents are attached as byte arrays or files, send as FormData
    if (vehicle.rcDocumentBytes != null ||
        vehicle.insuranceDocumentBytes != null ||
        vehicle.pollutionCertificateBytes != null) {
      final map = Map<String, dynamic>.from(vehicle.toJson());
      final safeVehicleNumber = vehicle.vehicleNumber.replaceAll(' ', '_');

      if (vehicle.rcDocumentBytes != null) {
        map['rc_document'] = MultipartFile.fromBytes(
          vehicle.rcDocumentBytes!,
          filename: 'rc_doc_$safeVehicleNumber.jpg',
        );
      }
      if (vehicle.insuranceDocumentBytes != null) {
        map['insurance_document'] = MultipartFile.fromBytes(
          vehicle.insuranceDocumentBytes!,
          filename: 'insurance_$safeVehicleNumber.jpg',
        );
      }
      if (vehicle.pollutionCertificateBytes != null) {
        map['pollution_certificate'] = MultipartFile.fromBytes(
          vehicle.pollutionCertificateBytes!,
          filename: 'pollution_$safeVehicleNumber.jpg',
        );
      }
      postData = FormData.fromMap(map);
    }

    try {
      final response = await _client.post(
        ApiEndpoints.vehicles,
        data: postData,
      );
      return VehicleApiModel.fromJson(response.data);
    } catch (e) {
      // If multipart fails, try JSON fallback
      if (postData is FormData) {
        final fallbackResponse = await _client.post(
          ApiEndpoints.vehicles,
          data: vehicle.toJson(),
        );
        return VehicleApiModel.fromJson(fallbackResponse.data);
      }
      rethrow;
    }
  }

  @override
  Future<VehicleApiModel> addRentalVehicle(VehicleApiModel vehicle) async {
    final makeModel = [vehicle.brand, vehicle.model]
        .where((part) => part.trim().isNotEmpty)
        .join(' ');
    final response = await _client.post(
      ApiEndpoints.addRentalVehicle,
      data: {
        'vehicle_category': 'rental',
        'make_model_name':
            makeModel.isNotEmpty ? makeModel : (vehicle.displayName ?? ''),
        'registration_number': vehicle.vehicleNumber,
        'payload_capacity': vehicle.capacity,
        'fuel_type': vehicle.fuelType.toLowerCase(),
        'rc_book_number': vehicle.rcBookNumber ?? '',
      },
    );
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return VehicleApiModel.fromJson(data);
    }
    if (data is Map) {
      return VehicleApiModel.fromJson(Map<String, dynamic>.from(data));
    }
    throw Exception('Empty rental vehicle creation response');
  }

  @override
  Future<VehicleApiModel> addFleetVehicle(VehicleApiModel vehicle) async {
    final category = switch (vehicle.vehicleType.toLowerCase().trim()) {
      'heavytruck' || 'heavy_truck' => 'heavy_truck',
      'pickuptruck' || 'pickup_truck' || 'medium_truck' => 'medium_truck',
      'minitruck' || 'mini_truck' || 'small_truck' => 'small_truck',
      'container' => 'container',
      _ => vehicle.vehicleType,
    };
    final makeModel = [vehicle.brand, vehicle.model]
        .where((part) => part.trim().isNotEmpty)
        .join(' ');
    final rcDocDataUri =
        (vehicle.rcDocumentBytes != null && vehicle.rcDocumentBytes!.isNotEmpty)
            ? 'data:image/jpeg;base64,${base64Encode(vehicle.rcDocumentBytes!)}'
            : null;
    final effectiveCapacity =
        vehicle.capacity.trim().isNotEmpty ? vehicle.capacity.trim() : '16.0 Ton';
    final effectiveFuel =
        vehicle.fuelType.trim().isNotEmpty ? vehicle.fuelType.trim().toLowerCase() : 'diesel';
    final effectiveRcNumber = (vehicle.rcBookNumber ?? '').trim().isNotEmpty
        ? vehicle.rcBookNumber!.trim()
        : vehicle.vehicleNumber.trim();
    final response = await _client.post(
      ApiEndpoints.addFleetVehicle,
      data: {
        if (vehicle.driver != null) 'driver': vehicle.driver,
        'vehicle_category': category,
        'make_model_name': makeModel,
        'registration_number': vehicle.vehicleNumber,
        'payload_capacity': effectiveCapacity,
        'fuel_type': effectiveFuel,
        'rc_book_number': effectiveRcNumber,
        if (rcDocDataUri != null) 'rc_document': rcDocDataUri,
      },
    );
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return VehicleApiModel.fromJson(data);
    }
    if (data is Map) {
      return VehicleApiModel.fromJson(Map<String, dynamic>.from(data));
    }
    throw Exception('Empty fleet vehicle creation response');
  }

  @override
  Future<VehicleApiModel> updateFleetVehicle(
      dynamic id, Map<String, dynamic> data) async {
    Response response;
    try {
      response = await _client.put(
        ApiEndpoints.updateFleetVehicle(id),
        data: data,
      );
    } on ApiException catch (e) {
      if (e.statusCode == 404) {
        response = await _client.put(
          ApiEndpoints.vehicleById(id),
          data: data,
        );
      } else {
        rethrow;
      }
    }
    final resData = response.data;
    if (resData is Map<String, dynamic>) {
      return VehicleApiModel.fromJson(resData);
    }
    if (resData is Map) {
      return VehicleApiModel.fromJson(Map<String, dynamic>.from(resData));
    }
    final statusCode = response.statusCode ?? 0;
    if (statusCode >= 200 && statusCode < 300) {
      return VehicleApiModel(
        id: id,
        vehicleNumber: '',
        vehicleType: '',
        brand: data['brand']?.toString() ?? '',
        model: data['model']?.toString() ?? '',
        capacity: '',
        fuelType: '',
        status: data['status']?.toString() ?? 'available',
      );
    }
    throw Exception('Empty fleet vehicle update response');
  }

  @override
  Future<VehicleApiModel> updateVehicle(
      dynamic id, Map<String, dynamic> data) async {
    final response = await _client.put(
      ApiEndpoints.vehicleById(id),
      data: data,
    );
    return VehicleApiModel.fromJson(response.data);
  }

  @override
  Future<bool> updateVehicleStatus(dynamic id, String status) async {
    final response = await _client.post(
      ApiEndpoints.updateVehicleStatus(id),
      data: {'status': status},
    );
    return response.statusCode == 200 || response.statusCode == 201;
  }

  @override
  Future<bool> deleteVehicle(dynamic id) async {
    final response = await _client.delete(ApiEndpoints.vehicleById(id));
    return response.statusCode == 200 || response.statusCode == 204;
  }

  @override
  Future<bool> assignDriverToVehicle(
      dynamic id, Map<String, dynamic> data) async {
    final response = await _client.post(
      ApiEndpoints.assignDriverToVehicle(id),
      data: data,
    );
    return response.statusCode == 200 || response.statusCode == 201;
  }

  // ─────────────────────────── Bookings ──────────────────────────────────
  @override
  Future<void> syncFcmToken({String? token}) async {
    try {
      final storedJwt = await _client.getStoredAccessToken();
      if (storedJwt == null || storedJwt.isEmpty) return;
      final resolvedToken = (token != null && token.trim().isNotEmpty)
          ? token.trim()
          : await _getFcmToken();
      if (resolvedToken == null || resolvedToken.isEmpty) return;
      await _client.post(
        ApiEndpoints.updateFcmToken,
        data: {'fcm_token': resolvedToken},
      );
    } catch (_) {}
  }

  @override
  Future<PendingBookingsPollResult> getPendingBookingsPollResult({
    bool singleEndpointOnly = false,
  }) async {
    final endpoints = singleEndpointOnly
        ? [ApiEndpoints.pendingDriverBookings]
        : [
            ApiEndpoints.pendingDriverBookings,
            ApiEndpoints.pendingDriverRequests,
            ApiEndpoints.riderPendingRequests,
            ApiEndpoints.pendingBookings,
          ];
    for (final endpoint in endpoints) {
      try {
        final response = await _client.get(endpoint);
        final parsed = PendingBookingsPollResult.fromJson(response.data);
        if (singleEndpointOnly ||
            parsed.pendingRequests.isNotEmpty ||
            parsed.cancelledBookingIds.isNotEmpty ||
            (response.data is Map &&
                ((response.data as Map).containsKey('pending_requests') ||
                    (response.data as Map)
                        .containsKey('cancelled_booking_ids')))) {
          return parsed;
        }
      } catch (_) {}
    }
    return const PendingBookingsPollResult();
  }

  @override
  Future<BookingStatusResponse?> getBookingAvailabilityStatus(
    dynamic bookingId, {
    bool isRide = true,
    bool isParcel = false,
    bool singleEndpointOnly = false,
  }) async {
    final idStr = bookingId?.toString().trim() ?? '';
    if (idStr.isEmpty) return null;
    final cleanId = idStr.replaceAll(RegExp(r'^[^\d]+'), '');
    final targetId = cleanId.isNotEmpty ? cleanId : idStr;
    final endpoints = singleEndpointOnly
        ? [
            isParcel
                ? ApiEndpoints.parcelBookingStatus(targetId)
                : (isRide
                    ? ApiEndpoints.riderBookingStatus(targetId)
                    : ApiEndpoints.bookingStatus(targetId)),
          ]
        : (isParcel
            ? [
                ApiEndpoints.parcelBookingStatus(targetId),
                ApiEndpoints.bookingStatus(targetId),
                ApiEndpoints.riderBookingStatus(targetId),
              ]
            : (isRide
                ? [
                    ApiEndpoints.riderBookingStatus(targetId),
                    ApiEndpoints.bookingStatus(targetId),
                  ]
                : [
                    ApiEndpoints.bookingStatus(targetId),
                    ApiEndpoints.parcelBookingStatus(targetId),
                    ApiEndpoints.riderBookingStatus(targetId),
                  ]));
    for (final endpoint in endpoints) {
      try {
        final response = await _client.get(endpoint);
        if (response.data is Map) {
          return BookingStatusResponse.fromJson(
            Map<String, dynamic>.from(response.data as Map),
          );
        }
      } on ApiException catch (e) {
        if (e.statusCode == 404 || e.statusCode == 410) {
          return BookingStatusResponse(
            bookingId: targetId,
            status: 'cancelled',
            isCancelled: true,
            isAvailable: false,
          );
        }
      } catch (_) {}
    }
    return null;
  }

  @override
  Future<List<BookingApiModel>> getPendingBookings() async {
    final result = await getPendingBookingsPollResult();
    return result.pendingRequests;
  }

  AcceptBookingResponse _parseAcceptBookingResponse(
    dynamic data,
    dynamic fallbackBookingId,
  ) {
    if (data is Map<String, dynamic>) {
      return AcceptBookingResponse.fromJson(data);
    }
    if (data is Map) {
      return AcceptBookingResponse.fromJson(Map<String, dynamic>.from(data));
    }
    return AcceptBookingResponse(
      message: 'Booking accepted successfully',
      bookingId: fallbackBookingId,
      status: 'driver_assigned',
    );
  }

  @override
  Future<AcceptBookingResponse> acceptDriverRequest(dynamic bookingId) async {
    final parsedId = int.tryParse(bookingId.toString()) ?? bookingId;
    dynamic driverId;
    try {
      final savedAuth = await UserPreferencesService.getSavedAuthDetails();
      final rawDriverId = savedAuth['partner_id']?.toString().trim();
      if (rawDriverId != null && rawDriverId.isNotEmpty) {
        driverId = int.tryParse(rawDriverId) ?? rawDriverId;
      }
    } catch (_) {}
    final response = await _client.post(
      ApiEndpoints.driverAcceptRequest,
      data: {
        'booking_id': parsedId,
        if (driverId != null) 'driver_id': driverId,
      },
    );
    return _parseAcceptBookingResponse(response.data, parsedId);
  }

  @override
  Future<AcceptBookingResponse> acceptParcelBooking(dynamic bookingId) async {
    final parsedId = int.tryParse(bookingId.toString()) ?? bookingId;
    final response = await _client.post(
      ApiEndpoints.acceptParcelBooking(parsedId),
    );
    return _parseAcceptBookingResponse(response.data, parsedId);
  }

  ParcelWorkflowResponse _parseParcelWorkflowResponse(
    dynamic data,
    dynamic fallbackBookingId,
  ) {
    if (data is Map<String, dynamic>) {
      return ParcelWorkflowResponse.fromJson(data);
    }
    if (data is Map) {
      return ParcelWorkflowResponse.fromJson(Map<String, dynamic>.from(data));
    }
    return ParcelWorkflowResponse(
      booking: BookingApiModel(
        id: fallbackBookingId,
        status: 'driver_assigned',
        pickupLocation: '',
        deliveryLocation: '',
      ),
    );
  }

  @override
  Future<ParcelWorkflowResponse> getParcelBookingWorkflow(
      dynamic bookingId) async {
    final parsedId = int.tryParse(bookingId.toString()) ?? bookingId;
    final response = await _client.get(
      ApiEndpoints.parcelBookingWorkflow(parsedId),
    );
    return _parseParcelWorkflowResponse(response.data, parsedId);
  }

  Future<ParcelWorkflowResponse> _postParcelWorkflow(
    dynamic bookingId,
    String Function(dynamic id) endpointBuilder, {
    Map<String, dynamic>? data,
  }) async {
    final parsedId = int.tryParse(bookingId.toString()) ?? bookingId;
    final response = await _client.post(
      endpointBuilder(parsedId),
      data: data,
    );
    return _parseParcelWorkflowResponse(response.data, parsedId);
  }

  @override
  Future<ParcelWorkflowResponse> updateParcelBookingStatus(
    dynamic bookingId,
    String status,
  ) =>
      _postParcelWorkflow(
        bookingId,
        ApiEndpoints.updateParcelBookingStatus,
        data: {'status': status},
      );

  @override
  Future<ParcelWorkflowResponse> markParcelGoodsLoaded(dynamic bookingId) =>
      _postParcelWorkflow(bookingId, ApiEndpoints.parcelGoodsLoaded);

  @override
  Future<ParcelWorkflowResponse> markParcelInTransit(dynamic bookingId) =>
      _postParcelWorkflow(bookingId, ApiEndpoints.parcelInTransit);

  @override
  Future<ParcelWorkflowResponse> verifyParcelReceiverPin(
    dynamic bookingId,
    String pin,
  ) =>
      _postParcelWorkflow(
        bookingId,
        ApiEndpoints.verifyParcelReceiverPin,
        data: {'pin': pin.trim()},
      );

  @override
  Future<bool> acceptBooking(dynamic id) async {
    final res = await acceptDriverRequest(id);
    return res.isAccepted || res.bookingId != null;
  }

  @override
  Future<bool> rejectBooking(dynamic id) async {
    final response = await _client.post(ApiEndpoints.rejectBooking(id));
    return response.statusCode == 200 || response.statusCode == 201;
  }

  @override
  Future<BookingApiModel> updateBookingStatus(
    dynamic id,
    String status, {
    bool forceConsoleLog = false,
  }) async {
    final response = await _client.post(
      ApiEndpoints.updateBookingStatus(id),
      data: {'status': status},
      options: forceConsoleLog
          ? Options(extra: const {'forceConsoleLog': true})
          : null,
    );
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return BookingApiModel.fromJson(data);
    }
    if (data is Map) {
      return BookingApiModel.fromJson(Map<String, dynamic>.from(data));
    }
    return BookingApiModel.fromJson(<String, dynamic>{});
  }

  @override
  Future<BookingApiModel?> getBookingById(dynamic id) async {
    try {
      final response = await _client.get(ApiEndpoints.bookingById(id));
      final data = response.data;
      if (data is Map<String, dynamic>) {
        return BookingApiModel.fromJson(data);
      }
      if (data is Map) {
        return BookingApiModel.fromJson(Map<String, dynamic>.from(data));
      }
    } catch (_) {}
    return null;
  }

  @override
  Future<VerifyBookingOtpResponse> verifyBookingOtp(
      dynamic bookingId, String otp) async {
    final trimmed = otp.trim();
    final response = await _client.post(
      ApiEndpoints.verifyBookingOtp(bookingId),
      data: {'otp': trimmed},
    );
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return VerifyBookingOtpResponse.fromJson(data);
    }
    if (data is Map) {
      return VerifyBookingOtpResponse.fromJson(Map<String, dynamic>.from(data));
    }
    return const VerifyBookingOtpResponse(
      message: 'OTP verified successfully. Ride started.',
      status: 'started',
    );
  }

  @override
  Future<CompleteBookingResponse> completeBooking(
    dynamic bookingId, {
    String upiId = '',
  }) async {
    final response = await _client.post(
      ApiEndpoints.completeBooking(bookingId),
      data: {'upi_id': upiId},
    );
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return CompleteBookingResponse.fromJson(data);
    }
    if (data is Map) {
      return CompleteBookingResponse.fromJson(Map<String, dynamic>.from(data));
    }
    return const CompleteBookingResponse();
  }

  @override
  Future<PaymentQrModel> getBookingPaymentQr(
    dynamic bookingId, {
    String upiId = '',
  }) async {
    final response = await _client.get(
      ApiEndpoints.bookingPaymentQr(bookingId, upiId: upiId),
    );
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return PaymentQrModel.fromJson(data);
    }
    if (data is Map) {
      return PaymentQrModel.fromJson(Map<String, dynamic>.from(data));
    }
    return const PaymentQrModel();
  }

  @override
  Future<CancelBookingResponse> cancelDriverRide(
    dynamic bookingId, {
    required String reason,
  }) async {
    final parsedId = int.tryParse(bookingId.toString()) ?? bookingId;
    final response = await _client.post(
      ApiEndpoints.driverRideCancel,
      data: {
        'booking_id': parsedId,
        'reason': reason,
      },
      options: Options(extra: const {'forceConsoleLog': true}),
    );
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return CancelBookingResponse.fromJson(data);
    }
    if (data is Map) {
      return CancelBookingResponse.fromJson(Map<String, dynamic>.from(data));
    }
    return CancelBookingResponse(reason: reason);
  }

  @override
  Future<CancelBookingResponse> cancelBooking(
    dynamic bookingId, {
    required int userId,
    required String reason,
  }) async {
    final response = await _client.post(
      ApiEndpoints.cancelBooking(bookingId),
      data: {
        'user_id': userId,
        'reason': reason,
      },
    );
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return CancelBookingResponse.fromJson(data);
    }
    if (data is Map) {
      return CancelBookingResponse.fromJson(Map<String, dynamic>.from(data));
    }
    return CancelBookingResponse(reason: reason);
  }

  @override
  Future<dynamic> cancelGoodsBooking(
    dynamic bookingId, {
    dynamic driverId,
    String reason = 'Cancelled by driver',
  }) async {
    final cleanId = bookingId.toString().replaceAll(RegExp(r'^[^\d]+'), '');
    final targetId = cleanId.isNotEmpty ? cleanId : bookingId.toString().trim();
    final parsedBookingId = int.tryParse(targetId) ?? targetId;

    dynamic resolvedDriverId = driverId;
    if (resolvedDriverId == null ||
        resolvedDriverId.toString().trim().isEmpty) {
      try {
        final savedAuth = await UserPreferencesService.getSavedAuthDetails();
        final rawDriverId =
            (savedAuth['driver_id'] ?? savedAuth['partner_id'])
                ?.toString()
                .trim();
        if (rawDriverId != null && rawDriverId.isNotEmpty) {
          resolvedDriverId = int.tryParse(rawDriverId) ?? rawDriverId;
        }
      } catch (_) {}
    } else {
      resolvedDriverId =
          int.tryParse(resolvedDriverId.toString()) ?? resolvedDriverId;
    }

    final response = await _client.post(
      ApiEndpoints.driverGoodsCancel,
      data: {
        'booking_id': parsedBookingId,
        if (resolvedDriverId != null) 'driver_id': resolvedDriverId,
        if (reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
      options: Options(extra: const {'forceConsoleLog': true}),
    );
    return response.data;
  }

  @override
  Future<List<BookingApiModel>> getBookings() async {
    final response = await _client.get(ApiEndpoints.bookings);
    final data = response.data;
    if (data is List) {
      return data
          .map((e) => BookingApiModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    return [];
  }

  @override
  Future<List<BookingApiModel>> getRiderBookings() async {
    try {
      final response = await _client.get(ApiEndpoints.riderBookings);
      final data = response.data;
      if (data is List) {
        return data
            .map((e) => BookingApiModel.fromJson(e as Map<String, dynamic>))
            .toList();
      } else if (data is Map<String, dynamic> && data['data'] is List) {
        return (data['data'] as List)
            .map((e) => BookingApiModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  @override
  Future<List<BookingApiModel>> getParcelBookings() async {
    try {
      final response = await _client.get(ApiEndpoints.parcelBookings);
      final data = response.data;
      if (data is List) {
        return data
            .map((e) => BookingApiModel.fromJson(e as Map<String, dynamic>))
            .toList();
      } else if (data is Map<String, dynamic> && data['data'] is List) {
        return (data['data'] as List)
            .map((e) => BookingApiModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  @override
  Future<List<BookingApiModel>> getTruckBookings() async {
    try {
      final response = await _client.get(ApiEndpoints.truckBookings);
      final data = response.data;
      if (data is List) {
        return data
            .map((e) => BookingApiModel.fromJson(e as Map<String, dynamic>))
            .toList();
      } else if (data is Map<String, dynamic> && data['data'] is List) {
        return (data['data'] as List)
            .map((e) => BookingApiModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  // ──────────────────────────── Trips ────────────────────────────────────
  @override
  Future<List<TripApiModel>> getTrips() async {
    final response = await _client.get(ApiEndpoints.trips);
    final data = response.data;
    if (data is List) {
      return data
          .map((e) => TripApiModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    return [];
  }

  @override
  Future<TripApiModel> updateTripStatus(
    dynamic id,
    Map<String, dynamic> data, {
    bool forceConsoleLog = false,
  }) async {
    final response = await _client.post(
      ApiEndpoints.updateTripStatus(id),
      data: data,
      options: forceConsoleLog
          ? Options(extra: const {'forceConsoleLog': true})
          : null,
    );
    return TripApiModel.fromJson(response.data);
  }

  @override
  Future<TripApiModel> uploadPod(
    dynamic id,
    Map<String, dynamic> podData, {
    bool forceConsoleLog = false,
  }) async {
    final response = await _client.post(
      ApiEndpoints.uploadPod(id),
      data: podData,
      options: forceConsoleLog
          ? Options(extra: const {'forceConsoleLog': true})
          : null,
    );
    return TripApiModel.fromJson(response.data);
  }

  // ──────────────────────── Wallet & Earnings ────────────────────────────
  @override
  Future<WalletApiModel> getWallet() async {
    final response = await _client.get(ApiEndpoints.myWallet);
    return WalletApiModel.fromJson(
      response.data is Map<String, dynamic>
          ? response.data
          : <String, dynamic>{},
    );
  }

  @override
  Future<bool> withdrawEarnings(double amount) async {
    final response = await _client.post(
      ApiEndpoints.withdrawWallet,
      data: {'amount': amount.toStringAsFixed(2)},
    );
    return response.statusCode == 200 || response.statusCode == 201;
  }

  @override
  Future<EarningsSummaryModel> getEarningsSummary({
    int? month,
    int? year,
    String? date,
  }) async {
    final query = <String, dynamic>{
      if (month != null) 'month': month,
      if (year != null) 'year': year,
      if (date != null && date.isNotEmpty) 'date': date,
    };
    final response = await _client.get(
      ApiEndpoints.earningsSummary,
      queryParameters: query.isEmpty ? null : query,
    );
    return EarningsSummaryModel.fromJson(
      response.data is Map<String, dynamic>
          ? response.data
          : <String, dynamic>{},
    );
  }

  @override
  Future<List<Map<String, dynamic>>> getEarnings({
    int? month,
    int? year,
    String? date,
  }) async {
    final query = <String, dynamic>{
      if (month != null) 'month': month,
      if (year != null) 'year': year,
      if (date != null && date.isNotEmpty) 'date': date,
    };
    final response = await _client.get(
      ApiEndpoints.earnings,
      queryParameters: query.isEmpty ? null : query,
    );
    final data = response.data;
    if (data is List) {
      return data
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } else if (data is Map<String, dynamic>) {
      final listData = data['results'] ?? data['data'] ?? data['earnings'];
      if (listData is List) {
        return listData
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    }
    return [];
  }

  @override
  Future<PorterEarningsResponse> getRiderEarnings({
    dynamic driverId,
  }) async {
    final map = await _resolveAndFetchDriverMap(
      ApiEndpoints.riderEarnings,
      driverId: driverId,
      errorMessage: 'Empty rider earnings response',
    );
    return PorterEarningsResponse.fromJson(map);
  }

  @override
  Future<PorterEarningsResponse> getPorterEarnings({
    dynamic driverId,
    required int month,
    required int year,
    bool showAllMonth = true,
  }) async {
    dynamic resolvedDriverId = driverId;
    if (resolvedDriverId == null ||
        resolvedDriverId.toString().trim().isEmpty) {
      try {
        final fallback = await getDriverProfile();
        resolvedDriverId = fallback.id;
      } catch (_) {}
    }
    final parsedDriverId =
        int.tryParse(resolvedDriverId?.toString() ?? '') ?? resolvedDriverId;
    final query = <String, dynamic>{
      if (parsedDriverId != null && parsedDriverId.toString().trim().isNotEmpty)
        'driver_id': parsedDriverId,
      'month': month,
      'year': year,
      'show_all_month': showAllMonth ? 1 : 0,
    };
    final response = await _client.get(
      ApiEndpoints.porterEarnings,
      queryParameters: query,
    );
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return PorterEarningsResponse.fromJson(data);
    }
    if (data is Map) {
      return PorterEarningsResponse.fromJson(Map<String, dynamic>.from(data));
    }
    return const PorterEarningsResponse();
  }

  PorterEarningsResponse _parsePorterEarningsResponse(
    dynamic data,
    String emptyMessage,
  ) {
    if (data is Map<String, dynamic>) {
      return PorterEarningsResponse.fromJson(data);
    }
    if (data is Map) {
      return PorterEarningsResponse.fromJson(Map<String, dynamic>.from(data));
    }
    throw Exception(emptyMessage);
  }

  @override
  Future<PorterEarningsResponse> getBlackbuckEarnings({
    required int userId,
    required int month,
    required int year,
    required String date,
  }) async {
    final response = await _client.get(
      ApiEndpoints.blackbuckEarnings,
      queryParameters: {
        'user_id': userId,
        'month': month,
        'year': year,
        'date': date,
      },
    );
    return _parsePorterEarningsResponse(
      response.data,
      'Empty BlackBuck earnings response',
    );
  }

  @override
  Future<PorterEarningsResponse> getFleetEarnings({
    dynamic fleetOwnerId,
    required int month,
    required int year,
    required String date,
  }) async {
    dynamic resolvedFleetOwnerId = fleetOwnerId;
    if (resolvedFleetOwnerId == null ||
        resolvedFleetOwnerId.toString().trim().isEmpty) {
      try {
        final fallback = await getFleetProfileDetails();
        resolvedFleetOwnerId = fallback.id;
      } catch (_) {
        try {
          final fallback = await getDriverProfile();
          resolvedFleetOwnerId = fallback.id;
        } catch (_) {}
      }
    }
    final parsedId = int.tryParse(resolvedFleetOwnerId?.toString() ?? '') ??
        resolvedFleetOwnerId;
    final query = <String, dynamic>{
      if (parsedId != null && parsedId.toString().trim().isNotEmpty)
        'fleet_owner_id': parsedId,
      'month': month,
      'year': year,
      'date': date,
    };
    final response = await _client.get(
      ApiEndpoints.fleetEarnings,
      queryParameters: query,
    );
    return _parsePorterEarningsResponse(
      response.data,
      'Empty Fleet earnings response',
    );
  }

  @override
  Future<List<WalletTransactionModel>> getWalletTransactions() async {
    final response = await _client.get(ApiEndpoints.walletTransactions);
    final data = response.data;
    if (data is List) {
      return data
          .map(
              (e) => WalletTransactionModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    return [];
  }

  // ──────────────────────── Loads & Quotations ───────────────────────────
  List<LoadApiModel> _parseLoadsResponse(dynamic data) {
    dynamic payload = data;
    if (payload is String && payload.trim().isNotEmpty) {
      try {
        payload = jsonDecode(payload);
      } catch (_) {}
    }

    List<LoadApiModel> parseList(List rawList) {
      final results = <LoadApiModel>[];
      for (final item in rawList) {
        if (item is Map) {
          try {
            results.add(
              LoadApiModel.fromJson(Map<String, dynamic>.from(item)),
            );
          } catch (_) {
            // Skip malformed load item without interrupting list parsing.
          }
        }
      }
      return results;
    }

    List<LoadApiModel> extractFromMap(Map rawMap, {int depth = 0}) {
      if (depth > 3) return [];
      final map = Map<String, dynamic>.from(rawMap);
      for (final key in const [
        'results',
        'data',
        'loads',
        'available_loads',
        'available_bookings',
        'bookings',
        'available',
        'items',
        'records',
      ]) {
        final candidate = map[key];
        if (candidate is List) {
          return parseList(candidate);
        }
        if (candidate is Map) {
          final nested = extractFromMap(candidate, depth: depth + 1);
          if (nested.isNotEmpty) return nested;
        }
      }
      for (final val in map.values) {
        if (val is List) {
          final parsed = parseList(val);
          if (parsed.isNotEmpty) return parsed;
        } else if (val is Map) {
          final nested = extractFromMap(val, depth: depth + 1);
          if (nested.isNotEmpty) return nested;
        }
      }
      if (map.containsKey('load_id') ||
          map.containsKey('pickup_location') ||
          map.containsKey('expected_fare_min')) {
        return parseList([map]);
      }
      return [];
    }

    if (payload is List) {
      return parseList(payload);
    } else if (payload is Map) {
      return extractFromMap(payload);
    }
    return [];
  }

  @override
  Future<List<LoadApiModel>> getLoads() async {
    final response = await _client.get(ApiEndpoints.loads);
    return _parseLoadsResponse(response.data);
  }

  @override
  Future<FleetBidDetailsResponse?> getFleetBidDetails(dynamic bidId) async {
    final idStr = bidId?.toString().trim() ?? '';
    if (idStr.isEmpty) return null;
    final response = await _client.get(ApiEndpoints.fleetBidDetails(idStr));
    dynamic payload = response.data;
    if (payload is String && payload.trim().isNotEmpty) {
      try {
        payload = jsonDecode(payload);
      } catch (_) {}
    }
    if (payload is Map) {
      final map = Map<String, dynamic>.from(payload);
      final inner = map['data'] is Map
          ? Map<String, dynamic>.from(map['data'] as Map)
          : (map['bid'] is Map
              ? Map<String, dynamic>.from(map['bid'] as Map)
              : map);
      return FleetBidDetailsResponse.fromJson(inner);
    }
    return null;
  }

  @override
  Future<LoadApiModel?> getLoadById(dynamic loadId) async {
    final idStr = loadId?.toString().trim() ?? '';
    if (idStr.isEmpty) return null;
    try {
      final response = await _client.get('${ApiEndpoints.loads}$idStr/');
      final parsed = _parseLoadsResponse(response.data);
      if (parsed.isNotEmpty) return parsed.first;
    } catch (_) {}
    try {
      final allLoads = await getLoads();
      for (final item in allLoads) {
        if ('${item.id ?? ''}' == idStr ||
            (item.loadId != null && item.loadId == idStr)) {
          return item;
        }
      }
    } catch (_) {}
    return null;
  }

  @override
  Future<List<LoadApiModel>> getAvailableLoads() async {
    final response = await _client.get(ApiEndpoints.availableLoads);
    return _parseLoadsResponse(response.data);
  }

  @override
  Future<List<LoadApiModel>> searchLoads({
    required String pickup,
    required String delivery,
    required String vehicleType,
  }) async {
    final response = await _client.get(
      ApiEndpoints.searchLoads(
        pickup: pickup,
        delivery: delivery,
        vehicleType: vehicleType,
      ),
    );
    final data = response.data;
    if (data is List) {
      return data
          .map((e) => LoadApiModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    return [];
  }

  @override
  Future<QuotationApiModel> submitQuotation({
    required dynamic loadId,
    required double quotedPrice,
  }) async {
    final response = await _client.post(
      ApiEndpoints.quotations,
      data: {'load': loadId, 'quoted_price': quotedPrice.toStringAsFixed(2)},
    );
    return QuotationApiModel.fromJson(response.data);
  }

  LoadBidResponse _parseLoadBidResponse(dynamic data) {
    if (data is Map<String, dynamic>) {
      return LoadBidResponse.fromJson(data);
    }
    if (data is Map) {
      return LoadBidResponse.fromJson(Map<String, dynamic>.from(data));
    }
    return LoadBidResponse(message: 'Bid submitted successfully');
  }

  @override
  Future<LoadBidResponse> submitLoadBid({
    required dynamic loadId,
    required String driverMobileNumber,
    required String driverName,
    required String truckNumber,
    required String truckType,
    required num bidAmount,
    required int etaHours,
  }) async {
    final parsedLoadId = int.tryParse(loadId.toString()) ?? loadId;
    final response = await _client.post(
      ApiEndpoints.submitLoadBid(parsedLoadId),
      data: {
        'load': parsedLoadId,
        'driver_mobile_number': driverMobileNumber,
        'driver_name': driverName,
        'truck_number': truckNumber,
        'truck_type': truckType,
        'bid_amount': bidAmount,
        'eta_hours': etaHours,
      },
    );
    return _parseLoadBidResponse(response.data);
  }

  @override
  Future<LoadBidResponse> submitFleetLoadBid({
    required dynamic loadId,
    required String bidAmount,
    required int etaHours,
    dynamic vehicleId,
    required String transporterName,
  }) async {
    final parsedLoadId = int.tryParse(loadId.toString()) ?? loadId;
    final parsedVehicleId = vehicleId == null
        ? null
        : (int.tryParse(vehicleId.toString()) ?? vehicleId);
    final response = await _client.post(
      ApiEndpoints.submitLoadBid(parsedLoadId),
      data: {
        'bid_amount': bidAmount,
        'eta_hours': etaHours,
        if (parsedVehicleId != null &&
            parsedVehicleId.toString().trim().isNotEmpty)
          'vehicle_id': parsedVehicleId,
        'transporter_name': transporterName,
      },
    );
    return _parseLoadBidResponse(response.data);
  }

  Future<Map<String, dynamic>> _postFleetAccept(
    String path, {
    dynamic vehicleId,
    required num finalFare,
    required String truckNumber,
    required String truckType,
  }) async {
    final parsedVehicleId = vehicleId == null
        ? null
        : (int.tryParse(vehicleId.toString()) ?? vehicleId);
    final response = await _client.post(
      path,
      data: {
        if (parsedVehicleId != null &&
            parsedVehicleId.toString().trim().isNotEmpty)
          'vehicle_id': parsedVehicleId,
        'final_fare': finalFare,
        'truck_number': truckNumber,
        'truck_type': truckType,
      },
    );
    final data = response.data;
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return {'message': 'Load accepted successfully'};
  }

  @override
  Future<Map<String, dynamic>> acceptFleetLoad({
    required dynamic loadId,
    dynamic vehicleId,
    required num finalFare,
    required String truckNumber,
    required String truckType,
  }) {
    final parsedLoadId = int.tryParse(loadId.toString()) ?? loadId;
    return _postFleetAccept(
      ApiEndpoints.acceptFleetLoad(parsedLoadId),
      vehicleId: vehicleId,
      finalFare: finalFare,
      truckNumber: truckNumber,
      truckType: truckType,
    );
  }

  @override
  Future<Map<String, dynamic>> acceptFleetBid({
    required dynamic bidId,
    dynamic vehicleId,
    required num finalFare,
    required String truckNumber,
    required String truckType,
  }) {
    final parsedBidId = int.tryParse(bidId.toString()) ?? bidId;
    return _postFleetAccept(
      ApiEndpoints.acceptFleetBid(parsedBidId),
      vehicleId: vehicleId,
      finalFare: finalFare,
      truckNumber: truckNumber,
      truckType: truckType,
    );
  }

  @override
  Future<ParcelWorkflowResponse> getFleetCargoWorkflow(
      dynamic bookingOrLoadId) async {
    final rawId = bookingOrLoadId.toString().trim();
    final resolvedId = int.tryParse(rawId) ?? rawId;
    final response = await _client.get(
      ApiEndpoints.fleetCargoWorkflow(resolvedId),
    );
    return _parseParcelWorkflowResponse(response.data, resolvedId);
  }

  Future<ParcelWorkflowResponse> _postFleetCargoAction(
    dynamic bookingOrLoadId,
    String Function(dynamic id) endpointBuilder,
  ) async {
    final rawId = bookingOrLoadId.toString().trim();
    final resolvedId = int.tryParse(rawId) ?? rawId;
    final response = await _client.post(endpointBuilder(resolvedId));
    return _parseParcelWorkflowResponse(response.data, resolvedId);
  }

  @override
  Future<ParcelWorkflowResponse> markFleetCargoGoingToPickup(
          dynamic bookingOrLoadId) =>
      _postFleetCargoAction(
        bookingOrLoadId,
        ApiEndpoints.fleetCargoGoingToPickup,
      );

  @override
  Future<ParcelWorkflowResponse> markFleetCargoArrivedAtPickup(
          dynamic bookingOrLoadId) =>
      _postFleetCargoAction(
        bookingOrLoadId,
        ApiEndpoints.fleetCargoArrivedAtPickup,
      );

  @override
  Future<ParcelWorkflowResponse> markFleetCargoGoodsLoaded(
          dynamic bookingOrLoadId) =>
      _postFleetCargoAction(
        bookingOrLoadId,
        ApiEndpoints.fleetCargoGoodsLoaded,
      );

  @override
  Future<ParcelWorkflowResponse> markFleetCargoInTransit(
          dynamic bookingOrLoadId) =>
      _postFleetCargoAction(
        bookingOrLoadId,
        ApiEndpoints.fleetCargoInTransit,
      );

  @override
  Future<ParcelWorkflowResponse> verifyFleetCargoReceiverPin(
          dynamic bookingOrLoadId) =>
      _postFleetCargoAction(
        bookingOrLoadId,
        ApiEndpoints.fleetCargoVerifyReceiverPin,
      );

  @override
  Future<ParcelWorkflowResponse> completeFleetCargoDelivery(
          dynamic bookingOrLoadId) =>
      _postFleetCargoAction(
        bookingOrLoadId,
        ApiEndpoints.fleetCargoCompleteDelivery,
      );

  @override
  Future<FleetCargoLocationResponse> getFleetCargoCustomerLocation(
      dynamic bookingOrLoadId) async {
    final rawId = bookingOrLoadId.toString().trim();
    final resolvedId = int.tryParse(rawId) ?? rawId;
    final response = await _client.get(
      ApiEndpoints.fleetCargoCustomerLocation(resolvedId),
    );
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return FleetCargoLocationResponse.fromJson(data);
    }
    if (data is Map) {
      return FleetCargoLocationResponse.fromJson(
          Map<String, dynamic>.from(data));
    }
    return FleetCargoLocationResponse(bookingId: resolvedId);
  }

  @override
  Future<List<BookingApiModel>> getFleetAssignedLoads() async {
    try {
      final response = await _client.get(ApiEndpoints.fleetAssignedLoads);
      final data = response.data;
      if (data is List) {
        return data
            .whereType<Map>()
            .map((e) => BookingApiModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      } else if (data is Map) {
        final map = Map<String, dynamic>.from(data);
        final listData = map['results'] ??
            map['data'] ??
            map['loads'] ??
            map['bookings'] ??
            map['assigned_loads'];
        if (listData is List) {
          return listData
              .whereType<Map>()
              .map(
                  (e) => BookingApiModel.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        }
      }
    } catch (_) {}
    return [];
  }

  @override
  Future<List<LoadBidModel>> getMyLoadBids() async {
    final response = await _client.get(ApiEndpoints.myLoadBids);
    dynamic payload = response.data;
    if (payload is String && payload.trim().isNotEmpty) {
      try {
        payload = jsonDecode(payload);
      } catch (_) {}
    }

    List rawList = const [];
    if (payload is List) {
      rawList = payload;
    } else if (payload is Map) {
      final map = Map<String, dynamic>.from(payload);
      final candidate = map['results'] ??
          map['data'] ??
          map['bids'] ??
          map['my_bids'] ??
          map['items'];
      if (candidate is List) {
        rawList = candidate;
      }
    }

    final bids = <LoadBidModel>[];
    for (final item in rawList) {
      if (item is Map) {
        try {
          bids.add(LoadBidModel.fromJson(Map<String, dynamic>.from(item)));
        } catch (_) {
          // Skip malformed bid item without failing the entire list.
        }
      }
    }
    return bids;
  }

  @override
  Future<List<QuotationApiModel>> getQuotations() async {
    final response = await _client.get(ApiEndpoints.quotations);
    final data = response.data;
    if (data is List) {
      return data
          .map((e) => QuotationApiModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    return [];
  }

  @override
  Future<bool> acceptQuotation(dynamic id) async {
    final response = await _client.post(ApiEndpoints.acceptQuotation(id));
    return response.statusCode == 200 || response.statusCode == 201;
  }

  // ───────────────────────── Notifications ───────────────────────────────
  @override
  Future<List<NotificationApiModel>> getNotifications() async {
    final response = await _client.get(ApiEndpoints.notifications);
    final data = response.data;
    if (data is List) {
      return data
          .map((e) => NotificationApiModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    return [];
  }

  @override
  Future<bool> markNotificationRead(dynamic id) async {
    final response = await _client.post(ApiEndpoints.markNotificationRead(id));
    return response.statusCode == 200;
  }

  @override
  Future<bool> markAllNotificationsRead() async {
    final response = await _client.post(ApiEndpoints.markAllNotificationsRead);
    return response.statusCode == 200;
  }

  // ───────────────────────── Ratings & Support ───────────────────────────
  @override
  Future<List<Map<String, dynamic>>> getRatings() async {
    final response = await _client.get(ApiEndpoints.ratings);
    final data = response.data;
    if (data is List) {
      return data
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } else if (data is Map<String, dynamic> && data['data'] is List) {
      return (data['data'] as List)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return [];
  }

  @override
  Future<bool> submitRating(Map<String, dynamic> data) async {
    final response = await _client.post(ApiEndpoints.ratings, data: data);
    return response.statusCode == 200 || response.statusCode == 201;
  }

  @override
  Future<List<Map<String, dynamic>>> getSupportTickets() async {
    final response = await _client.get(ApiEndpoints.supportTickets);
    final data = response.data;
    if (data is List) {
      return data
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } else if (data is Map<String, dynamic> && data['data'] is List) {
      return (data['data'] as List)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return [];
  }

  @override
  Future<Map<String, dynamic>> createSupportTicket(
      Map<String, dynamic> data) async {
    final response =
        await _client.post(ApiEndpoints.supportTickets, data: data);
    return response.data is Map
        ? Map<String, dynamic>.from(response.data as Map)
        : <String, dynamic>{};
  }

  @override
  Future<Map<String, dynamic>> replySupportTicket(
      dynamic id, Map<String, dynamic> data) async {
    final response =
        await _client.patch(ApiEndpoints.supportTicketById(id), data: data);
    return response.data is Map
        ? Map<String, dynamic>.from(response.data as Map)
        : <String, dynamic>{};
  }
}
