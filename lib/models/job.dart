import 'location_point.dart';
import 'porter_job.dart';
import 'ride.dart';
import 'truck_load.dart';

enum JobType {
  ride,
  porter,
  truck,
}

enum JobStatus {
  available,
  requested,
  accepted,
  active,
  completed,
  cancelled,
  expired,
}

class Job {
  final String id;
  final JobType type;
  final JobStatus status;
  final LocationPoint pickup;
  final LocationPoint destination;
  final double distanceKm;
  final int estimatedMinutes;
  final double grossFare;
  final double netEarnings;
  final double commission;
  final String customerName;
  final String customerPhone;
  final double customerRating;
  final String vehicleRequired;
  final String? packageDetails; // For Porter / Truck
  final double? weightKg; // For Porter / Truck
  final String? instructions;
  final String? helperRequirement;
  final String? bidId;
  final String? loadCode;
  final String? localBookingId;
  final String? externalBookingId;
  final DateTime createdAt;
  final DateTime? acceptedAt;
  final DateTime? completedAt;

  const Job({
    required this.id,
    required this.type,
    required this.status,
    required this.pickup,
    required this.destination,
    required this.distanceKm,
    required this.estimatedMinutes,
    required this.grossFare,
    required this.netEarnings,
    this.commission = 0.0,
    required this.customerName,
    required this.customerPhone,
    required this.customerRating,
    required this.vehicleRequired,
    this.packageDetails,
    this.weightKg,
    this.instructions,
    this.helperRequirement,
    this.bidId,
    this.loadCode,
    this.localBookingId,
    this.externalBookingId,
    required this.createdAt,
    this.acceptedAt,
    this.completedAt,
  });

  /// All non-empty booking IDs associated with this job (`id`, `localBookingId`, `externalBookingId`).
  Set<String> get allBookingIds {
    final ids = <String>{};
    void addCandidate(String? raw) {
      final clean = raw?.trim() ?? '';
      if (clean.isEmpty || clean.toLowerCase() == 'null') return;
      ids.add(clean);
      final digits = clean.replaceAll(RegExp(r'^[^\d]+'), '');
      if (digits.isNotEmpty) ids.add(digits);
    }

    addCandidate(id);
    addCandidate(localBookingId);
    addCandidate(externalBookingId);
    return ids;
  }

  bool matchesBookingIds(Iterable<dynamic> candidateIds) {
    final ownIds = allBookingIds;
    if (ownIds.isEmpty) return false;
    for (final raw in candidateIds) {
      final clean = raw?.toString().trim() ?? '';
      if (clean.isEmpty || clean.toLowerCase() == 'null') continue;
      if (ownIds.contains(clean)) return true;
      final digits = clean.replaceAll(RegExp(r'^[^\d]+'), '');
      if (digits.isNotEmpty && ownIds.contains(digits)) return true;
    }
    return false;
  }

  /// Unified price displayed on job cards and inside active/details pages.
  double get displayPrice =>
      (type == JobType.truck || type == JobType.ride || type == JobType.porter)
          ? (grossFare > 0 ? grossFare : netEarnings)
          : (netEarnings > 0 ? netEarnings : grossFare);

  String get typeLabel {
    switch (type) {
      case JobType.ride:
        return 'RIDE';
      case JobType.porter:
        return 'PORTER';
      case JobType.truck:
        return 'TRUCK LOAD';
    }
  }

  /// Converts this [Job] into a [Ride] with the exact same displayed price.
  Ride toRide({RideState? overrideState, String partnerId = 'CP30412'}) {
    final mappedState = overrideState ??
        switch (status) {
          JobStatus.available || JobStatus.requested => RideState.accepted,
          JobStatus.accepted => RideState.accepted,
          JobStatus.active => RideState.tripStarted,
          JobStatus.completed => RideState.completed,
          JobStatus.cancelled => RideState.cancelled,
          _ => RideState.accepted,
        };

    final double payout = displayPrice;
    final double total = (grossFare >= payout && grossFare > 0)
        ? grossFare
        : (payout + commission);
    final double effectiveCommission =
        (total - payout).clamp(0.0, double.infinity);
    final double base = (total * 0.4).roundToDouble();
    final double distFare = (total - base).clamp(0.0, double.infinity);

    return Ride(
      id: id,
      partnerId: partnerId,
      passengerName: customerName.isNotEmpty ? customerName : 'Passenger',
      passengerPhone: customerPhone.trim(),
      passengerRating: customerRating,
      otp: '4821',
      pickup: pickup,
      dropoff: destination,
      distanceKm: distanceKm,
      durationMinutes: estimatedMinutes,
      baseFare: base,
      distanceFare: distFare,
      commission: effectiveCommission,
      totalFare: total,
      netEarnings: payout,
      state: mappedState,
      createdAt: createdAt,
      startedAt: acceptedAt,
      endedAt: completedAt,
    );
  }

