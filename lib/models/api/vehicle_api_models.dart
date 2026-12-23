import '../vehicle.dart';

/// Vehicle API Model matching CoolieDriver Backend

class VehicleApiModel {
  final dynamic id;
  final dynamic driver;
  final String vehicleNumber;
  final String vehicleType;
  final String brand;
  final String model;
  final String capacity;
  final String fuelType;
  final String? rcBookNumber;
  final String? rcDocument;
  final String? insuranceDocument;
  final String? fitnessCertificate;
  final String? permitDocument;
  final String? pollutionCertificate;
  final DateTime? insuranceExpiry;
  final DateTime? fitnessExpiry;
  final List<int>? rcDocumentBytes;
  final List<int>? insuranceDocumentBytes;
  final List<int>? pollutionCertificateBytes;
  final String status;
  final bool isVerified;
  final String? driverName;
  final String? driverMobile;
  final String? partnerType;
  final String? partnerLabel;
  final String? vehicleTypeDisplay;
  final String? displayName;
  final String? statusDisplay;
  final Map<String, dynamic>? raw;

  VehicleApiModel({
    this.id,
    this.driver,
    required this.vehicleNumber,
    required this.vehicleType,
    required this.brand,
    required this.model,
    required this.capacity,
    required this.fuelType,
    this.rcBookNumber,
    this.rcDocument,
    this.insuranceDocument,
    this.fitnessCertificate,
    this.permitDocument,
    this.pollutionCertificate,
    this.insuranceExpiry,
    this.fitnessExpiry,
    this.rcDocumentBytes,
    this.insuranceDocumentBytes,
    this.pollutionCertificateBytes,
    this.status = 'available',
    this.isVerified = false,
    this.driverName,
    this.driverMobile,
    this.partnerType,
    this.partnerLabel,
    this.vehicleTypeDisplay,
    this.displayName,
    this.statusDisplay,
    this.raw,
  });

  factory VehicleApiModel.fromJson(Map<String, dynamic> json) {
    // Unpack inner 'vehicle' map if response is wrapped
    final data = json.containsKey('vehicle') && json['vehicle'] is Map<String, dynamic>
        ? json['vehicle'] as Map<String, dynamic>
        : json;
    final docsMap = data['documents'] is Map
        ? Map<String, dynamic>.from(data['documents'] as Map)
        : null;
    final rawRcDoc = (data['rc_document'] ?? docsMap?['rc_document'])?.toString();
    final rawInsDoc =
        (data['insurance_document'] ?? docsMap?['insurance_document'])?.toString();
    final rawFitDoc =
        (data['fitness_certificate'] ?? docsMap?['fitness_certificate'])?.toString();
    final rawPermitDoc =
        (data['permit_document'] ?? docsMap?['permit_document'])?.toString();
    final rawPollDoc =
        (data['pollution_certificate'] ?? docsMap?['pollution_certificate'])
            ?.toString();

    final rawDriver = data['driver'] ??
        data['driver_id'] ??
        data['porter_id'] ??
        data['rider_id'];
    final resolvedDriver = rawDriver is Map
        ? (rawDriver['id'] ??
            rawDriver['driver_id'] ??
            rawDriver['porter_id'] ??
            rawDriver['rider_id'])
        : rawDriver;

    final rawMakeModelName = (data['make_model_name'] ??
            data['vehicle_name'] ??
            data['name'])
        ?.toString()
        .trim();
    final rawBrand = data['brand']?.toString().trim() ?? '';
    final rawModel = data['model']?.toString().trim() ?? '';
    String resolvedBrand = rawBrand;
    String resolvedModel = rawModel;
    if (resolvedBrand.isEmpty &&
        resolvedModel.isEmpty &&
        rawMakeModelName != null &&
        rawMakeModelName.isNotEmpty &&
        rawMakeModelName.toLowerCase() != 'null') {
      final parts = rawMakeModelName.split(RegExp(r'\s+'));
      resolvedBrand = parts.first;
      resolvedModel = parts.length > 1 ? parts.sublist(1).join(' ') : '';
    }
    final rawDisplayName = data['display_name']?.toString().trim();
    final resolvedDisplayName = (rawDisplayName != null &&
            rawDisplayName.isNotEmpty &&
            rawDisplayName.toLowerCase() != 'null')
        ? rawDisplayName
        : ((rawMakeModelName != null &&
                rawMakeModelName.isNotEmpty &&
                rawMakeModelName.toLowerCase() != 'null')
            ? rawMakeModelName
            : null);

    return VehicleApiModel(
      id: data['id'] ?? data['vehicle_id'],
      driver: resolvedDriver,
      vehicleNumber: (data['vehicle_number'] ?? data['registration_number'])
              ?.toString() ??
          '',
      vehicleType: data['vehicle_type']?.toString() ?? '',
      brand: data['brand']?.toString() ?? '',
      model: data['model']?.toString() ?? '',
      capacity: data['capacity']?.toString() ?? '',
      fuelType: data['fuel_type']?.toString() ?? '',
      rcBookNumber: (data['rc_book_number'] ?? data['rc_number'])?.toString() ??
          rawRcDoc,
      rcDocument: rawRcDoc,
      insuranceDocument: rawInsDoc,
      fitnessCertificate: rawFitDoc,
      permitDocument: rawPermitDoc,
      pollutionCertificate: rawPollDoc,
      insuranceExpiry: DateTime.tryParse(
        (data['insurance_expiry'] ?? data['insurance_expiry_date'])
                ?.toString() ??
            '',
      ),
      fitnessExpiry: DateTime.tryParse(
        (data['fitness_expiry'] ?? data['fitness_expiry_date'])?.toString() ??
            '',
      ),
      status: data['status']?.toString() ?? '',
      isVerified: data['is_verified'] == true,
      driverName: data['driver_name']?.toString(),
      driverMobile: data['driver_mobile']?.toString(),
      partnerType: data['partner_type']?.toString(),
      partnerLabel: data['partner_label']?.toString(),
      vehicleTypeDisplay: data['vehicle_type_display']?.toString(),
      displayName: resolvedDisplayName,
      statusDisplay: data['status_display']?.toString(),
      raw: data,
    );
  }

