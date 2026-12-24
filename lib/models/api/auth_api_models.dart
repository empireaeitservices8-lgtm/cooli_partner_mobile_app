library;

/// Authentication & Driver Profile API Models matching CoolieDriver Backend

class SendOtpRequest {
  final String mobile;
  final String otpType; // e.g. 'login', 'register'

  SendOtpRequest({required this.mobile, this.otpType = 'login'});

  Map<String, dynamic> toJson() => {
        'mobile': mobile,
        'otp_type': otpType,
      };
}

class SendOtpResponse {
  final bool success;
  final String message;
  final dynamic data;

  SendOtpResponse({required this.success, required this.message, this.data});

  factory SendOtpResponse.fromJson(dynamic json) {
    if (json is Map<String, dynamic>) {
      return SendOtpResponse(
        success: json['success'] ?? true,
        message: json['message'] ?? json['detail'] ?? 'OTP sent successfully',
        data: json,
      );
    }
    return SendOtpResponse(success: true, message: json.toString(), data: json);
  }
}

class VerifyOtpRequest {
  final String mobile;
  final String otp;
  final String otpType;
  final String? fcmToken;

  VerifyOtpRequest({
    required this.mobile,
    required this.otp,
    this.otpType = 'login',
    this.fcmToken,
  });

  Map<String, dynamic> toJson() => {
        'mobile': mobile,
        'otp': otp,
        'otp_type': otpType,
        if (fcmToken != null && fcmToken!.isNotEmpty) 'fcm_token': fcmToken,
      };
}

class UserModel {
  final int? id;
  final String username;
  final String email;
  final String mobile;
  final String userType;
  final String? profilePhoto;
  final String? address;
  final bool isVerified;
  final String? createdAt;
  final String? updatedAt;

  UserModel({
    this.id,
    required this.username,
    required this.email,
    required this.mobile,
    this.userType = 'driver',
    this.profilePhoto,
    this.address,
    this.isVerified = false,
    this.createdAt,
    this.updatedAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] is int
          ? json['id']
          : int.tryParse(json['id']?.toString() ?? ''),
      username: json['username']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      mobile: json['mobile']?.toString() ?? '',
      userType: json['user_type']?.toString() ?? 'driver',
      profilePhoto: json['profile_photo']?.toString(),
      address: json['address']?.toString(),
      isVerified: json['is_verified'] == true,
      createdAt: json['created_at']?.toString(),
      updatedAt: json['updated_at']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'email': email,
        'mobile': mobile,
        'user_type': userType,
        'profile_photo': profilePhoto,
        'address': address,
        'is_verified': isVerified,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };
}

class AuthTokenResponse {
  final String? access;
  final String? refresh;
  final String? token;
  final int? userId;
  final dynamic driverId;
  final String? statusToken;
  final String? message;
  final bool isNewUser;
  final bool _isApprovedFlag;
  final String? approvalStatus;
  final String? redirectTo;
  final UserModel? user;
  final Map<String, dynamic>? rawData;

  AuthTokenResponse({
    this.access,
    this.refresh,
    this.token,
    this.userId,
    this.driverId,
    this.statusToken,
    this.message,
    this.isNewUser = false,
    bool isApproved = false,
    this.approvalStatus,
    this.redirectTo,
    this.user,
    this.rawData,
  }) : _isApprovedFlag = isApproved;

  String get validToken => access ?? token ?? '';
  bool get isApproved =>
      _isApprovedFlag || approvalStatus == 'approved' || redirectTo == 'home';
  bool get isPending =>
      !isApproved &&
      !isRejected &&
      (approvalStatus == 'pending' ||
          redirectTo == 'pending_approval' ||
          redirectTo == 'pending');
  bool get isRejected =>
      approvalStatus == 'rejected' || redirectTo == 'rejected';

  factory AuthTokenResponse.fromJson(Map<String, dynamic> json) {
    final payload = (json['data'] is Map<String, dynamic>)
        ? json['data'] as Map<String, dynamic>
        : json;

    final userJson = payload['user'] ?? payload['driver'] ?? payload['profile'];
    UserModel? user;
    if (userJson is Map<String, dynamic>) {
      user = UserModel.fromJson(userJson);
    } else if (payload.containsKey('username') ||
        payload.containsKey('mobile')) {
      user = UserModel.fromJson(payload);
    }

    final isNew = payload['is_new_user'] == true || json['is_new_user'] == true;
    final isApproved =
        payload['is_approved'] == true || json['is_approved'] == true;
    final approval = (payload['approval_status'] ?? json['approval_status'])
        ?.toString()
        .toLowerCase();
    final redirect = (payload['redirect_to'] ?? json['redirect_to'])
        ?.toString()
        .toLowerCase();
    final statusToken =
        (payload['status_token'] ?? json['status_token'])?.toString().trim();
    final driverId = payload['driver_id'] ?? json['driver_id'];

    return AuthTokenResponse(
      access: payload['access'] ??
          payload['token'] ??
          payload['access_token'] ??
          json['access'] ??
          json['token'] ??
          json['access_token'],
      refresh: payload['refresh'] ??
          payload['refresh_token'] ??
          json['refresh'] ??
          json['refresh_token'],
      token: payload['token'] ??
          payload['access'] ??
          json['token'] ??
          json['access'],
      userId: user?.id ??
          (payload['user_id'] is int
              ? payload['user_id']
              : int.tryParse(payload['user_id']?.toString() ??
                  json['user_id']?.toString() ??
                  '')),
      driverId: driverId,
      statusToken:
          (statusToken != null && statusToken.isNotEmpty) ? statusToken : null,
      message: (json['error'] ??
              payload['error'] ??
              json['message'] ??
              payload['message'] ??
              json['detail'] ??
              payload['detail'])
          ?.toString(),
      isNewUser: isNew,
      isApproved: isApproved,
      approvalStatus: approval,
      redirectTo: redirect,
      user: user,
      rawData: json,
    );
  }
}