  /// Converts this [Job] into a [PorterJob] with the exact same displayed price.
  PorterJob toPorterJob({PorterState? overrideState}) {
    final mappedState = overrideState ??
        switch (status) {
          JobStatus.available || JobStatus.requested => PorterState.accepted,
          JobStatus.accepted => PorterState.accepted,
          JobStatus.active => PorterState.deliveryStarted,
          JobStatus.completed => PorterState.completed,
          JobStatus.cancelled => PorterState.cancelled,
          _ => PorterState.accepted,
        };

    String recName = customerName.isNotEmpty ? customerName : 'Receiver';
    String recPhone = customerPhone.trim();

    if (instructions != null && instructions!.contains('Receiver:')) {
      final recMatch =
          RegExp(r'Receiver:\s*([^•(]+)(?:\(([^)]+)\))?').firstMatch(instructions!);
      if (recMatch != null) {
        final parsedName = recMatch.group(1)?.trim();
        final parsedPhone = recMatch.group(2)?.trim();
        if (parsedName != null && parsedName.isNotEmpty) {
          recName = parsedName;
        }
        if (parsedPhone != null && parsedPhone.isNotEmpty) {
          recPhone = parsedPhone;
        }
      }
    }

    int pkgCount = 1;
    if (packageDetails != null) {
      final countMatch =
          RegExp(r'(\d+)\s*(?:Box|Boxes|Package|Packages|Carton|Cartons|Item|Items|Bag|Bags)',
                  caseSensitive: false)
              .firstMatch(packageDetails!);
      if (countMatch != null) {
        pkgCount = int.tryParse(countMatch.group(1) ?? '1') ?? 1;
      }
    }

    final payout = displayPrice;
    final total = grossFare > 0 ? grossFare : payout;

    return PorterJob(
      id: id,
      goodsType: (packageDetails != null && packageDetails!.trim().isNotEmpty)
          ? packageDetails!.trim()
          : 'Parcel & Goods',
      weightKg: weightKg ?? 0.0,
      packageCount: pkgCount,
      senderName: customerName.isNotEmpty ? customerName : 'Sender',
      senderPhone: customerPhone.trim(),
      receiverName: recName,
      receiverPhone: recPhone,
      pickup: pickup,
      dropoff: destination,
      distanceKm: distanceKm,
      estimatedMinutes: estimatedMinutes,
      totalFare: total,
      netEarnings: payout,
      securityPin: '7392',
      state: mappedState,
      loadingHelpRequired: helperRequirement,
      createdAt: createdAt,
    );
  }

  /// Converts this [Job] into a [TruckLoad] with the exact same displayed price.
  TruckLoad toTruckLoad({TruckLoadStatus? overrideStatus}) {
    final mappedStatus = overrideStatus ??
        switch (status) {
          JobStatus.available || JobStatus.requested =>
            TruckLoadStatus.openForBidding,
          JobStatus.accepted => TruckLoadStatus.booked,
          JobStatus.active => TruckLoadStatus.inTransit,
          JobStatus.completed => TruckLoadStatus.delivered,
          _ => TruckLoadStatus.openForBidding,
        };

    final double tons = weightKg != null
        ? (weightKg! >= 100 ? weightKg! / 1000.0 : weightKg!)
        : 15.0;

    final rawMaterial = (packageDetails != null && packageDetails!.trim().isNotEmpty)
        ? packageDetails!
            .replaceAll(RegExp(r'\s*\([\d.]+\s*Ton[s]?\)', caseSensitive: false), '')
            .trim()
        : 'Commercial Freight';

    final offeredPrice = displayPrice;

    return TruckLoad(
      id: id,
      material: rawMaterial.isNotEmpty ? rawMaterial : 'Commercial Freight',
      weightDescription: '${tons.toStringAsFixed(1)} Ton',
      weightTons: tons,
      vehicleRequired:
          vehicleRequired.isNotEmpty ? vehicleRequired : 'Open Body 10-20T',
      pickup: pickup,
      destination: destination,
      distanceKm: distanceKm,
      loadingType: 'Shipper / Standard Loading',
      deliveryDeadline: DateTime.now()
          .add(Duration(minutes: estimatedMinutes > 0 ? estimatedMinutes : 240)),
      customerOfferedPrice: offeredPrice,
      suggestedPrice: offeredPrice * 1.08,
      estimatedDriverEarnings: netEarnings > 0 ? netEarnings : offeredPrice * 0.85,
      status: mappedStatus,
      shipperName: customerName.isNotEmpty ? customerName : 'Shipper',
      shipperPhone: customerPhone.trim(),
      shipperRating: customerRating,
      notes: instructions,
      createdAt: createdAt,
    );
  }

  Job copyWith({
    String? id,
    JobType? type,
    JobStatus? status,
    LocationPoint? pickup,
    LocationPoint? destination,
    double? distanceKm,
    int? estimatedMinutes,
    double? grossFare,
    double? netEarnings,
    double? commission,
    String? customerName,
    String? customerPhone,
    double? customerRating,
    String? vehicleRequired,
    String? packageDetails,
    double? weightKg,
    String? instructions,
    String? helperRequirement,
    String? bidId,
    String? loadCode,
    String? localBookingId,
    String? externalBookingId,
    DateTime? createdAt,
    DateTime? acceptedAt,
    DateTime? completedAt,
  }) {
    return Job(
      id: id ?? this.id,
      type: type ?? this.type,
      status: status ?? this.status,
      pickup: pickup ?? this.pickup,
      destination: destination ?? this.destination,
      distanceKm: distanceKm ?? this.distanceKm,
      estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
      grossFare: grossFare ?? this.grossFare,
      netEarnings: netEarnings ?? this.netEarnings,
      commission: commission ?? this.commission,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      customerRating: customerRating ?? this.customerRating,
      vehicleRequired: vehicleRequired ?? this.vehicleRequired,
      packageDetails: packageDetails ?? this.packageDetails,
      weightKg: weightKg ?? this.weightKg,
      instructions: instructions ?? this.instructions,
      helperRequirement: helperRequirement ?? this.helperRequirement,
      bidId: bidId ?? this.bidId,
      loadCode: loadCode ?? this.loadCode,
      localBookingId: localBookingId ?? this.localBookingId,
      externalBookingId: externalBookingId ?? this.externalBookingId,
      createdAt: createdAt ?? this.createdAt,
      acceptedAt: acceptedAt ?? this.acceptedAt,
      completedAt: completedAt ?? this.completedAt,
    );
  }
}