  factory VehicleApiModel.fromVehicle(Vehicle v, {dynamic driverId}) {
    final parts = v.makeModel.trim().split(RegExp(r'\s+'));
    final brand = parts.isNotEmpty ? parts.first : '';
    final model = parts.length > 1 ? parts.sublist(1).join(' ') : '';

    final vTypeStr = switch (v.type) {
      VehicleType.bike => 'bike',
      VehicleType.auto => 'auto',
      VehicleType.car => 'car',
      VehicleType.premiumCar => 'premium_car',
      VehicleType.tataAce => 'tata_ace',
      VehicleType.miniTruck => 'minitruck',
      VehicleType.pickupTruck => 'pickuptruck',
      VehicleType.heavyTruck => 'heavytruck',
      VehicleType.container => 'container',
    };

    return VehicleApiModel(
      id: int.tryParse(v.id),
      driver: driverId ?? int.tryParse(v.partnerId) ?? v.partnerId,
      vehicleNumber: v.registrationNumber,
      vehicleType: vTypeStr,
      brand: brand,
      model: model,
      capacity: v.capacity,
      fuelType: v.fuelType,
      rcBookNumber: v.rcNumber,
      rcDocument: v.rcDocument,
      insuranceDocument: v.insuranceDocument,
      pollutionCertificate: v.pollutionCertificate,
      fitnessCertificate: v.fitnessCertificate,
      permitDocument: v.permitDocument,
      insuranceExpiry: v.insuranceExpiry,
      fitnessExpiry: v.fitnessExpiry,
      rcDocumentBytes: v.rcDocumentBytes,
      insuranceDocumentBytes: v.insuranceDocumentBytes,
      pollutionCertificateBytes: v.pollutionCertificateBytes,
      status: v.isActive ? 'available' : 'idle',
    );
  }