class CheckApprovalStatusResponse {
  final bool _isApprovedFlag;
  final String approvalStatus;
  final String redirectTo;
  final String? message;
  final String? access;
  final String? refresh;
  final String? statusToken;
  final dynamic driverId;
  final UserModel? user;
  final DriverProfileModel? driver;
  final Map<String, dynamic>? rawData;

  CheckApprovalStatusResponse({
    bool isApproved = false,
    required this.approvalStatus,
    required this.redirectTo,
    this.message,
    this.access,
    this.refresh,
    this.statusToken,
    this.driverId,
    this.user,
    this.driver,
    this.rawData,
  }) : _isApprovedFlag = isApproved;

  bool get isApproved =>
      _isApprovedFlag || approvalStatus == 'approved' || redirectTo == 'home';
  bool get isPending =>
      !isApproved &&
      !isRejected &&
      (approvalStatus == 'pending' ||
          redirectTo == 'pending_approval' ||
          redirectTo == 'pending');
  bool get isRejected =>
      approvalStatus == 'rejected' || redirectTo == 'rejected';

  factory CheckApprovalStatusResponse.fromJson(Map<String, dynamic> json) {
    final payload = (json['data'] is Map<String, dynamic>)
        ? json['data'] as Map<String, dynamic>
        : json;
    final approval =
        (payload['approval_status'] ?? json['approval_status'])
                ?.toString()
                .toLowerCase() ??
            'pending';
    final redirect = (payload['redirect_to'] ?? json['redirect_to'])
            ?.toString()
            .toLowerCase() ??
        'pending_approval';
    final isApproved =
        payload['is_approved'] == true || json['is_approved'] == true;
    final statusToken =
        (payload['status_token'] ?? json['status_token'])?.toString().trim();

    return CheckApprovalStatusResponse(
      isApproved: isApproved,
      approvalStatus: approval,
      redirectTo: redirect,
      message: (payload['message'] ??
              json['message'] ??
              payload['error'] ??
              json['error'])
          ?.toString(),
      access: (payload['access'] ?? json['access'])?.toString(),
      refresh: (payload['refresh'] ?? json['refresh'])?.toString(),
      statusToken:
          (statusToken != null && statusToken.isNotEmpty) ? statusToken : null,
      driverId: payload['driver_id'] ?? json['driver_id'],
      user: payload['user'] is Map<String, dynamic>
          ? UserModel.fromJson(payload['user'])
          : (json['user'] is Map<String, dynamic>
              ? UserModel.fromJson(json['user'])
              : null),
      driver: payload['driver'] is Map<String, dynamic>
          ? DriverProfileModel.fromJson(payload['driver'])
          : (json['driver'] is Map<String, dynamic>
              ? DriverProfileModel.fromJson(json['driver'])
              : null),
      rawData: json,
    );
  }
}

class DriverRegisterRequest {
  final String username;
  final String email;
  final String mobile;
  final String
      partnerType; // rider, parcel_transportation, truck_driver, fleet_owner
  final String? profilePhoto;
  final String drivingLicence;
  final String? idProof;
  final String bankAccountNumber;
  final String bankName;
  final String ifscCode;
  final String vehicleType;
  final int? vehicleTypeId;
  final String vehicleTypeDisplay;
  final String vehicleNumber;
  final String brand;
  final String model;
  final String makeModel;
  final String capacity;
  final String fuelType;
  final String rcBookNumber;
  final String? rcDocument;
  final String? insuranceDocument;
  final String? panNumber;
  final String? panCard;
  final String? aadhaarNumber;
  final String? aadhaarCard;
  final String? aadhaarBack;

  DriverRegisterRequest({
    required this.username,
    required this.email,
    required this.mobile,
    this.partnerType = 'rider',
    this.profilePhoto,
    this.drivingLicence = 'driving_licence_doc',
    this.idProof,
    this.bankAccountNumber = '',
    this.bankName = '',
    this.ifscCode = '',
    this.vehicleType = '',
    this.vehicleTypeId,
    this.vehicleTypeDisplay = '',
    this.vehicleNumber = '',
    this.brand = '',
    this.model = '',
    this.makeModel = '',
    this.capacity = '',
    this.fuelType = '',
    this.rcBookNumber = '',
    this.rcDocument,
    this.insuranceDocument,
    this.panNumber,
    this.panCard,
    this.aadhaarNumber,
    this.aadhaarCard,
    this.aadhaarBack,
  });

