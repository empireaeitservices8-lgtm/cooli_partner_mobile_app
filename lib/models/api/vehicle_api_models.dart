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
    this.raw,
  });

  factory VehicleApiModel.fromJson(Map<String, dynamic> json) {
    // Unpack inner 'vehicle' map if response is wrapped
    final data = json.containsKey('vehicle') && json['vehicle'] is Map<String, dynamic>
        ? json['vehicle'] as Map<String, dynamic>
        : json;

    return VehicleApiModel(
      id: data['id'],
      driver: data['driver'],
      vehicleNumber: data['vehicle_number']?.toString() ?? '',
      vehicleType: data['vehicle_type']?.toString() ?? '',
      brand: data['brand']?.toString() ?? '',
      model: data['model']?.toString() ?? '',
      capacity: data['capacity']?.toString() ?? '',
      fuelType: data['fuel_type']?.toString() ?? '',
      rcBookNumber: data['rc_book_number']?.toString() ?? data['rc_document']?.toString(),
      rcDocument: data['rc_document']?.toString(),
      insuranceDocument: data['insurance_document']?.toString(),
      fitnessCertificate: data['fitness_certificate']?.toString(),
      permitDocument: data['permit_document']?.toString(),
      pollutionCertificate: data['pollution_certificate']?.toString(),
      insuranceExpiry: DateTime.tryParse(
        (data['insurance_expiry'] ?? data['insurance_expiry_date'])
                ?.toString() ??
            '',
      ),
      fitnessExpiry: DateTime.tryParse(
        (data['fitness_expiry'] ?? data['fitness_expiry_date'])?.toString() ??
            '',
      ),
      status: data['status']?.toString() ?? 'available',
      isVerified: data['is_verified'] == true,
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
    final vTypeStr = vehicleType.toLowerCase();
    final vType = switch (vTypeStr) {
      'bike' || 'motorcycle' || 'scooter' => VehicleType.bike,
      'auto' || 'rickshaw' || '3wheeler' => VehicleType.auto,
      'minitruck' || 'mini_truck' || 'tata_ace' || 'ace' =>
        VehicleType.miniTruck,
      'pickuptruck' || 'pickup' || 'bolero' => VehicleType.pickupTruck,
      'heavytruck' || 'truck' || 'heavy' => VehicleType.heavyTruck,
      'container' => VehicleType.container,
      _ => throw FormatException('Unsupported backend vehicle type: $vehicleType'),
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
      rcNumber: rcBookNumber ?? rcDocument ?? vehicleNumber,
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
