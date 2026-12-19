import 'truck_load.dart';

enum BidStatus {
  pendingFleetApproval,
  active,
  counterOfferReceived,
  accepted,
  rejected,
  expired,
}

class Bid {
  final String id;
  final String loadId;
  final String partnerId;
  final String? driverName;
  final String? driverPhone;
  final String? vehicleNumber;
  final String? fleetOwnerId;
  final String? fleetName;
  final String loadTitle;
  final String routeSummary; // e.g. "Kochi → Thrissur (180 km)"
  final double customerOfferedPrice;
  final double yourBidAmount;
  final double? counterOfferAmount;
  final BidStatus status;
  final DateTime submittedAt;
  final DateTime? respondedAt;
  final String? counterNote;
  final String? fleetApprovalNote;
  final String? loadStatus;
  final String? truckType;
  final int? etaHours;
  final String? bidderType;
  final String? rawStatus;
  final TruckLoad? loadDetails;

  const Bid({
    required this.id,
    required this.loadId,
    required this.partnerId,
    this.driverName,
    this.driverPhone,
    this.vehicleNumber,
    this.fleetOwnerId,
    this.fleetName,
    required this.loadTitle,
    required this.routeSummary,
    required this.customerOfferedPrice,
    required this.yourBidAmount,
    this.counterOfferAmount,
    required this.status,
    required this.submittedAt,
    this.respondedAt,
    this.counterNote,
    this.fleetApprovalNote,
    this.loadStatus,
    this.truckType,
    this.etaHours,
    this.bidderType,
    this.rawStatus,
    this.loadDetails,
  });

  Bid copyWith({
    String? id,
    String? loadId,
    String? partnerId,
    String? driverName,
    String? driverPhone,
    String? vehicleNumber,
    String? fleetOwnerId,
    String? fleetName,
    String? loadTitle,
    String? routeSummary,
    double? customerOfferedPrice,
    double? yourBidAmount,
    double? counterOfferAmount,
    BidStatus? status,
    DateTime? submittedAt,
    DateTime? respondedAt,
    String? counterNote,
    String? fleetApprovalNote,
    String? loadStatus,
    String? truckType,
    int? etaHours,
    String? bidderType,
    String? rawStatus,
    TruckLoad? loadDetails,
  }) {
    return Bid(
      id: id ?? this.id,
      loadId: loadId ?? this.loadId,
      partnerId: partnerId ?? this.partnerId,
      driverName: driverName ?? this.driverName,
      driverPhone: driverPhone ?? this.driverPhone,
      vehicleNumber: vehicleNumber ?? this.vehicleNumber,
      fleetOwnerId: fleetOwnerId ?? this.fleetOwnerId,
      fleetName: fleetName ?? this.fleetName,
      loadTitle: loadTitle ?? this.loadTitle,
      routeSummary: routeSummary ?? this.routeSummary,
      customerOfferedPrice: customerOfferedPrice ?? this.customerOfferedPrice,
      yourBidAmount: yourBidAmount ?? this.yourBidAmount,
      counterOfferAmount: counterOfferAmount ?? this.counterOfferAmount,
      status: status ?? this.status,
      submittedAt: submittedAt ?? this.submittedAt,
      respondedAt: respondedAt ?? this.respondedAt,
      counterNote: counterNote ?? this.counterNote,
      fleetApprovalNote: fleetApprovalNote ?? this.fleetApprovalNote,
      loadStatus: loadStatus ?? this.loadStatus,
      truckType: truckType ?? this.truckType,
      etaHours: etaHours ?? this.etaHours,
      bidderType: bidderType ?? this.bidderType,
      rawStatus: rawStatus ?? this.rawStatus,
      loadDetails: loadDetails ?? this.loadDetails,
    );
  }
}