  Map<String, dynamic> toJson({String? fcmToken}) => {
        'username': username,
        if (email.isNotEmpty) 'email': email,
        'mobile': mobile,
        'partner_type': partnerType,
        if (profilePhoto != null && profilePhoto!.isNotEmpty)
          'profile_photo': profilePhoto,
        if (drivingLicence.isNotEmpty) 'driving_licence': drivingLicence,
        if (idProof != null && idProof!.isNotEmpty) 'id_proof': idProof,
        if (panNumber != null && panNumber!.isNotEmpty) 'pan_number': panNumber,
        if (panCard != null && panCard!.isNotEmpty) 'pan_card': panCard,
        if (aadhaarNumber != null && aadhaarNumber!.isNotEmpty)
          'aadhaar_number': aadhaarNumber,
        if (aadhaarCard != null && aadhaarCard!.isNotEmpty)
          'aadhaar_card': aadhaarCard,
        if (aadhaarBack != null && aadhaarBack!.isNotEmpty)
          'aadhaar_back': aadhaarBack,
        if (bankAccountNumber.isNotEmpty)
          'bank_account_number': bankAccountNumber,
        if (bankName.isNotEmpty) 'bank_name': bankName,
        if (ifscCode.isNotEmpty) 'ifsc_code': ifscCode,
        if (vehicleType.isNotEmpty) 'vehicle_type': vehicleType,
        if (vehicleNumber.isNotEmpty) 'vehicle_number': vehicleNumber,
        if (brand.isNotEmpty) 'brand': brand,
        if (model.isNotEmpty) 'model': model,
        if (makeModel.isNotEmpty) 'make_model_name': makeModel,
        if (capacity.isNotEmpty) 'capacity': capacity,
        if (fuelType.isNotEmpty) 'fuel_type': fuelType,
        if (rcBookNumber.isNotEmpty) 'rc_book_number': rcBookNumber,
        if (rcDocument != null && rcDocument!.isNotEmpty)
          'rc_document': rcDocument,
        if (insuranceDocument != null && insuranceDocument!.isNotEmpty)
          'insurance_document': insuranceDocument,
        if (fcmToken != null && fcmToken.isNotEmpty) 'fcm_token': fcmToken,
      };
}

class DriverProfileModel {
  final dynamic id;
  final int? userId;
  final String username;
  final String email;
  final String mobile;
  final String? partnerType;
  final String? verificationStatus;
  final String? approvalStatus;
  final bool isApproved;
  final String? statusToken;
  final String? redirectTo;
  final String? message;
  final String? drivingLicence;
  final String? idProof;
  final String? panNumber;
  final String? panCard;
  final String? aadhaarNumber;
  final String? aadhaarCard;
  final String? aadhaarBack;
  final String? bankAccountNumber;
  final String? bankName;
  final String? ifscCode;
  final String? upiId;
  final String? accessToken;
  final String? refreshToken;
  final String? fullName;
  final String? address;
  final String? profilePhoto;
  final String? partnerLabel;
  final String? bankAccountDisplay;
  final String? primaryVehicleId;
  final String? vehicleType;
  final bool isVerified;
  final bool isOnline;
  final double? lat;
  final double? lng;
  final double rating;
  final int totalTrips;
  final int totalReviews;
  final double? walletBalance;

  DriverProfileModel({
    this.id,
    this.userId,
    required this.username,
    required this.email,
    required this.mobile,
    this.partnerType,
    this.verificationStatus,
    this.approvalStatus,
    this.isApproved = false,
    this.statusToken,
    this.redirectTo,
    this.message,
    this.drivingLicence,
    this.idProof,
    this.panNumber,
    this.panCard,
    this.aadhaarNumber,
    this.aadhaarCard,
    this.aadhaarBack,
    this.bankAccountNumber,
    this.bankName,
    this.ifscCode,
    this.upiId,
    this.accessToken,
    this.refreshToken,
    this.fullName,
    this.address,
    this.profilePhoto,
    this.partnerLabel,
    this.bankAccountDisplay,
    this.primaryVehicleId,
    this.vehicleType,
    this.isVerified = false,
    this.isOnline = false,
    this.lat,
    this.lng,
    this.rating = 0.0,
    this.totalTrips = 0,
    this.totalReviews = 0,
    this.walletBalance,
  });

