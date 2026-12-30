import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';
import 'package:cooli_partner/core/network/api_exceptions.dart';
import 'package:cooli_partner/core/network/api_logger.dart';
import 'package:cooli_partner/core/network/api_endpoints.dart';
import 'package:cooli_partner/core/network/connectivity_provider.dart';
import 'package:cooli_partner/core/network/dio_client.dart';
import 'package:cooli_partner/models/api/api_models.dart';
import 'package:cooli_partner/models/job.dart';
import 'package:cooli_partner/models/location_point.dart';
import 'package:cooli_partner/models/partner.dart';
import 'package:cooli_partner/models/vehicle.dart';
import 'package:cooli_partner/repositories/api/driver_api_repository.dart';
import 'package:cooli_partner/repositories/auth_repository.dart';
import 'package:cooli_partner/services/fcm_service.dart';

void main() {
  test('ApiConsoleLogger logs request, response, and error properly', () {
    final dio = Dio(
      BaseOptions(
        baseUrl: ApiEndpoints.baseUrl,
        connectTimeout: const Duration(seconds: 5),
      ),
    );
    dio.interceptors.add(ApiConsoleLogger(enableConsoleLog: true));

    // Verify ApiLogBuffer starts clean or registers entries
    ApiLogBuffer.clear();
    expect(ApiLogBuffer.logs.isEmpty, true);

    ApiLogBuffer.addLog(
      ApiLogEntry(
        id: 'test_1',
        timestamp: DateTime.now(),
        type: 'REQUEST',
        method: 'POST',
        url: '${ApiEndpoints.baseUrl}${ApiEndpoints.sendOtp}',
        body: {'mobile': '9876543210', 'otp_type': 'login'},
      ),
    );

    expect(ApiLogBuffer.logs.length, 1);
    expect(ApiLogBuffer.logs.first.method, 'POST');
    expect(ApiLogBuffer.logs.first.body['mobile'], '9876543210');
  });

  test('SendOtpRequest and AuthTokenResponse serialize correctly', () {
    final req = SendOtpRequest(mobile: '9876543210', otpType: 'login');
    final json = req.toJson();
    expect(json['mobile'], '9876543210');
    expect(json['otp_type'], 'login');

    final res = AuthTokenResponse.fromJson({
      'access': 'sample_access_token',
      'refresh': 'sample_refresh_token',
      'user_id': 101,
      'message': 'Login successful',
    });
    expect(res.access, 'sample_access_token');
    expect(res.validToken, 'sample_access_token');
    expect(res.userId, 101);
  });

  test('Login and registration requests include the FCM token when available',
      () {
    final loginRequest = VerifyOtpRequest(
      mobile: '9876543210',
      otp: '123456',
      fcmToken: 'fcm-token',
    );
    final registrationRequest = DriverRegisterRequest(
      username: 'driver',
      email: 'driver@example.com',
      mobile: '9876543210',
    );

    expect(loginRequest.toJson()['fcm_token'], 'fcm-token');
    expect(
      registrationRequest.toJson(fcmToken: 'fcm-token')['fcm_token'],
      'fcm-token',
    );
    expect(loginRequest.toJson()['mobile'], '9876543210');
    expect(registrationRequest.toJson().containsKey('fcm_token'), isFalse);
  });

  test('Driver registration serializes uploaded images and parses API response',
      () {
    const imageData = 'data:image/png;base64,c2FtcGxl';
    final request = DriverRegisterRequest(
      username: 'driver',
      email: 'driver@example.com',
      mobile: '9876543210',
      profilePhoto: imageData,
      drivingLicence: imageData,
      bankAccountNumber: '12345678',
      bankName: 'HDFC',
      ifscCode: 'HDFC0001234',
      vehicleType: 'large_truck',
      vehicleNumber: 'KL90FLL3405',
      makeModel: 'Honda, Activa',
      capacity: '120',
      fuelType: 'petrol',
      rcBookNumber: 'RC123456',
      rcDocument: imageData,
    );
    final requestJson = request.toJson();

    expect(requestJson['profile_photo'], imageData);
    expect(requestJson['driving_licence'], imageData);
    expect(requestJson['rc_document'], imageData);
    expect(requestJson['vehicle_type'], 'large_truck');
    expect(requestJson.containsKey('id_proof'), isFalse);
    expect(requestJson.containsKey('insurance_document'), isFalse);

    final profile = DriverProfileModel.fromJson({
      'id': 196,
      'user': {
        'id': 221,
        'username': 'driver',
        'email': 'driver@example.com',
        'mobile': '9876543210',
        'user_type': 'driver',
        'profile_photo': 'https://example.com/profile.png',
      },
      'partner_type': 'rider',
      'verification_status': 'approved',
      'profile_photo': 'https://example.com/profile.png',
      'vehicle_type': 'large_truck',
      'vehicles': [
        {'id': 53, 'vehicle_type': 'large_truck'}
      ],
      'access': 'access-token',
      'refresh': 'refresh-token',
      'approval_status': 'approved',
      'redirect_to': 'home',
    });

    expect(profile.id, 196);
    expect(profile.userId, 221);
    expect(profile.accessToken, 'access-token');
    expect(profile.refreshToken, 'refresh-token');
    expect(profile.verificationStatus, 'approved');
    expect(profile.primaryVehicleId, '53');

    final fullRequest = DriverRegisterRequest(
      username: 'ahi',
      email: 'adhi@gmail.com',
      mobile: '69384632223',
      profilePhoto: imageData,
      drivingLicence: imageData,
      idProof: imageData,
      bankAccountNumber: '1388888',
      bankName: 'hdfc',
      ifscCode: 'ui35767877',
      vehicleType: 'large_truck',
      vehicleNumber: 'KL90FLL3405',
      makeModel: 'Honda, Activa',
      capacity: '120',
      fuelType: 'petrol',
      rcBookNumber: 'RC123456',
      rcDocument: imageData,
      insuranceDocument: imageData,
    ).toJson();
    expect(fullRequest['id_proof'], imageData);
    expect(fullRequest['insurance_document'], imageData);

    final carVehicle = VehicleApiModel(
      vehicleNumber: 'KL00YB1234',
      vehicleType: 'car_sedan',
      brand: 'Honda',
      model: 'City',
      capacity: '4',
      fuelType: 'petrol',
    ).toVehicle();
    expect(carVehicle.type, VehicleType.car);
    expect(carVehicle.typeDisplayName, 'Car');
    expect(VehicleApiModel.fromVehicle(carVehicle).vehicleType, 'car');

    final premiumCarVehicle = VehicleApiModel(
      vehicleNumber: 'KL00YB9999',
      vehicleType: 'premium_car',
      brand: 'Toyota',
      model: 'Camry',
      capacity: '4',
      fuelType: 'petrol',
    ).toVehicle();
    expect(premiumCarVehicle.type, VehicleType.premiumCar);
    expect(premiumCarVehicle.typeDisplayName, 'Premium Car');
    expect(
      VehicleApiModel.fromVehicle(premiumCarVehicle).vehicleType,
      'premium_car',
    );

    final tataAceVehicle = VehicleApiModel(
      vehicleNumber: 'KL07CD5678',
      vehicleType: 'tata_ace',
      brand: 'Tata',
      model: 'Ace Gold',
      capacity: '750 kg',
      fuelType: 'diesel',
    ).toVehicle();
    expect(tataAceVehicle.type, VehicleType.tataAce);
    expect(tataAceVehicle.typeDisplayName, 'Tata Ace');
    expect(
      VehicleApiModel.fromVehicle(tataAceVehicle).vehicleType,
      'tata_ace',
    );

    expect(
      ApiAuthRepository.mapPartnerStatus(
        DriverProfileModel.fromJson({
          'id': 1,
          'username': 'driver',
          'verification_status': 'pending',
          'approval_status': 'pending',
          'is_approved': false,
        }),
      ),
      PartnerStatus.pendingVerification,
    );
    expect(
      ApiAuthRepository.mapPartnerStatus(
        DriverProfileModel.fromJson({
          'id': 1,
          'username': 'driver',
          'verification_status': 'pending',
          'approval_status': 'approved',
          'is_approved': true,
        }),
      ),
      PartnerStatus.active,
    );
    expect(
      ApiAuthRepository.mapPartnerStatus(
        DriverProfileModel.fromJson({
          'id': 1,
          'username': 'driver',
          'verification_status': 'approved',
        }),
      ),
      PartnerStatus.active,
    );
    expect(
      ApiAuthRepository.mapPartnerStatus(
        DriverProfileModel.fromJson({
          'id': 1,
          'username': 'driver',
          'verification_status': 'rejected',
        }),
      ),
      PartnerStatus.suspended,
    );

    final docsRes = DriverDocumentsResponse.fromJson({
      'driver_id': 230,
      'verification_status': 'approved',
      'driving_licence': '/media/documents/driving_licence/dl_3ee107f1ab.png',
      'rc_document':
          'https://cooliedriver.pythonanywhere.com/media/documents/vehicle_rc/rc_635b11efe5.png',
      'rc_book_number': 'RC9876543210',
    });
    expect(
      ApiEndpoints.resolveMediaUrl(docsRes.drivingLicence),
      '${ApiEndpoints.baseUrl}/media/documents/driving_licence/dl_3ee107f1ab.png',
    );
    expect(
      ApiEndpoints.resolveMediaUrl(docsRes.rcDocument),
      'https://cooliedriver.pythonanywhere.com/media/documents/vehicle_rc/rc_635b11efe5.png',
    );
    expect(
      ApiEndpoints.resolveMediaUrl('data:image/png;base64,c2FtcGxl'),
      'data:image/png;base64,c2FtcGxl',
    );
  });

  test('ConnectivityInterceptor toggles reconnecting state on error/recovery',
      () {
    final monitor = ConnectivityMonitor.instance;
    monitor.reportConnected();
    expect(monitor.isReconnecting, isFalse);

    final interceptor = ConnectivityInterceptor(monitor: monitor);
    final reqOptions = RequestOptions(path: ApiEndpoints.drivers);
    final errHandler = ErrorInterceptorHandler();
    errHandler.future.ignore();
    interceptor.onError(
      DioException(
        requestOptions: reqOptions,
        type: DioExceptionType.connectionTimeout,
      ),
      errHandler,
    );
    expect(monitor.isReconnecting, isTrue);

    final resHandler = ResponseInterceptorHandler();
    interceptor.onResponse(
      Response(requestOptions: reqOptions, statusCode: 200),
      resHandler,
    );
    expect(monitor.isReconnecting, isFalse);
  });

  test('Rider booking uses backend final amount consistently across all stages',
      () {
    final bookingJson = {
      'id': 301,
      'booking_type': 'ride',
      'status': 'accepted',
      'pickup_location': 'Kakkanad, Kochi',
      'drop_location': 'Aluva, Kochi',
      'estimated_fare': '180.00',
      'actual_fare': '215.00',
      'final_fare': '215.00',
      'total_amount': 215.0,
    };
    final job = BookingApiModel.fromJson(bookingJson).toJob();
    final ride = job.toRide();
    final complete = CompleteBookingResponse.fromJson(bookingJson);

    expect(job.displayPrice, 215.0);
    expect(ride.totalFare, 215.0);
    expect(ride.netEarnings, 215.0);
    expect(complete.finalAmount, 215.0);
  });

  test('ApiConsoleLogger keeps non-Fleet registration calls silent', () {
    final printed = <String>[];
    final originalDebugPrint = debugPrint;
    final prevFleetMode = ApiConsoleLogger.isFleetMode;
    debugPrint = (String? message, {int? wrapWidth}) {
      if (message != null) printed.add(message);
    };
    try {
      ApiLogBuffer.clear();
      ApiConsoleLogger.isFleetMode = false;
      final logger = ApiConsoleLogger(enableConsoleLog: true);
      final reqOptions = RequestOptions(
        path: ApiEndpoints.registerDriver,
        baseUrl: ApiEndpoints.baseUrl,
        method: 'POST',
        data: {'username': 'ahi', 'profile_photo': 'data:image/png;base64,abc'},
      );
      logger.onRequest(reqOptions, RequestInterceptorHandler());
      logger.onResponse(
        Response(
          requestOptions: reqOptions,
          statusCode: 201,
          data: {'id': 196, 'message': 'Driver registered successfully'},
        ),
        ResponseInterceptorHandler(),
      );

      expect(printed, isEmpty);
      expect(ApiLogBuffer.logs.length, 2);
      expect(ApiLogBuffer.logs.last.body['username'], 'ahi');
      expect(ApiLogBuffer.logs.first.body['id'], 196);
    } finally {
      debugPrint = originalDebugPrint;
      ApiConsoleLogger.isFleetMode = prevFleetMode;
    }
  });

  test(
      'AuthTokenResponse accurately routes New User vs Existing Approved vs Pending',
      () {
    // 1. New user -> Must route to registration
    final newUserRes = AuthTokenResponse.fromJson({
      'message': 'New user detected',
      'is_new_user': true,
      'redirect_to': 'registration',
    });
    expect(newUserRes.isNewUser, isTrue);
    expect(newUserRes.redirectTo, 'registration');
    expect(newUserRes.isApproved, isFalse);

    // 2. Existing user (Approved) -> Must route to home
    final approvedRes = AuthTokenResponse.fromJson({
      'message': 'OTP verified successfully',
      'is_new_user': false,
      'refresh': 'sample_refresh',
      'access': 'sample_access',
      'user': {
        'id': 1,
        'username': 'john',
        'email': 'john@example.com',
        'mobile': '9876543154',
        'user_type': 'driver',
        'is_verified': true,
      },
      'approval_status': 'approved',
      'redirect_to': 'home',
    });
    expect(approvedRes.isNewUser, isFalse);
    expect(approvedRes.isApproved, isTrue);
    expect(approvedRes.redirectTo, 'home');
    expect(approvedRes.user?.username, 'john');
    expect(approvedRes.validToken, 'sample_access');

    // 3. Existing user (Pending) -> Must route to pending screen
    final pendingRes = AuthTokenResponse.fromJson({
      'message': 'OTP verified successfully',
      'is_new_user': false,
      'refresh': 'sample_refresh',
      'access': 'sample_access',
      'user': {
        'id': 2,
        'username': 'jane',
        'email': 'jane@example.com',
        'mobile': '9876543155',
        'user_type': 'driver',
        'is_verified': false,
      },
      'approval_status': 'pending',
      'redirect_to': 'pending',
    });
    expect(pendingRes.isNewUser, isFalse);
    expect(pendingRes.isApproved, isFalse);
    expect(pendingRes.isPending, isTrue);
    expect(pendingRes.redirectTo, 'pending');

    // 4. Existing user (Rejected) -> Must route to pending screen and identify as rejected
    final rejectedRes = AuthTokenResponse.fromJson({
      'message': 'OTP verified successfully',
      'is_new_user': false,
      'refresh': 'sample_refresh',
      'access': 'sample_access',
      'user': {
        'id': 3,
        'username': 'bob',
        'email': 'bob@example.com',
        'mobile': '9876543156',
        'user_type': 'driver',
        'is_verified': false,
      },
      'approval_status': 'rejected',
      'redirect_to': 'pending',
    });
    expect(rejectedRes.isNewUser, isFalse);
    expect(rejectedRes.isApproved, isFalse);
    expect(rejectedRes.isRejected, isTrue);
    expect(rejectedRes.isPending, isFalse);
    expect(rejectedRes.redirectTo, 'pending');

    // 5. Check approval status response
    final checkStatusRes = CheckApprovalStatusResponse.fromJson({
      'approval_status': 'approved',
      'redirect_to': 'home',
      'user': {
        'id': 1,
        'username': 'john',
        'email': 'john@example.com',
        'mobile': '9876543154'
      },
    });
    expect(checkStatusRes.isApproved, isTrue);
    expect(checkStatusRes.redirectTo, 'home');
  });

  test('RideVehicleType parses backend JSON accurately', () {
    final jsonList = [
      {
        "id": 10,
        "service": 8,
        "name": "Bike",
        "description": "Two-wheeler ride",
        "icon": "bike",
        "is_active": true
      },
      {
        "id": 11,
        "service": 8,
        "name": "Auto",
        "description": "Three-wheeler auto rickshaw",
        "icon": "auto",
        "is_active": true
      },
      {
        "id": 12,
        "service": 8,
        "name": "Car",
        "description": "Standard car ride",
        "icon": "car",
        "is_active": true
      },
      {
        "id": 13,
        "service": 8,
        "name": "Premium car",
        "description": "Premium car ride",
        "icon": "premium_car",
        "is_active": true
      },
      {
        "id": 24,
        "service": 8,
        "name": "BMW",
        "description": "VIP RIDE",
        "icon": "",
        "is_active": true
      }
    ];

    final parsed = jsonList.map((e) => RideVehicleType.fromJson(e)).toList();
    expect(parsed.length, 5);
    expect(parsed[0].name, 'Bike');
    expect(parsed[0].id, 10);
    expect(parsed[1].name, 'Auto');
    expect(parsed[2].name, 'Car');
    expect(parsed[3].name, 'Premium car');
    expect(parsed[4].name, 'BMW');
    expect(parsed[4].description, 'VIP RIDE');
  });

  test('ApiConsoleLogger prints only Fleet API request and response', () async {
    final prevDebugPrint = debugPrint;
    final prevFleetMode = ApiConsoleLogger.isFleetMode;
    final prevBlackbuckMode = ApiConsoleLogger.isBlackbuckMode;
    final prevRiderMode = ApiConsoleLogger.isRiderMode;
    final prevPorterMode = ApiConsoleLogger.isPorterMode;
    final printed = <String>[];
    debugPrint = (String? message, {int? wrapWidth}) {
      if (message != null) printed.add(message);
    };

    try {
      final dio = Dio(BaseOptions(baseUrl: ApiEndpoints.baseUrl));
      dio.httpClientAdapter = _JsonStubAdapter();
      dio.interceptors.add(ApiConsoleLogger(enableConsoleLog: true));

      // Non-Fleet/non-Rider/non-Porter APIs stay silent in terminal when modes are off.
      ApiConsoleLogger.isFleetMode = false;
      ApiConsoleLogger.isBlackbuckMode = true;
      ApiConsoleLogger.isRiderMode = false;
      ApiConsoleLogger.isPorterMode = false;
      await dio.get(ApiEndpoints.availableLoads);
      await dio.get(ApiEndpoints.blackbuckEarnings);
      await dio.post(
        ApiEndpoints.registerDriver,
        data: {'username': 'jems'},
      );
      expect(printed, isEmpty);

      // Porter endpoints print requests and responses.
      await dio.get(ApiEndpoints.porterEarnings);
      await dio.get(ApiEndpoints.parcelBookings);
      expect(
        printed.any((line) => line.contains('[PORTER API]')),
        isTrue,
      );
      expect(
        printed.any((line) => line.contains('[PORTER RESPONSE: 200]')),
        isTrue,
      );
      printed.clear();

      // Rider endpoints print requests and responses.
      await dio.get(ApiEndpoints.riderBookings);
      expect(
        printed.any((line) => line.contains('[RIDER API]')),
        isTrue,
      );
      expect(
        printed.any((line) => line.contains('[RIDER RESPONSE: 200]')),
        isTrue,
      );
      printed.clear();

      // Fleet endpoints and fleet mode print requests and responses.
      await dio.post(
        ApiEndpoints.addFleetVehicle,
        data: {'registration_number': 'KL01AB1234'},
      );
      expect(
        printed.any((line) => line.contains('[FLEET API]')),
        isTrue,
      );
      expect(
        printed.any((line) => line.contains('[FLEET RESPONSE: 200]')),
        isTrue,
      );

      printed.clear();
      ApiConsoleLogger.isFleetMode = true;
      await dio.get(ApiEndpoints.availableLoads);
      expect(
        printed.any((line) => line.contains('[FLEET API]')),
        isTrue,
      );
      expect(
        printed.any((line) => line.contains('[FLEET RESPONSE: 200]')),
        isTrue,
      );
    } finally {
      ApiConsoleLogger.isFleetMode = prevFleetMode;
      ApiConsoleLogger.isBlackbuckMode = prevBlackbuckMode;
      ApiConsoleLogger.isRiderMode = prevRiderMode;
      ApiConsoleLogger.isPorterMode = prevPorterMode;
      debugPrint = prevDebugPrint;
    }
  });

  test('addFleetVehicle posts to /vehicles/add/ with expected body fields',
      () async {
    final client = DioClient();
    final prevAdapter = client.dio.httpClientAdapter;
    RequestOptions? capturedReq;
    client.dio.httpClientAdapter = _CaptureAdapter((options) {
      capturedReq = options;
      return {
        'id': 91,
        'vehicle_category': 'medium_truck',
        'make_model_name': 'Tata 407',
        'registration_number': 'KL01AB1234',
        'payload_capacity': '5 tons',
        'fuel_type': 'diesel',
        'rc_book_number': 'RC123456789',
      };
    });

    try {
      final repo = DriverApiRepositoryImpl(client: client);
      final created = await repo.addFleetVehicle(
        VehicleApiModel(
          vehicleNumber: 'KL01AB1234',
          vehicleType: 'pickuptruck',
          brand: 'Tata',
          model: '407',
          capacity: '5 tons',
          fuelType: 'Diesel',
          rcBookNumber: 'RC123456789',
        ),
      );

      expect(capturedReq?.path, ApiEndpoints.addFleetVehicle);
      expect(capturedReq?.method, 'POST');
      expect(capturedReq?.data, {
        'vehicle_category': 'medium_truck',
        'make_model_name': 'Tata 407',
        'registration_number': 'KL01AB1234',
        'payload_capacity': '5 tons',
        'fuel_type': 'diesel',
        'rc_book_number': 'RC123456789',
      });
      expect(created.id, 91);
      expect(created.vehicleNumber, 'KL01AB1234');
    } finally {
      client.dio.httpClientAdapter = prevAdapter;
    }
  });

  test('deleteAccount calls DELETE /api/driver/profile/delete/{id}/', () async {
    final client = DioClient();
    final prevAdapter = client.dio.httpClientAdapter;
    RequestOptions? capturedReq;
    client.dio.httpClientAdapter = _CaptureAdapter((options) {
      capturedReq = options;
      return {'message': 'Account deleted successfully'};
    });

    try {
      final repo = DriverApiRepositoryImpl(client: client);
      await repo.deleteAccount(driverId: 154);

      expect(capturedReq?.path, ApiEndpoints.deleteDriverProfile(154));
      expect(capturedReq?.path, '/api/driver/profile/delete/154/');
      expect(capturedReq?.method, 'DELETE');
    } finally {
      client.dio.httpClientAdapter = prevAdapter;
    }
  });

  test('AuthTokenResponse and CheckApprovalStatusResponse parse approval guard fields', () {
    final pendingAuth = AuthTokenResponse.fromJson({
      'is_approved': false,
      'approval_status': 'pending',
      'redirect_to': 'pending_approval',
      'driver_id': 230,
      'status_token': 'st-pending-123',
    });
    expect(pendingAuth.isApproved, isFalse);
    expect(pendingAuth.isPending, isTrue);
    expect(pendingAuth.isRejected, isFalse);
    expect(pendingAuth.driverId, 230);
    expect(pendingAuth.statusToken, 'st-pending-123');

    final rejectedAuth = AuthTokenResponse.fromJson({
      'is_approved': false,
      'approval_status': 'rejected',
      'redirect_to': 'rejected',
      'error': 'Invalid RC document',
      'driver_id': 231,
      'status_token': 'st-rejected-456',
    });
    expect(rejectedAuth.isApproved, isFalse);
    expect(rejectedAuth.isRejected, isTrue);
    expect(rejectedAuth.message, 'Invalid RC document');
    expect(rejectedAuth.statusToken, 'st-rejected-456');

    final approvedStatus = CheckApprovalStatusResponse.fromJson({
      'is_approved': true,
      'approval_status': 'approved',
      'redirect_to': 'home',
      'message': 'Account approved! Login successful.',
      'access': 'jwt-access-ok',
      'refresh': 'jwt-refresh-ok',
      'user': {'id': 254, 'username': 'Ra', 'email': 'ra@example.com', 'mobile': '2581473692'},
      'driver': {'id': 230, 'username': 'Ra', 'email': 'ra@example.com', 'mobile': '2581473692', 'is_approved': true},
    });
    expect(approvedStatus.isApproved, isTrue);
    expect(approvedStatus.access, 'jwt-access-ok');
    expect(approvedStatus.refresh, 'jwt-refresh-ok');
    expect(approvedStatus.driver?.id, 230);
  });

  test('checkApprovalStatus with statusToken omits Authorization Bearer header', () async {
    final client = DioClient();
    final prevAdapter = client.dio.httpClientAdapter;
    RequestOptions? capturedReq;
    client.dio.httpClientAdapter = _CaptureAdapter((options) {
      capturedReq = options;
      return {
        'is_approved': false,
        'approval_status': 'pending',
        'redirect_to': 'pending_approval',
      };
    });

    try {
      final repo = DriverApiRepositoryImpl(client: client);
      final res = await repo.checkApprovalStatus(statusToken: 'st-xyz');
      expect(res.isPending, isTrue);
      expect(capturedReq?.path, ApiEndpoints.checkApprovalStatus);
      expect(capturedReq?.queryParameters['status_token'], 'st-xyz');
      expect(capturedReq?.headers.containsKey('Authorization'), isFalse);
    } finally {
      client.dio.httpClientAdapter = prevAdapter;
    }
  });

  test('Fleet owner registration serializes expected PAN and Aadhaar body and parses pending response', () {
    const sampleImg = 'data:image/png;base64,iVBORw0KGgo=';
    final req = DriverRegisterRequest(
      username: 'driver_full_name',
      email: 'driver@example.com',
      mobile: '9888666002',
      partnerType: 'fleet_owner',
      profilePhoto: sampleImg,
      bankAccountNumber: '123456789012',
      bankName: 'HDFC Bank',
      ifscCode: 'HDFC0001234',
      panNumber: 'ABCDE1234F',
      panCard: sampleImg,
      aadhaarNumber: '1234 5678 9012',
      aadhaarCard: sampleImg,
      aadhaarBack: sampleImg,
      drivingLicence: sampleImg,
      idProof: sampleImg,
      vehicleType: 'small_truck',
      vehicleNumber: 'KL07As1234',
      brand: 'Tata',
      model: '407 Gold',
      capacity: '2.5 Ton',
      fuelType: 'diesel',
      rcBookNumber: 'RC9876543210',
      rcDocument: sampleImg,
    );

    final json = req.toJson();
    expect(json['username'], 'driver_full_name');
    expect(json['email'], 'driver@example.com');
    expect(json['mobile'], '9888666002');
    expect(json['partner_type'], 'fleet_owner');
    expect(json['pan_number'], 'ABCDE1234F');
    expect(json['pan_card'], sampleImg);
    expect(json['aadhaar_number'], '1234 5678 9012');
    expect(json['aadhaar_card'], sampleImg);
    expect(json['aadhaar_back'], sampleImg);
    expect(json['bank_account_number'], '123456789012');
    expect(json['bank_name'], 'HDFC Bank');
    expect(json['ifsc_code'], 'HDFC0001234');

    final profile = DriverProfileModel.fromJson({
      'id': 282,
      'driver_id': 282,
      'user_id': 307,
      'user': {
        'id': 307,
        'username': 'driver_full_name',
        'email': 'driver@example.com',
        'mobile': '9888666002',
      },
      'pan_number': 'ABCDE1234F',
      'pan_card': 'https://cooliedriver.pythonanywhere.com/media/documents/pan_card/pan_b3d2886866.png',
      'aadhaar_number': '1234 5678 9012',
      'aadhaar_card': 'https://cooliedriver.pythonanywhere.com/media/documents/aadhaar_card/aadhaar_d74b0f4e16.png',
      'aadhaar_back': 'https://cooliedriver.pythonanywhere.com/media/documents/aadhaar_card/aadhaar_back_861ee258a7.png',
      'verification_status': 'pending',
      'approval_status': 'pending',
      'is_approved': false,
      'is_registered': true,
      'redirect_to': 'pending_approval',
      'status_token': 'eyJkcml2ZXJfaWQiOjI4MiwidXNlcl9pZCI6MzA3fQ:1xgbhM:RHr_eDYxENxMpPjgBU4p4Tbn1x1zWTwSVQEBllREM9o',
    });

    expect(profile.id, 282);
    expect(profile.userId, 307);
    expect(profile.panNumber, 'ABCDE1234F');
    expect(profile.aadhaarNumber, '1234 5678 9012');
    expect(profile.isApproved, isFalse);
    expect(profile.approvalStatus, 'pending');
    expect(profile.redirectTo, 'pending_approval');
    expect(profile.statusToken, isNotEmpty);
  });

  test('getFleetDocuments calls /api/fleet/documents/?driver_id={id} and parses PAN/Aadhaar docs', () async {
    final client = DioClient();
    final prevAdapter = client.dio.httpClientAdapter;
    RequestOptions? capturedReq;
    client.dio.httpClientAdapter = _CaptureAdapter((options) {
      capturedReq = options;
      return {
        'driver_id': 283,
        'blackbuck_id': 283,
        'verification_status': 'approved',
        'approval_status': 'approved',
        'is_approved': true,
        'driving_licence': '',
        'id_proof': 'https://cooliedriver.pythonanywhere.com/media/documents/id_proof/id_proof_e9ff8cdd21.jpg',
        'pan_number': 'AAOGE2313A',
        'pan_card': 'https://cooliedriver.pythonanywhere.com/media/documents/pan_card/pan_8d450862fb.jpg',
        'aadhaar_number': '123412341234',
        'aadhaar_card': 'https://cooliedriver.pythonanywhere.com/media/documents/aadhaar_card/aadhaar_fc55bb7edf.jpg',
        'aadhaar_back': 'https://cooliedriver.pythonanywhere.com/media/documents/aadhaar_card/aadhaar_back_929c41cd18.jpg',
        'vehicles': [],
      };
    });

    try {
      final repo = DriverApiRepositoryImpl(client: client);
      final docs = await repo.getFleetDocuments(driverId: 283);

      expect(capturedReq?.path, '/api/fleet/documents/?driver_id=283');
      expect(capturedReq?.method, 'GET');
      expect(docs.driverId, 283);
      expect(docs.verificationStatus, 'approved');
      expect(docs.panNumber, 'AAOGE2313A');
      expect(docs.panCard, contains('pan_8d450862fb.jpg'));
      expect(docs.aadhaarNumber, '123412341234');
      expect(docs.aadhaarCard, contains('aadhaar_fc55bb7edf.jpg'));
      expect(docs.aadhaarBack, contains('aadhaar_back_929c41cd18.jpg'));
    } finally {
      client.dio.httpClientAdapter = prevAdapter;
    }
  });

  test('FcmService parses booking_cancelled and booking_taken dismissal messages', () {
    final cancelledEvent = FcmService.parseDismissalMessage({
      'type': 'booking_cancelled',
      'event': 'booking_cancelled',
      'action': 'dismiss_booking_request',
      'booking_id': '123',
      'local_booking_id': '45',
      'external_booking_id': '123',
      'service_type': 'ride',
      'status': 'cancelled',
      'is_cancelled': 'true',
      'reason': 'Customer cancelled',
    });

    expect(cancelledEvent, isNotNull);
    expect(cancelledEvent!.isCancelled, isTrue);
    expect(cancelledEvent.candidateIds, containsAll(['123', '45']));
    expect(cancelledEvent.displayMessage, 'Customer cancelled');

    final takenEvent = FcmService.parseDismissalMessage({
      'type': 'booking_taken',
      'booking_id': '999',
    });
    expect(takenEvent, isNotNull);
    expect(takenEvent!.isTaken, isTrue);
    expect(takenEvent.candidateIds, contains('999'));
  });

  test('BookingStatusResponse, PendingBookingsPollResult, and Job.matchesBookingIds reconcile cancelled rides', () async {
    final poll = PendingBookingsPollResult.fromJson({
      'pending_requests': [],
      'count': 0,
      'cancelled_booking_ids': [123, 45],
    });
    expect(poll.pendingRequests, isEmpty);
    expect(poll.cancelledBookingIds, ['123', '45']);

    final status = BookingStatusResponse.fromJson({
      'booking_id': 123,
      'local_booking_id': 45,
      'external_booking_id': 123,
      'service_type': 'ride',
      'status': 'cancelled',
      'is_cancelled': true,
      'is_available': false,
      'driver_id': null,
    });
    expect(status.shouldDismiss, isTrue);

    final job = Job(
      id: '123',
      localBookingId: '45',
      externalBookingId: '123',
      type: JobType.ride,
      status: JobStatus.available,
      pickup: const LocationPoint(
        latitude: 10.0,
        longitude: 76.0,
        title: 'Pickup',
        address: 'Pickup',
      ),
      destination: const LocationPoint(
        latitude: 10.1,
        longitude: 76.1,
        title: 'Drop',
        address: 'Drop',
      ),
      distanceKm: 5.0,
      estimatedMinutes: 15,
      grossFare: 150,
      netEarnings: 150,
      customerName: 'Test',
      customerPhone: '9999999999',
      customerRating: 4.8,
      vehicleRequired: 'Car',
      createdAt: DateTime(2026, 12, 26),
    );
    expect(job.matchesBookingIds(['45']), isTrue);
    expect(job.matchesBookingIds(['999']), isFalse);

    final client = DioClient();
    final prevAdapter = client.dio.httpClientAdapter;
    RequestOptions? capturedReq;
    client.dio.httpClientAdapter = _CaptureAdapter((options) {
      capturedReq = options;
      return {
        'booking_id': 123,
        'status': 'cancelled',
        'is_cancelled': true,
        'is_available': false,
      };
    });
    try {
      final repo = DriverApiRepositoryImpl(client: client);
      final fetched = await repo.getBookingAvailabilityStatus('123', isRide: true);
      expect(capturedReq?.path, '/api/rider-bookings/123/status/');
      expect(fetched?.shouldDismiss, isTrue);
    } finally {
      client.dio.httpClientAdapter = prevAdapter;
    }
  });

  test('Porter booking uses exact backend amount from Accept through Completed', () {
    final acceptBooking = BookingApiModel.fromJson({
      'id': 501,
      'service_type': 'goods',
      'partner_type': 'parcel_transportation',
      'status': 'pending',
      'pickup_location': 'Kakkanad, Kochi',
      'drop_location': 'Edappally, Kochi',
      'fare_amount': 450.0,
    });
    final acceptJob = acceptBooking.toJob(overrideStatus: JobStatus.accepted);
    final porterJob = acceptJob.toPorterJob();

    expect(acceptJob.displayPrice, 450.0);
    expect(acceptJob.netEarnings, 450.0);
    expect(porterJob.netEarnings, 450.0);
    expect(porterJob.totalFare, 450.0);
  });

  test('cancelGoodsBooking posts to /api/driver/goods/cancel/ with booking_id, driver_id, reason', () async {
    final client = DioClient();
    final prevAdapter = client.dio.httpClientAdapter;
    RequestOptions? capturedReq;
    client.dio.httpClientAdapter = _CaptureAdapter((options) {
      capturedReq = options;
      return {'status': 'cancelled', 'message': 'Booking cancelled'};
    });

    try {
      final repo = DriverApiRepositoryImpl(client: client);
      await repo.cancelGoodsBooking(116, driverId: 42, reason: 'Driver unavailable');
      expect(capturedReq?.path, '/api/driver/goods/cancel/');
      expect(capturedReq?.method, 'POST');
      expect(capturedReq?.data, {
        'booking_id': 116,
        'driver_id': 42,
        'reason': 'Driver unavailable',
      });
    } finally {
      client.dio.httpClientAdapter = prevAdapter;
    }
  });

  test('cancelDriverRide, verifyBookingOtp leading zero, and FcmService new_booking work cleanly', () async {
    final client = DioClient();
    final prevAdapter = client.dio.httpClientAdapter;
    final capturedReqs = <RequestOptions>[];
    client.dio.httpClientAdapter = _CaptureAdapter((options) {
      capturedReqs.add(options);
      return {'status': 'pending', 'message': 'Ride cancelled by driver'};
    });

    try {
      final repo = DriverApiRepositoryImpl(client: client);
      await repo.cancelDriverRide(210, reason: 'Vehicle issue');
      await repo.verifyBookingOtp(210, '0412');

      expect(capturedReqs[0].path, '/api/driver/ride/cancel/');
      expect(capturedReqs[0].data, {
        'booking_id': 210,
        'reason': 'Vehicle issue',
      });
      expect(capturedReqs[1].path, '/api/bookings/210/verify-otp/');
      expect(capturedReqs[1].data, {'otp': '0412'});
    } finally {
      client.dio.httpClientAdapter = prevAdapter;
    }

    final newIds = FcmService.parseNewBookingIds({
      'type': 'new_booking',
      'booking_id': '210',
      'local_booking_id': '55',
    });
    expect(newIds, containsAll(['210', '55']));
  });

  test('Porter helper requirement parses Loading, Unloading, Both, and None cleanly', () {
    final loadingBooking = BookingApiModel.fromJson({
      'id': 601,
      'service_type': 'goods',
      'partner_type': 'parcel_transportation',
      'status': 'pending',
      'pickup_location': 'A',
      'drop_location': 'B',
      'helper_requirement': 'loading',
    });
    expect(loadingBooking.toJob().helperRequirement, 'Loading');
    expect(loadingBooking.toJob().toPorterJob().loadingHelpRequired, 'Loading');

    final unloadingBooking = BookingApiModel.fromJson({
      'id': 602,
      'service_type': 'goods',
      'partner_type': 'parcel_transportation',
      'status': 'pending',
      'pickup_location': 'A',
      'drop_location': 'B',
      'helper_required': 'unloading',
    });
    expect(unloadingBooking.toJob().helperRequirement, 'Unloading');

    final bothBooking = BookingApiModel.fromJson({
      'id': 603,
      'service_type': 'goods',
      'partner_type': 'parcel_transportation',
      'status': 'pending',
      'pickup_location': 'A',
      'drop_location': 'B',
      'helper_requirement': 'both',
    });
    expect(bothBooking.toJob().helperRequirement, 'Loading & Unloading');

    final noneBooking = BookingApiModel.fromJson({
      'id': 604,
      'service_type': 'goods',
      'partner_type': 'parcel_transportation',
      'status': 'pending',
      'pickup_location': 'A',
      'drop_location': 'B',
      'helper_requirement': 'none',
    });
    expect(noneBooking.toJob().helperRequirement, isNull);
    expect(noneBooking.toJob().toPorterJob().loadingHelpRequired, isNull);

    final boolBothBooking = BookingApiModel.fromJson({
      'id': 605,
      'service_type': 'goods',
      'partner_type': 'parcel_transportation',
      'status': 'pending',
      'pickup_location': 'A',
      'drop_location': 'B',
      'loading_required': true,
      'unloading_required': true,
    });
    expect(boolBothBooking.toJob().helperRequirement, 'Loading & Unloading');
    expect(
      boolBothBooking.toJob().toPorterJob().loadingHelpRequired,
      'Loading & Unloading',
    );
  });

  test('ApiException preserves valid 4xx validation messages and sanitizes HTML/5xx errors', () {
    DioException makeBadResponse(int statusCode, dynamic data) {
      final req = RequestOptions(path: '/api/test/');
      return DioException(
        requestOptions: req,
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: req,
          statusCode: statusCode,
          data: data,
        ),
      );
    }

    expect(
      ApiException.fromDioError(makeBadResponse(400, {'error': 'Invalid OTP'})).message,
      'Invalid OTP',
    );
    expect(
      ApiException.fromDioError(
        makeBadResponse(400, {'message': 'Phone number already registered'}),
      ).message,
      'Phone number already registered',
    );
    expect(
      ApiException.fromDioError(
        makeBadResponse(400, '<!doctype html><html><body>Bad Request</body></html>'),
      ).message,
      'Something went wrong. Please try again.',
    );
    expect(
      ApiException.fromDioError(
        makeBadResponse(404, '<html><body><h1>Not Found</h1></body></html>'),
      ).message,
      'Something went wrong. Please try again.',
    );
    expect(
      ApiException.fromDioError(makeBadResponse(401, null)).message,
      'Unauthorized. Please login again.',
    );
    expect(
      ApiException.fromDioError(makeBadResponse(403, '')).message,
      'You do not have permission for this action.',
    );
    expect(
      ApiException.fromDioError(
        makeBadResponse(500, '<!doctype html><html><h1>Server Error (500)</h1></html>'),
      ).message,
      'Server issue. Please try again later.',
    );
    expect(
      ApiException.fromDioError(makeBadResponse(502, {'detail': 'Bad gateway'})).message,
      'Server issue. Please try again later.',
    );
    expect(
      ApiException.fromDioError(makeBadResponse(503, 'Service Unavailable')).message,
      'Server issue. Please try again later.',
    );
    expect(
      ApiException(message: '<html>raw</html>', statusCode: 500).message,
      'Server issue. Please try again later.',
    );
  });
}

class _CaptureAdapter implements HttpClientAdapter {
  final Map<String, dynamic> Function(RequestOptions options) onRequest;
  _CaptureAdapter(this.onRequest);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromString(
      jsonEncode(onRequest(options)),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

class _JsonStubAdapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromString(
      jsonEncode({'ok': true}),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}
