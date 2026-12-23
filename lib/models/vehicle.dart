enum VehicleType {
  bike,
  auto,
  car,
  premiumCar,
  tataAce,
  miniTruck, // Mini Truck
  pickupTruck, // Bolero Pickup
  heavyTruck, // 10 Wheeler / 16 Ton
  container,
}

enum VehicleVerificationState {
  verified,
  pending,
  rejected,
  expired,
}

class Vehicle {
  final String id;
  final String partnerId;
  final String? fleetOwnerId;
  final String? assignedDriverName;
  final String? assignedDriverPhone;
  final String? assignedDriverId;
  final String? driverStatus; // e.g. "Active - On Duty", "In Transit", "Available", "Unassigned"
  final VehicleType type;
  final String makeModel; // e.g. "Tata Ace Gold", "Mahindra Bolero Maxi Truck"
  final String registrationNumber; // e.g. "KL 07 AB 1234"
  final String capacity; // e.g. "1.5 Ton", "750 kg"
  final String fuelType; // "Diesel", "EV", "CNG"
  final VehicleVerificationState verificationState;
  final bool isActive;
  final String rcNumber;
  final DateTime? insuranceExpiry;
  final DateTime? fitnessExpiry;
  final String? imageUrl;
  final String? depotImageUrl;
  final List<int>? depotImageBytes;
  final String? rcDocument;
  final String? insuranceDocument;
  final String? pollutionCertificate;
  final String? fitnessCertificate;
  final String? permitDocument;
  final List<int>? rcDocumentBytes;
  final List<int>? insuranceDocumentBytes;
  final List<int>? pollutionCertificateBytes;

  const Vehicle({
    required this.id,
    required this.partnerId,
    this.fleetOwnerId,
    this.assignedDriverName,
    this.assignedDriverPhone,
    this.assignedDriverId,
    this.driverStatus,
    required this.type,
    required this.makeModel,
    required this.registrationNumber,
    required this.capacity,
    required this.fuelType,
    required this.verificationState,
    this.isActive = false,
    required this.rcNumber,
    this.insuranceExpiry,
    this.fitnessExpiry,
    this.imageUrl,
    this.depotImageUrl,
    this.depotImageBytes,
    this.rcDocument,
    this.insuranceDocument,
    this.pollutionCertificate,
    this.fitnessCertificate,
    this.permitDocument,
    this.rcDocumentBytes,
    this.insuranceDocumentBytes,
    this.pollutionCertificateBytes,
  });

  String get typeDisplayName {
    switch (type) {
      case VehicleType.bike:
        return 'Bike / Scooter';
      case VehicleType.auto:
        return '3-Wheeler Cargo Auto';
      case VehicleType.car:
        return 'Car';
      case VehicleType.premiumCar:
        return 'Premium Car';
      case VehicleType.tataAce:
        return 'Tata Ace';
      case VehicleType.miniTruck:
        return 'Mini Truck (Tata Ace)';
      case VehicleType.pickupTruck:
        return 'Pickup (Mahindra Bolero)';
      case VehicleType.heavyTruck:
        return 'Heavy Commercial Truck';
      case VehicleType.container:
        return 'Closed Container Truck';
    }
  }

  Vehicle copyWith({
    String? id,
    String? partnerId,
    String? fleetOwnerId,
    String? assignedDriverName,
    String? assignedDriverPhone,
    String? assignedDriverId,
    String? driverStatus,
    VehicleType? type,
    String? makeModel,
    String? registrationNumber,
    String? capacity,
    String? fuelType,
    VehicleVerificationState? verificationState,
    bool? isActive,
    String? rcNumber,
    DateTime? insuranceExpiry,
    DateTime? fitnessExpiry,
    String? imageUrl,
    String? depotImageUrl,
    List<int>? depotImageBytes,
    String? rcDocument,
    String? insuranceDocument,
    String? pollutionCertificate,
    String? fitnessCertificate,
    String? permitDocument,
    List<int>? rcDocumentBytes,
    List<int>? insuranceDocumentBytes,
    List<int>? pollutionCertificateBytes,
  }) {
    return Vehicle(
      id: id ?? this.id,
      partnerId: partnerId ?? this.partnerId,
      fleetOwnerId: fleetOwnerId ?? this.fleetOwnerId,
      assignedDriverName: assignedDriverName ?? this.assignedDriverName,
      assignedDriverPhone: assignedDriverPhone ?? this.assignedDriverPhone,
      assignedDriverId: assignedDriverId ?? this.assignedDriverId,
      driverStatus: driverStatus ?? this.driverStatus,
      type: type ?? this.type,
      makeModel: makeModel ?? this.makeModel,
      registrationNumber: registrationNumber ?? this.registrationNumber,
      capacity: capacity ?? this.capacity,
      fuelType: fuelType ?? this.fuelType,
      verificationState: verificationState ?? this.verificationState,
      isActive: isActive ?? this.isActive,
      rcNumber: rcNumber ?? this.rcNumber,
      insuranceExpiry: insuranceExpiry ?? this.insuranceExpiry,
      fitnessExpiry: fitnessExpiry ?? this.fitnessExpiry,
      imageUrl: imageUrl ?? this.imageUrl,
      depotImageUrl: depotImageUrl ?? this.depotImageUrl,
      depotImageBytes: depotImageBytes ?? this.depotImageBytes,
      rcDocument: rcDocument ?? this.rcDocument,
      insuranceDocument: insuranceDocument ?? this.insuranceDocument,
      pollutionCertificate: pollutionCertificate ?? this.pollutionCertificate,
      fitnessCertificate: fitnessCertificate ?? this.fitnessCertificate,
      permitDocument: permitDocument ?? this.permitDocument,
      rcDocumentBytes: rcDocumentBytes ?? this.rcDocumentBytes,
      insuranceDocumentBytes: insuranceDocumentBytes ?? this.insuranceDocumentBytes,
      pollutionCertificateBytes: pollutionCertificateBytes ?? this.pollutionCertificateBytes,
    );
  }
}