  factory DriverProfileModel.fromJson(Map<String, dynamic> json) {
    final dataMap = json['data'] is Map
        ? Map<String, dynamic>.from(json['data'] as Map)
        : json;
    final profileMap = dataMap['driver'] is Map
        ? Map<String, dynamic>.from(dataMap['driver'] as Map)
        : (dataMap['profile'] is Map
            ? Map<String, dynamic>.from(dataMap['profile'] as Map)
            : dataMap);
    final tokensMap = dataMap['tokens'] is Map
        ? Map<String, dynamic>.from(dataMap['tokens'] as Map)
        : (json['tokens'] is Map
            ? Map<String, dynamic>.from(json['tokens'] as Map)
            : null);
    final rawUser = profileMap['user'] ?? dataMap['user'] ?? json['user'];
    final userPart = rawUser is Map ? Map<String, dynamic>.from(rawUser) : null;

    String? firstNonEmptyString(List<dynamic> candidates) {
      for (final candidate in candidates) {
        final str = candidate?.toString().trim();
        if (str != null && str.isNotEmpty && str != 'null') {
          return str;
        }
      }
      return null;
    }

    final resolvedAccess = firstNonEmptyString([
      json['access'],
      json['token'],
      json['access_token'],
      dataMap['access'],
      dataMap['token'],
      dataMap['access_token'],
      profileMap['access'],
      profileMap['token'],
      profileMap['access_token'],
      tokensMap?['access'],
      tokensMap?['token'],
      tokensMap?['access_token'],
    ]);
    final resolvedRefresh = firstNonEmptyString([
      json['refresh'],
      json['refresh_token'],
      dataMap['refresh'],
      dataMap['refresh_token'],
      profileMap['refresh'],
      profileMap['refresh_token'],
      tokensMap?['refresh'],
      tokensMap?['refresh_token'],
    ]);

    final bankMap = profileMap['bank_account'] is Map
        ? Map<String, dynamic>.from(profileMap['bank_account'] as Map)
        : null;
    final docsMap = profileMap['documents_summary'] is Map
        ? Map<String, dynamic>.from(profileMap['documents_summary'] as Map)
        : null;
    final walletMap = profileMap['wallet'] is Map
        ? Map<String, dynamic>.from(profileMap['wallet'] as Map)
        : null;
    final rawVehiclesList =
        profileMap['vehicles'] ?? dataMap['vehicles'] ?? json['vehicles'];
    final firstVehicleInList = (rawVehiclesList is List &&
            rawVehiclesList.isNotEmpty &&
            rawVehiclesList.first is Map)
        ? rawVehiclesList.first
        : null;
    final rawPrimaryVehicle = profileMap['primary_vehicle'] ??
        dataMap['primary_vehicle'] ??
        profileMap['vehicle'] ??
        dataMap['vehicle'] ??
        json['vehicle'] ??
        firstVehicleInList;
    String? resolvedPrimaryVehicleId;
    String? resolvedVehicleType = firstNonEmptyString([
      profileMap['vehicle_type'],
      profileMap['vehicle_type_display'],
      profileMap['vehicle_category'],
      dataMap['vehicle_type'],
      dataMap['vehicle_type_display'],
      dataMap['vehicle_category'],
      json['vehicle_type'],
      json['vehicle_type_display'],
      json['vehicle_category'],
    ]);
    if (rawPrimaryVehicle is Map) {
      resolvedPrimaryVehicleId =
          (rawPrimaryVehicle['id'] ?? rawPrimaryVehicle['vehicle_id'])
              ?.toString()
              .trim();
      resolvedVehicleType ??= firstNonEmptyString([
        rawPrimaryVehicle['vehicle_type'],
        rawPrimaryVehicle['vehicle_type_display'],
        rawPrimaryVehicle['vehicle_category'],
        rawPrimaryVehicle['name'],
        rawPrimaryVehicle['service_name'],
      ]);
    } else if (rawPrimaryVehicle != null &&
        rawPrimaryVehicle.toString().trim() != 'null') {
      resolvedPrimaryVehicleId = rawPrimaryVehicle.toString().trim();
    }
    if (resolvedPrimaryVehicleId != null && resolvedPrimaryVehicleId.isEmpty) {
      resolvedPrimaryVehicleId = null;
    }

    return DriverProfileModel(
      id: profileMap['id'] ??
          profileMap['driver_id'] ??
          profileMap['partner_id'] ??
          dataMap['id'] ??
          json['id'],
      userId: userPart?['id'] is int
          ? userPart!['id'] as int
          : int.tryParse(
              userPart?['id']?.toString() ??
                  profileMap['user_id']?.toString() ??
                  dataMap['user_id']?.toString() ??
                  json['user_id']?.toString() ??
                  '',
            ),
      username: (profileMap['username'] ??
              userPart?['username'] ??
              profileMap['name'] ??
              dataMap['username'] ??
              '')
          .toString(),
      email:
          (profileMap['email'] ?? userPart?['email'] ?? dataMap['email'] ?? '')
              .toString(),
      mobile: (profileMap['mobile'] ??
              userPart?['mobile'] ??
              profileMap['phone'] ??
              dataMap['mobile'] ??
              '')
          .toString(),
      partnerType:
          (profileMap['partner_type'] ?? dataMap['partner_type'])?.toString(),
      verificationStatus:
          (profileMap['verification_status'] ?? dataMap['verification_status'])
              ?.toString(),
      approvalStatus: firstNonEmptyString([
        profileMap['approval_status'],
        dataMap['approval_status'],
        json['approval_status'],
      ]),
      isApproved: profileMap['is_approved'] == true ||
          dataMap['is_approved'] == true ||
          json['is_approved'] == true,
      statusToken: firstNonEmptyString([
        json['status_token'],
        dataMap['status_token'],
        profileMap['status_token'],
      ]),
      redirectTo: firstNonEmptyString([
        json['redirect_to'],
        dataMap['redirect_to'],
        profileMap['redirect_to'],
      ]),
      message: firstNonEmptyString([
        json['message'],
        dataMap['message'],
        profileMap['message'],
      ]),
      drivingLicence: (profileMap['driving_licence'] ??
              docsMap?['driving_licence'] ??
              dataMap['driving_licence'])
          ?.toString(),
      idProof: (profileMap['id_proof'] ??
              docsMap?['id_proof'] ??
              dataMap['id_proof'])
          ?.toString(),
      panNumber: firstNonEmptyString([
        profileMap['pan_number'],
        docsMap?['pan_number'],
        dataMap['pan_number'],
      ]),
      panCard: firstNonEmptyString([
        profileMap['pan_card'],
        docsMap?['pan_card'],
        dataMap['pan_card'],
      ]),
      aadhaarNumber: firstNonEmptyString([
        profileMap['aadhaar_number'],
        docsMap?['aadhaar_number'],
        dataMap['aadhaar_number'],
      ]),
      aadhaarCard: firstNonEmptyString([
        profileMap['aadhaar_card'],
        docsMap?['aadhaar_card'],
        dataMap['aadhaar_card'],
      ]),
      aadhaarBack: firstNonEmptyString([
        profileMap['aadhaar_back'],
        docsMap?['aadhaar_back'],
        dataMap['aadhaar_back'],
      ]),
      bankAccountNumber: (profileMap['bank_account_number'] ??
              bankMap?['bank_account_number'] ??
              dataMap['bank_account_number'])
          ?.toString(),
      bankName: (profileMap['bank_name'] ??
              bankMap?['bank_name'] ??
              dataMap['bank_name'])
          ?.toString(),
      ifscCode: (profileMap['ifsc_code'] ??
              bankMap?['ifsc_code'] ??
              dataMap['ifsc_code'])
          ?.toString(),
      upiId:
          profileMap['upi_id']?.toString() ?? userPart?['upi_id']?.toString(),
      accessToken: resolvedAccess,
      refreshToken: resolvedRefresh,
      fullName: (profileMap['full_name'] ?? dataMap['full_name'])?.toString(),
      address:
          (profileMap['address'] ?? userPart?['address'] ?? dataMap['address'])
              ?.toString(),
      profilePhoto: firstNonEmptyString([
        profileMap['profile_photo'],
        userPart?['profile_photo'],
        dataMap['profile_photo'],
        json['profile_photo'],
        profileMap['profile_image'],
        userPart?['profile_image'],
        dataMap['profile_image'],
        profileMap['avatar'],
        profileMap['photo'],
      ]),
      partnerLabel:
          (profileMap['partner_label'] ?? dataMap['partner_label'])?.toString(),
      bankAccountDisplay: bankMap?['display_label']?.toString(),
      primaryVehicleId: resolvedPrimaryVehicleId,
      vehicleType: resolvedVehicleType,
      isVerified:
          profileMap['is_verified'] == true || userPart?['is_verified'] == true,
      isOnline: profileMap['is_online'] == true || profileMap['is_online'] == 1,
      lat: profileMap['current_location_lat'] != null
          ? double.tryParse(profileMap['current_location_lat'].toString())
          : (profileMap['lat'] != null
              ? double.tryParse(profileMap['lat'].toString())
              : null),
      lng: profileMap['current_location_lng'] != null
          ? double.tryParse(profileMap['current_location_lng'].toString())
          : (profileMap['lng'] != null
              ? double.tryParse(profileMap['lng'].toString())
              : null),
      rating: double.tryParse(profileMap['rating']?.toString() ?? '0.0') ?? 0.0,
      totalTrips:
          int.tryParse(profileMap['total_trips']?.toString() ?? '0') ?? 0,
      totalReviews:
          int.tryParse(profileMap['total_reviews']?.toString() ?? '0') ?? 0,
      walletBalance: walletMap?['balance'] != null
          ? double.tryParse(walletMap!['balance'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'email': email,
        'mobile': mobile,
        'partner_type': partnerType,
        'verification_status': verificationStatus,
        'driving_licence': drivingLicence,
        'id_proof': idProof,
        'bank_account_number': bankAccountNumber,
        'bank_name': bankName,
        'ifsc_code': ifscCode,
        'is_online': isOnline,
        'lat': lat,
        'lng': lng,
        'rating': rating,
        'total_trips': totalTrips,
      };
}

class DriverDashboardModel {
  final int totalTrips;
  final double totalEarnings;
  final double rating;
  final bool isOnline;
  final int pendingRequests;
  final Map<String, dynamic>? raw;

  DriverDashboardModel({
    this.totalTrips = 0,
    this.totalEarnings = 0.0,
    this.rating = 5.0,
    this.isOnline = false,
    this.pendingRequests = 0,
    this.raw,
  });

  factory DriverDashboardModel.fromJson(Map<String, dynamic> json) {
    return DriverDashboardModel(
      totalTrips: int.tryParse(json['total_trips']?.toString() ?? '0') ??
          int.tryParse(json['completed_trips']?.toString() ?? '0') ??
          0,
      totalEarnings:
          double.tryParse(json['total_earnings']?.toString() ?? '0.0') ??
              double.tryParse(json['earnings']?.toString() ?? '0.0') ??
              0.0,
      rating: double.tryParse(json['rating']?.toString() ?? '5.0') ?? 5.0,
      isOnline: json['is_online'] == true || json['is_online'] == 1,
      pendingRequests:
          int.tryParse(json['pending_requests']?.toString() ?? '0') ??
              int.tryParse(json['pending_count']?.toString() ?? '0') ??
              0,
      raw: json,
    );
  }
}

class DriverDocumentsResponse {
  final dynamic driverId;
  final String verificationStatus;
  final String drivingLicence;
  final String drivingLicenceDocument;
  final String idProof;
  final String panNumber;
  final String panCard;
  final String aadhaarNumber;
  final String aadhaarCard;
  final String aadhaarBack;
  final String rcDocument;
  final String rcBookNumber;
  final List<Map<String, dynamic>> vehiclesDocuments;

  const DriverDocumentsResponse({
    this.driverId,
    this.verificationStatus = 'pending',
    this.drivingLicence = '',
    this.drivingLicenceDocument = '',
    this.idProof = '',
    this.panNumber = '',
    this.panCard = '',
    this.aadhaarNumber = '',
    this.aadhaarCard = '',
    this.aadhaarBack = '',
    this.rcDocument = '',
    this.rcBookNumber = '',
    this.vehiclesDocuments = const [],
  });

  factory DriverDocumentsResponse.fromJson(Map<String, dynamic> json) {
    final rawVehicles = json['vehicles_documents'] ?? json['vehicles'];
    final vehicleDocs = rawVehicles is List
        ? rawVehicles
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : const <Map<String, dynamic>>[];

    final rawDlDoc = (json['driving_licence_document'] ??
            json['driving_license_document'] ??
            json['dl_document'] ??
            json['licence_document'] ??
            json['driving_licence_image'] ??
            '')
        .toString()
        .trim();

    final rawRcDoc = (json['rc_document'] ??
            json['rc_book_document'] ??
            json['rc_document_url'] ??
            json['rc_image'] ??
            (json['vehicle'] is Map ? json['vehicle']['rc_document'] : null) ??
            '')
        .toString()
        .trim();
    final rawRcNumber = (json['rc_book_number'] ??
            (json['vehicle'] is Map
                ? json['vehicle']['rc_book_number']
                : null) ??
            '')
        .toString()
        .trim();

    String cleanField(dynamic value) {
      final s = value?.toString().trim() ?? '';
      return s.toLowerCase() == 'null' ? '' : s;
    }

    return DriverDocumentsResponse(
      driverId: json['driver_id'] ?? json['blackbuck_id'],
      verificationStatus: (json['verification_status'] ??
                  json['approval_status'])
              ?.toString() ??
          'pending',
      drivingLicence: cleanField(json['driving_licence']),
      drivingLicenceDocument: cleanField(rawDlDoc),
      idProof: cleanField(json['id_proof']),
      panNumber: cleanField(json['pan_number']),
      panCard: cleanField(json['pan_card']),
      aadhaarNumber: cleanField(json['aadhaar_number']),
      aadhaarCard: cleanField(json['aadhaar_card']),
      aadhaarBack: cleanField(json['aadhaar_back']),
      rcDocument: cleanField(rawRcDoc),
      rcBookNumber: cleanField(rawRcNumber),
      vehiclesDocuments: vehicleDocs,
    );
  }
}

class DriverBankAccountResponse {
  final dynamic driverId;
  final String accountHolderName;
  final String bankName;
  final String bankAccountNumber;
  final String maskedAccountNumber;
  final String ifscCode;
  final String displayLabel;
  final double walletBalance;
  final double totalEarned;
  final double totalWithdrawn;

  const DriverBankAccountResponse({
    this.driverId,
    this.accountHolderName = '',
    this.bankName = '',
    this.bankAccountNumber = '',
    this.maskedAccountNumber = '',
    this.ifscCode = '',
    this.displayLabel = 'Not added',
    this.walletBalance = 0.0,
    this.totalEarned = 0.0,
    this.totalWithdrawn = 0.0,
  });

  factory DriverBankAccountResponse.fromJson(Map<String, dynamic> json) {
    return DriverBankAccountResponse(
      driverId: json['driver_id'] ?? json['blackbuck_id'],
      accountHolderName: json['account_holder_name']?.toString().trim() ?? '',
      bankName: json['bank_name']?.toString().trim() ?? '',
      bankAccountNumber: json['bank_account_number']?.toString().trim() ?? '',
      maskedAccountNumber:
          json['masked_account_number']?.toString().trim() ?? '',
      ifscCode: json['ifsc_code']?.toString().trim() ?? '',
      displayLabel: json['display_label']?.toString().trim() ?? 'Not added',
      walletBalance:
          double.tryParse(json['wallet_balance']?.toString() ?? '0') ?? 0.0,
      totalEarned:
          double.tryParse(json['total_earned']?.toString() ?? '0') ?? 0.0,
      totalWithdrawn:
          double.tryParse(json['total_withdrawn']?.toString() ?? '0') ?? 0.0,
    );
  }
}

class DriverRatingsResponse {
  final dynamic driverId;
  final double overallRating;
  final int totalReviews;
  final Map<int, int> ratingBreakdown;
  final List<Map<String, dynamic>> reviews;

  const DriverRatingsResponse({
    this.driverId,
    this.overallRating = 0.0,
    this.totalReviews = 0,
    this.ratingBreakdown = const {5: 0, 4: 0, 3: 0, 2: 0, 1: 0},
    this.reviews = const [],
  });

  factory DriverRatingsResponse.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'] ?? json['result'];
    final payload = rawData is Map
        ? <String, dynamic>{...json, ...Map<String, dynamic>.from(rawData)}
        : (rawData is List
            ? <String, dynamic>{...json, 'reviews': rawData}
            : json);
    final counts = <int, int>{5: 0, 4: 0, 3: 0, 2: 0, 1: 0};
    final rawBreakdown = payload['rating_breakdown'] ??
        payload['rating_distribution'] ??
        payload['breakdown'];
    if (rawBreakdown is Map) {
      for (final star in const [5, 4, 3, 2, 1]) {
        final rawCount = rawBreakdown['$star'] ??
            rawBreakdown[star] ??
            rawBreakdown['${star}_star'] ??
            rawBreakdown['${star}_stars'];
        counts[star] = int.tryParse(rawCount?.toString() ?? '0') ?? 0;
      }
    }

    final rawReviews = payload['reviews'] ??
        payload['customer_reviews'] ??
        payload['ratings'] ??
        payload['results'];
    final parsedReviews = rawReviews is List
        ? rawReviews
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : const <Map<String, dynamic>>[];
    double? parseDouble(dynamic value) =>
        double.tryParse(value?.toString() ?? '');
    int? parseInt(dynamic value) => int.tryParse(value?.toString() ?? '');

    final reviewRatings = parsedReviews
        .map((review) =>
            parseDouble(review['rating'] ?? review['score'] ?? review['stars']))
        .whereType<double>()
        .where((rating) => rating >= 1 && rating <= 5)
        .toList();
    final hasSuppliedBreakdown = counts.values.any((count) => count > 0);
    if (!hasSuppliedBreakdown && reviewRatings.isNotEmpty) {
      for (final rating in reviewRatings) {
        final star = rating.round().clamp(1, 5).toInt();
        counts[star] = (counts[star] ?? 0) + 1;
      }
    }

    final suppliedTotal = parseInt(payload['total_reviews'] ??
        payload['total_ratings'] ??
        payload['review_count'] ??
        payload['count']);
    final totalReviews =
        suppliedTotal == null || suppliedTotal < parsedReviews.length
            ? parsedReviews.length
            : suppliedTotal;
    final suppliedRating = parseDouble(payload['overall_rating'] ??
        payload['average_rating'] ??
        payload['avg_rating']);
    final overallRating = (suppliedRating == null ||
            (suppliedRating <= 0 && reviewRatings.isNotEmpty))
        ? (reviewRatings.isEmpty
            ? 0.0
            : reviewRatings.reduce((a, b) => a + b) / reviewRatings.length)
        : suppliedRating;

    return DriverRatingsResponse(
      driverId: payload['driver_id'] ?? payload['partner_id'],
      overallRating: overallRating,
      totalReviews: totalReviews,
      ratingBreakdown: counts,
      reviews: parsedReviews,
    );
  }
}

class EmergencyContactItem {
  final String name;
  final String number;
  final String type;

  const EmergencyContactItem({
    this.name = '',
    this.number = '',
    this.type = '',
  });

  factory EmergencyContactItem.fromJson(Map<String, dynamic> json) {
    return EmergencyContactItem(
      name: json['name']?.toString().trim() ?? '',
      number: json['number']?.toString().trim() ?? '',
      type: json['type']?.toString().trim() ?? '',
    );
  }
}

class DriverSafetySosResponse {
  final dynamic driverId;
  final List<EmergencyContactItem> emergencyContacts;
  final List<String> safetyTips;
  final List<Map<String, dynamic>> recentAlerts;

  const DriverSafetySosResponse({
    this.driverId,
    this.emergencyContacts = const [],
    this.safetyTips = const [],
    this.recentAlerts = const [],
  });

  factory DriverSafetySosResponse.fromJson(Map<String, dynamic> json) {
    final rawContacts = json['emergency_contacts'];
    final contacts = rawContacts is List
        ? rawContacts
            .whereType<Map>()
            .map((e) =>
                EmergencyContactItem.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : const <EmergencyContactItem>[];

    final rawTips = json['safety_tips'];
    final tips = rawTips is List
        ? rawTips
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList()
        : const <String>[];

    final rawAlerts = json['recent_alerts'];
    final alerts = rawAlerts is List
        ? rawAlerts
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : const <Map<String, dynamic>>[];

    return DriverSafetySosResponse(
      driverId: json['driver_id'],
      emergencyContacts: contacts,
      safetyTips: tips,
      recentAlerts: alerts,
    );
  }
}

class SupportFaqItem {
  final int id;
  final String question;
  final String answer;

  const SupportFaqItem({
    this.id = 0,
    this.question = '',
    this.answer = '',
  });

  factory SupportFaqItem.fromJson(Map<String, dynamic> json) {
    return SupportFaqItem(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      question: json['question']?.toString().trim() ?? '',
      answer: json['answer']?.toString().trim() ?? '',
    );
  }
}

class DriverSupportResponse {
  final dynamic driverId;
  final String supportHelpline;
  final String supportEmail;
  final List<SupportFaqItem> faqs;
  final List<Map<String, dynamic>> tickets;

  const DriverSupportResponse({
    this.driverId,
    this.supportHelpline = '',
    this.supportEmail = '',
    this.faqs = const [],
    this.tickets = const [],
  });

  factory DriverSupportResponse.fromJson(Map<String, dynamic> json) {
    final rawFaqs = json['faqs'];
    final parsedFaqs = rawFaqs is List
        ? rawFaqs
            .whereType<Map>()
            .map((e) => SupportFaqItem.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : const <SupportFaqItem>[];

    final rawTickets = json['tickets'];
    final parsedTickets = rawTickets is List
        ? rawTickets
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : const <Map<String, dynamic>>[];

    return DriverSupportResponse(
      driverId: json['driver_id'],
      supportHelpline: json['support_helpline']?.toString().trim() ?? '',
      supportEmail: json['support_email']?.toString().trim() ?? '',
      faqs: parsedFaqs,
      tickets: parsedTickets,
    );
  }
}

class CreateDriverSupportTicketResponse {
  final String message;
  final dynamic ticketId;
  final String category;
  final String subject;
  final String description;
  final String status;
  final Map<String, dynamic> ticket;

  const CreateDriverSupportTicketResponse({
    this.message = '',
    this.ticketId,
    this.category = '',
    this.subject = '',
    this.description = '',
    this.status = 'open',
    this.ticket = const {},
  });

  factory CreateDriverSupportTicketResponse.fromJson(
      Map<String, dynamic> json) {
    final ticketMap = json['ticket'] is Map
        ? Map<String, dynamic>.from(json['ticket'] as Map)
        : <String, dynamic>{};

    return CreateDriverSupportTicketResponse(
      message: json['message']?.toString().trim() ?? '',
      ticketId: ticketMap['id'] ?? json['id'],
      category: ticketMap['category']?.toString() ?? '',
      subject: ticketMap['subject']?.toString() ?? '',
      description: ticketMap['description']?.toString() ?? '',
      status: ticketMap['status']?.toString() ?? 'open',
      ticket: ticketMap,
    );
  }
}

class PrivacyPolicySection {
  final String heading;
  final String body;

  const PrivacyPolicySection({
    this.heading = '',
    this.body = '',
  });

  factory PrivacyPolicySection.fromJson(Map<String, dynamic> json) {
    return PrivacyPolicySection(
      heading: json['heading']?.toString().trim() ?? '',
      body: json['body']?.toString().trim() ?? '',
    );
  }
}

class DriverPrivacyPolicyResponse {
  final String title;
  final String version;
  final String lastUpdated;
  final List<PrivacyPolicySection> sections;
  final String contactEmail;

  const DriverPrivacyPolicyResponse({
    this.title = 'Privacy & Security Policy',
    this.version = '',
    this.lastUpdated = '',
    this.sections = const [],
    this.contactEmail = '',
  });

  factory DriverPrivacyPolicyResponse.fromJson(Map<String, dynamic> json) {
    final rawSections = json['sections'];
    final parsedSections = rawSections is List
        ? rawSections
            .whereType<Map>()
            .map((e) =>
                PrivacyPolicySection.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : const <PrivacyPolicySection>[];

    return DriverPrivacyPolicyResponse(
      title: json['title']?.toString().trim().isNotEmpty == true
          ? json['title'].toString().trim()
          : 'Privacy & Security Policy',
      version: json['version']?.toString().trim() ?? '',
      lastUpdated: json['last_updated']?.toString().trim() ?? '',
      sections: parsedSections,
      contactEmail: json['contact_email']?.toString().trim() ?? '',
    );
  }
}

class DriverLogoutResponse {
  final String message;
  final bool isOnline;
  final dynamic driverId;

  const DriverLogoutResponse({
    this.message = 'Logged out successfully',
    this.isOnline = false,
    this.driverId,
  });

  factory DriverLogoutResponse.fromJson(Map<String, dynamic> json) {
    return DriverLogoutResponse(
      message: json['message']?.toString().trim().isNotEmpty == true
          ? json['message'].toString().trim()
          : 'Logged out successfully',
      isOnline: json['is_online'] == true || json['is_online'] == 1,
      driverId: json['driver_id'],
    );
  }
}