  Vehicle toVehicle({bool isActive = true}) {
    final vTypeStr = vehicleType.toLowerCase().trim();
    final vType = switch (vTypeStr) {
      'bike' || 'motorcycle' || 'scooter' || 'bike_delivery' || 'bike delivery' =>
        VehicleType.bike,
      'auto' || 'rickshaw' || '3wheeler' => VehicleType.auto,
      'premium_car' ||
      'premium car' ||
      'car_premium' ||
      'luxury_car' ||
      'luxury car' ||
      'suv' =>
        VehicleType.premiumCar,
      'car' || 'car_sedan' || 'sedan' || 'hatchback' || 'cab' =>
        VehicleType.car,
      'tata_ace' || 'tata ace' || 'ace' => VehicleType.tataAce,
      'minitruck' ||
      'mini_truck' ||
      'mini truck' ||
      'small_truck' ||
      'small truck' =>
        VehicleType.miniTruck,
      'pickuptruck' ||
      'pickup_truck' ||
      'pickup truck' ||
      'pickup' ||
      'medium_truck' ||
      'medium truck' ||
      'bolero' =>
        VehicleType.pickupTruck,
      'heavytruck' ||
      'heavy_truck' ||
      'heavy truck' ||
      'large_truck' ||
      'large truck' ||
      'trailer' ||
      'truck' ||
      'heavy' =>
        VehicleType.heavyTruck,
      'container' => VehicleType.container,
      _ => VehicleType.miniTruck,
    };

    final vState = switch (status.toLowerCase()) {
      'verified' || 'approved' || 'active' || 'available' =>
        VehicleVerificationState.verified,
      'rejected' => VehicleVerificationState.rejected,
      'expired' => VehicleVerificationState.expired,
      _ => VehicleVerificationState.pending,
    };

    final make = brand.isNotEmpty && model.isNotEmpty
        ? '$brand $model'
        : (brand.isNotEmpty ? brand : model);

    return Vehicle(
      id: id?.toString() ?? '',
      partnerId: driver?.toString() ?? '',
      type: vType,
      makeModel: make,
      registrationNumber: vehicleNumber,
      capacity: capacity,
      fuelType: fuelType,
      verificationState: vState,
      isActive: isActive,
      rcNumber: (rcBookNumber != null && rcBookNumber!.trim().isNotEmpty)
          ? rcBookNumber!
          : ((rcDocument != null && rcDocument!.trim().isNotEmpty)
              ? rcDocument!
              : vehicleNumber),
      insuranceExpiry: insuranceExpiry,
      fitnessExpiry: fitnessExpiry,
      imageUrl: null,
      rcDocument: rcDocument,
      insuranceDocument: insuranceDocument,
      pollutionCertificate: pollutionCertificate,
      fitnessCertificate: fitnessCertificate,
      permitDocument: permitDocument,
      rcDocumentBytes: rcDocumentBytes,
      insuranceDocumentBytes: insuranceDocumentBytes,
      pollutionCertificateBytes: pollutionCertificateBytes,
    );
  }

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        if (driver != null) 'driver': driver,
        'vehicle_number': vehicleNumber,
        'vehicle_type': vehicleType,
        'brand': brand,
        'model': model,
        'capacity': capacity,
        'fuel_type': fuelType,
        if (status.isNotEmpty) 'status': status,
        if (rcBookNumber != null && rcBookNumber!.isNotEmpty)
          'rc_book_number': rcBookNumber,
        if (rcDocument != null && rcDocument!.isNotEmpty)
          'rc_document': rcDocument,
        if (insuranceDocument != null && insuranceDocument!.isNotEmpty)
          'insurance_document': insuranceDocument,
        if (fitnessCertificate != null && fitnessCertificate!.isNotEmpty)
          'fitness_certificate': fitnessCertificate,
        if (permitDocument != null && permitDocument!.isNotEmpty)
          'permit_document': permitDocument,
        if (pollutionCertificate != null && pollutionCertificate!.isNotEmpty)
          'pollution_certificate': pollutionCertificate,
        if (insuranceExpiry != null)
          'insurance_expiry': insuranceExpiry!.toIso8601String(),
        if (fitnessExpiry != null)
          'fitness_expiry': fitnessExpiry!.toIso8601String(),
      };
}

class RideVehicleType {
  final int id;
  final int service;
  final String serviceName;
  final String name;
  final String description;
  final String icon;
  final bool isActive;

  const RideVehicleType({
    required this.id,
    required this.service,
    this.serviceName = '',
    required this.name,
    required this.description,
    required this.icon,
    this.isActive = true,
  });

  factory RideVehicleType.fromJson(Map<String, dynamic> json) {
    return RideVehicleType(
      id: json['id'] is int
          ? json['id']
          : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      service: json['service'] is int
          ? json['service']
          : int.tryParse(json['service']?.toString() ?? '0') ?? 0,
      serviceName: json['service_name']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      icon: json['icon']?.toString() ?? '',
      isActive: json['is_active'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'service': service,
        'service_name': serviceName,
        'name': name,
        'description': description,
        'icon': icon,
        'is_active': isActive,
      };
}
