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
      vehicleType: data['vehicle_type']?.toString() ?? 'auto',
      brand: data['brand']?.toString() ?? '',
      model: data['model']?.toString() ?? '',
      capacity: data['capacity']?.toString() ?? '',
      fuelType: data['fuel_type']?.toString() ?? 'Petrol',
      rcBookNumber: data['rc_book_number']?.toString() ?? data['rc_document']?.toString(),
      rcDocument: data['rc_document']?.toString(),
      insuranceDocument: data['insurance_document']?.toString(),
      fitnessCertificate: data['fitness_certificate']?.toString(),
      permitDocument: data['permit_document']?.toString(),
      pollutionCertificate: data['pollution_certificate']?.toString(),
      status: data['status']?.toString() ?? 'available',
      isVerified: data['is_verified'] == true,
      raw: json,
    );
  }

  factory VehicleApiModel.fromVehicle(Vehicle v, {dynamic driverId}) {
    final parts = v.makeModel.split(' ');
    final brand = parts.isNotEmpty ? parts.first : 'Vehicle';
    final model = parts.length > 1 ? parts.sublist(1).join(' ') : 'Standard';

    final vTypeStr = switch (v.type) {
      VehicleType.bike => 'bike',
      VehicleType.auto => 'auto',
      VehicleType.miniTruck => 'minitruck',
      VehicleType.pickupTruck => 'pickuptruck',
      VehicleType.heavyTruck => 'heavytruck',
      VehicleType.container => 'container',
    };

    return VehicleApiModel(
      id: int.tryParse(v.id) ?? v.id,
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
      _ => VehicleType.auto,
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
        : (brand.isNotEmpty ? brand : (model.isNotEmpty ? model : 'Vehicle'));

    return Vehicle(
      id: id != null ? id.toString() : 'veh_1',
      partnerId: driver != null ? driver.toString() : 'driver',
      type: vType,
      makeModel: make,
      registrationNumber:
          vehicleNumber.isNotEmpty ? vehicleNumber : 'KL 07 CD 5678',
      capacity: capacity.isNotEmpty ? capacity : 'Standard',
      fuelType: fuelType.isNotEmpty ? fuelType : 'Petrol',
      verificationState: vState,
      isActive: isActive,
      rcNumber: rcBookNumber ?? rcDocument ?? vehicleNumber,
      insuranceExpiry: DateTime.now().add(const Duration(days: 365)),
      fitnessExpiry: DateTime.now().add(const Duration(days: 730)),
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
        'status': status,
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
      };
}

class RideVehicleType {
  final int id;
  final int service;
  final String name;
  final String description;
  final String icon;
  final bool isActive;

  const RideVehicleType({
    required this.id,
    required this.service,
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
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      icon: json['icon']?.toString() ?? '',
      isActive: json['is_active'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'service': service,
        'name': name,
        'description': description,
        'icon': icon,
        'is_active': isActive,
      };

  /// Fallback dummy data provided by CoolieDriver API:
  /// Endpoint: GET /api/ride/vehicle-types/
  static const List<RideVehicleType> dummyVehicleTypes = [
    RideVehicleType(
      id: 10,
      service: 8,
      name: 'Bike',
      description: 'Two-wheeler ride',
      icon: 'bike',
      isActive: true,
    ),
    RideVehicleType(
      id: 11,
      service: 8,
      name: 'Auto',
      description: 'Three-wheeler auto rickshaw',
      icon: 'auto',
      isActive: true,
    ),
    RideVehicleType(
      id: 12,
      service: 8,
      name: 'Car',
      description: 'Standard car ride',
      icon: 'car',
      isActive: true,
    ),
    RideVehicleType(
      id: 13,
      service: 8,
      name: 'Premium car',
      description: 'Premium car ride',
      icon: 'premium_car',
      isActive: true,
    ),
    RideVehicleType(
      id: 24,
      service: 8,
      name: 'BMW',
      description: 'VIP RIDE',
      icon: '',
      isActive: true,
    ),
  ];
}

