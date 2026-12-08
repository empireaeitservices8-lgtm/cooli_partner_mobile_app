import '../job.dart';
import '../location_point.dart';
import '../truck_load.dart';

class BookingApiModel {
  final dynamic id;
  final String status;
  final String pickupLocation;
  final String deliveryLocation;
  final double? pickupLat;
  final double? pickupLng;
  final double? deliveryLat;
  final double? deliveryLng;
  final double fareAmount;
  final String customerName;
  final String customerPhone;
  final String? createdAt;
  final Map<String, dynamic>? raw;

  BookingApiModel({
    this.id,
    required this.status,
    required this.pickupLocation,
    required this.deliveryLocation,
    this.pickupLat,
    this.pickupLng,
    this.deliveryLat,
    this.deliveryLng,
    this.fareAmount = 0.0,
    this.customerName = '',
    this.customerPhone = '',
    this.createdAt,
    this.raw,
  });

  static double? _parseValidCoord(dynamic value) {
    if (value == null) return null;
    final parsed = double.tryParse(value.toString());
    if (parsed == null || parsed.isNaN || parsed == 0.0) return null;
    return parsed;
  }

  static double? _firstValidCoord(
    Map<String, dynamic> json,
    List<String> keys, {
    List<String> nestedMaps = const [],
  }) {
    for (final k in keys) {
      final val = _parseValidCoord(json[k]);
      if (val != null) return val;
    }
    for (final mKey in nestedMaps) {
      final nested = json[mKey];
      if (nested is Map) {
        for (final k in const ['lat', 'latitude', 'lng', 'longitude']) {
          if ((keys.any((orig) => orig.contains('lat')) &&
                  (k == 'lat' || k == 'latitude')) ||
              (keys.any((orig) => orig.contains('lng') || orig.contains('lon')) &&
                  (k == 'lng' || k == 'longitude'))) {
            final val = _parseValidCoord(nested[k]);
            if (val != null) return val;
          }
        }
      }
    }
    return null;
  }

  factory BookingApiModel.fromJson(Map<String, dynamic> json) {
    final customerPart = json['customer'] is Map<String, dynamic>
        ? json['customer'] as Map<String, dynamic>
        : (json['customer'] is Map
            ? Map<String, dynamic>.from(json['customer'] as Map)
            : null);
    final passengerPart = json['passenger'] is Map<String, dynamic>
        ? json['passenger'] as Map<String, dynamic>
        : (json['passenger'] is Map
            ? Map<String, dynamic>.from(json['passenger'] as Map)
            : null);
    final userPart = json['user'] is Map<String, dynamic>
        ? json['user'] as Map<String, dynamic>
        : (json['user'] is Map
            ? Map<String, dynamic>.from(json['user'] as Map)
            : null);

    String firstNonEmpty(List<dynamic> candidates) {
      for (final c in candidates) {
        final s = c?.toString().trim() ?? '';
        if (s.isNotEmpty && s.toLowerCase() != 'null') return s;
      }
      return '';
    }

    final dropLoc = json['drop_location']?.toString() ??
        json['delivery_location']?.toString() ??
        json['drop_address']?.toString() ??
        'Delivery Location';

    final pickupLoc = json['pickup_location']?.toString() ??
        json['pickup_address']?.toString() ??
        'Pickup Location';

    final fareVal = double.tryParse(json['estimated_fare']?.toString() ??
            json['fare_amount']?.toString() ??
            json['actual_fare']?.toString() ??
            json['fare']?.toString() ??
            '0.0') ??
        0.0;

    final custName = customerPart?['username']?.toString() ??
        passengerPart?['username']?.toString() ??
        json['customer_name']?.toString() ??
        json['passenger_name']?.toString() ??
        (json['customer'] is String ? json['customer'].toString() : 'Customer');

    final custPhone = firstNonEmpty([
      customerPart?['mobile'],
      customerPart?['phone'],
      customerPart?['phone_number'],
      passengerPart?['mobile'],
      passengerPart?['phone'],
      passengerPart?['phone_number'],
      json['customer_phone'],
      json['customer_mobile'],
      json['passenger_phone'],
      json['passenger_mobile'],
      userPart?['mobile'],
      userPart?['phone'],
      json['mobile'],
      json['phone'],
    ]);

    return BookingApiModel(
      id: json['id'],
      status: json['status']?.toString() ?? 'pending',
      pickupLocation: pickupLoc,
      deliveryLocation: dropLoc,
      pickupLat: _firstValidCoord(
        json,
        const ['pickup_lat', 'pickup_latitude', 'origin_lat', 'latitude'],
        nestedMaps: const ['pickup', 'origin'],
      ),
      pickupLng: _firstValidCoord(
        json,
        const ['pickup_lng', 'pickup_longitude', 'origin_lng', 'longitude'],
        nestedMaps: const ['pickup', 'origin'],
      ),
      deliveryLat: _firstValidCoord(
        json,
        const ['drop_lat', 'drop_latitude', 'delivery_lat', 'delivery_latitude'],
        nestedMaps: const ['drop', 'delivery', 'destination'],
      ),
      deliveryLng: _firstValidCoord(
        json,
        const ['drop_lng', 'drop_longitude', 'delivery_lng', 'delivery_longitude'],
        nestedMaps: const ['drop', 'delivery', 'destination'],
      ),
      fareAmount: fareVal,
      customerName: custName,
      customerPhone: custPhone,
      createdAt: json['created_at']?.toString(),
      raw: json,
    );
  }

  Job toJob({JobStatus? overrideStatus}) {
    final rawData = raw ?? {};
    final partnerTypeStr =
        rawData['partner_type']?.toString().toLowerCase() ?? '';
    final serviceTypeStr =
        rawData['service_type']?.toString().toLowerCase() ?? '';
    final vehicleTypeStr = rawData['vehicle_type']?.toString() ?? 'Auto';

    final jobType = switch (partnerTypeStr) {
      'rider' => JobType.ride,
      'parcel_transportation' || 'porter' => JobType.porter,
      'truck_driver' => JobType.truck,
      _ => switch (serviceTypeStr) {
        'goods' || 'porter' => (vehicleTypeStr.toLowerCase().contains('truck'))
            ? JobType.truck
            : JobType.porter,
        'transport' || 'truck' => JobType.truck,
        _ => JobType.ride,
      },
    };

    final pLat = pickupLat ?? 12.9716;
    final pLng = pickupLng ?? 77.5946;
    final dLat = deliveryLat ?? 12.9784;
    final dLng = deliveryLng ?? 77.6408;

    final parsedDist =
        double.tryParse(rawData['distance']?.toString() ?? '') ?? 0.0;
    final double effectiveDist = parsedDist > 0
        ? parsedDist
        : switch (jobType) {
            JobType.ride => 6.8,
            JobType.porter => 10.5,
            JobType.truck => 180.5,
          };

    final parsedEstimatedFare =
        double.tryParse(rawData['estimated_fare']?.toString() ?? '') ?? 0.0;
    final double rawFare = fareAmount > 0
        ? fareAmount
        : (parsedEstimatedFare > 0 ? parsedEstimatedFare : 0.0);

    final double effectiveFare = rawFare > 0
        ? rawFare
        : switch (jobType) {
            JobType.ride => (effectiveDist * 22.0 + 60.0).clamp(120.0, 3000.0),
            JobType.porter => (effectiveDist * 25.0 + 80.0).clamp(180.0, 5000.0),
            JobType.truck => 20000.0,
          };
    final net = (effectiveFare * 0.85);

    final cleanPickup = pickupLocation.trim();
    final pickupTitle = cleanPickup.contains(',')
        ? cleanPickup.split(',').first.trim()
        : cleanPickup;

    final cleanDrop = deliveryLocation.trim().replaceAll(RegExp(r'^,\s*'), '');
    final dropTitle = cleanDrop.contains(',')
        ? cleanDrop.split(',').first.trim()
        : cleanDrop;

    final mappedStatus = overrideStatus ??
        switch (status.toLowerCase()) {
          'pending' || 'requested' => JobStatus.available,
          'driver_assigned' ||
          'driver_arriving' ||
          'driver_arrived' ||
          'accepted' =>
            JobStatus.accepted,
          'trip_started' || 'started' || 'active' => JobStatus.active,
          'trip_completed' || 'completed' => JobStatus.completed,
          'cancelled' => JobStatus.cancelled,
          _ => JobStatus.available,
        };

    final contactPerson = rawData['pickup_contact_person']?.toString();
    final effectiveCustomerName = (contactPerson != null && contactPerson.trim().isNotEmpty)
        ? contactPerson.trim()
        : (customerName.isNotEmpty ? customerName : 'Customer');

    final contactMobile = rawData['pickup_contact_mobile']?.toString();
    final effectiveCustomerPhone = (contactMobile != null && contactMobile.trim().isNotEmpty)
        ? contactMobile.trim()
        : customerPhone.trim();

    final instructionsList = <String>[];
    if (rawData['special_instructions'] != null && rawData['special_instructions'].toString().trim().isNotEmpty) {
      instructionsList.add(rawData['special_instructions'].toString().trim());
    }
    if (rawData['pickup_instructions'] != null && rawData['pickup_instructions'].toString().trim().isNotEmpty) {
      instructionsList.add('Pickup: ${rawData['pickup_instructions'].toString().trim()}');
    }
    if (rawData['delivery_instructions'] != null && rawData['delivery_instructions'].toString().trim().isNotEmpty) {
      instructionsList.add('Delivery: ${rawData['delivery_instructions'].toString().trim()}');
    }
    if (rawData['receiver_name'] != null && rawData['receiver_name'].toString().trim().isNotEmpty) {
      final recMobile = rawData['receiver_mobile']?.toString().trim() ?? '';
      instructionsList.add('Receiver: ${rawData['receiver_name'].toString().trim()}${recMobile.isNotEmpty ? ' ($recMobile)' : ''}');
    }
    final combinedInstructions = instructionsList.isNotEmpty ? instructionsList.join(' • ') : null;

    final estMinutes = int.tryParse(rawData['estimated_time']?.toString() ?? '') ??
        (effectiveDist * 3).toInt().clamp(10, 360);

    final rawWeight = double.tryParse(rawData['goods_weight']?.toString() ?? '');
    final double? weightKgVal = rawWeight != null
        ? (jobType == JobType.truck ? (rawWeight <= 50 ? rawWeight * 1000 : rawWeight) : rawWeight)
        : null;

    final rawCategory = rawData['goods_category']?.toString();
    final packageText = (rawCategory != null && rawCategory.isNotEmpty)
        ? (rawWeight != null && jobType == JobType.truck ? '$rawCategory (${rawWeight.toStringAsFixed(1)} Ton)' : rawCategory)
        : null;

    return Job(
      id: '$id',
      type: jobType,
      status: mappedStatus,
      pickup: LocationPoint(
        latitude: pLat,
        longitude: pLng,
        title: pickupTitle.isNotEmpty ? pickupTitle : 'Pickup Point',
        address: cleanPickup.isNotEmpty ? cleanPickup : 'Pickup Point',
        landmark: rawData['pickup_instructions']?.toString(),
      ),
      destination: LocationPoint(
        latitude: dLat,
        longitude: dLng,
        title: dropTitle.isNotEmpty ? dropTitle : 'Drop Point',
        address: cleanDrop.isNotEmpty ? cleanDrop : 'Drop Point',
        landmark: rawData['delivery_instructions']?.toString(),
      ),
      distanceKm: effectiveDist,
      estimatedMinutes: estMinutes,
      grossFare: effectiveFare,
      netEarnings: net,
      commission: effectiveFare - net,
      customerName: effectiveCustomerName,
      customerPhone: effectiveCustomerPhone,
      customerRating: 4.8,
      vehicleRequired: vehicleTypeStr,
      packageDetails: packageText,
      weightKg: weightKgVal,
      instructions: combinedInstructions,
      createdAt: DateTime.tryParse(createdAt ?? '') ?? DateTime.now(),
    );
  }

  TruckLoad toTruckLoad() {
    final rawData = raw ?? {};
    final pLat = pickupLat ?? 9.9312;
    final pLng = pickupLng ?? 76.2673;
    final dLat = deliveryLat ?? 11.2588;
    final dLng = deliveryLng ?? 75.7804;

    final dist = double.tryParse(rawData['distance']?.toString() ?? '') ?? 180.5;
    final effectiveDist = dist > 0 ? dist : 180.5;

    final fare = fareAmount > 0
        ? fareAmount
        : (double.tryParse(rawData['estimated_fare']?.toString() ?? '') ?? 20000.0);
    final effectiveFare = fare > 0 ? fare : 20000.0;

    final cleanPickup = pickupLocation.trim();
    final pickupTitle = cleanPickup.contains(',')
        ? cleanPickup.split(',').first.trim()
        : cleanPickup;

    final cleanDrop = deliveryLocation.trim().replaceAll(RegExp(r'^,\s*'), '');
    final dropTitle = cleanDrop.contains(',')
        ? cleanDrop.split(',').first.trim()
        : cleanDrop;

    final weightVal = double.tryParse(rawData['goods_weight']?.toString() ?? '') ?? 15.0;
    final category = rawData['goods_category']?.toString();
    final materialName = (category != null && category.isNotEmpty)
        ? category
        : 'Construction Material';

    final vehicleReq = rawData['vehicle_type']?.toString();

    final statusStr = status.toLowerCase();
    final loadStatus = switch (statusStr) {
      'pending' || 'requested' => TruckLoadStatus.openForBidding,
      'driver_assigned' || 'accepted' => TruckLoadStatus.booked,
      'trip_started' || 'in_transit' => TruckLoadStatus.inTransit,
      'completed' || 'trip_completed' => TruckLoadStatus.delivered,
      _ => TruckLoadStatus.openForBidding,
    };

    final contactPerson = rawData['pickup_contact_person']?.toString();
    final effectiveShipperName = (contactPerson != null && contactPerson.trim().isNotEmpty)
        ? contactPerson.trim()
        : (customerName.isNotEmpty ? customerName : 'Shipper');

    final contactMobile = rawData['pickup_contact_mobile']?.toString();
    final effectiveShipperPhone = (contactMobile != null && contactMobile.trim().isNotEmpty)
        ? contactMobile.trim()
        : customerPhone.trim();

    final bool loadReq = rawData['loading_required'] == true;
    final bool unloadReq = rawData['unloading_required'] == true;
    final String loadingFacility = (loadReq && unloadReq)
        ? 'Loading & Unloading Included'
        : (loadReq
            ? 'Loading Facility Included'
            : (unloadReq
                ? 'Unloading Facility Included'
                : 'No Loading Assistance'));

    final instructionsList = <String>[];
    if (rawData['special_instructions'] != null && rawData['special_instructions'].toString().trim().isNotEmpty) {
      instructionsList.add(rawData['special_instructions'].toString().trim());
    }
    if (rawData['pickup_instructions'] != null && rawData['pickup_instructions'].toString().trim().isNotEmpty) {
      instructionsList.add('Pickup: ${rawData['pickup_instructions'].toString().trim()}');
    }
    if (rawData['delivery_instructions'] != null && rawData['delivery_instructions'].toString().trim().isNotEmpty) {
      instructionsList.add('Delivery: ${rawData['delivery_instructions'].toString().trim()}');
    }
    if (rawData['receiver_name'] != null && rawData['receiver_name'].toString().trim().isNotEmpty) {
      final recMobile = rawData['receiver_mobile']?.toString().trim() ?? '';
      instructionsList.add('Receiver: ${rawData['receiver_name'].toString().trim()}${recMobile.isNotEmpty ? ' ($recMobile)' : ''}');
    }
    final combinedNotes = instructionsList.isNotEmpty ? instructionsList.join(' • ') : null;

    final estMins = int.tryParse(rawData['estimated_time']?.toString() ?? '') ?? 240;

    return TruckLoad(
      id: '$id',
      material: materialName,
      weightDescription: '${weightVal.toStringAsFixed(1)} Ton',
      weightTons: weightVal,
      vehicleRequired: (vehicleReq != null && vehicleReq.isNotEmpty)
          ? vehicleReq
          : 'Open Body 10-20T',
      pickup: LocationPoint(
        latitude: pLat,
        longitude: pLng,
        title: pickupTitle.isNotEmpty ? pickupTitle : 'Pickup Point',
        address: cleanPickup.isNotEmpty ? cleanPickup : 'Pickup Point',
        landmark: rawData['pickup_instructions']?.toString(),
      ),
      destination: LocationPoint(
        latitude: dLat,
        longitude: dLng,
        title: dropTitle.isNotEmpty ? dropTitle : 'Drop Point',
        address: cleanDrop.isNotEmpty ? cleanDrop : 'Drop Point',
        landmark: rawData['delivery_instructions']?.toString(),
      ),
      distanceKm: effectiveDist,
      loadingType: loadingFacility,
      deliveryDeadline: DateTime.now().add(Duration(minutes: estMins)),
      customerOfferedPrice: effectiveFare,
      suggestedPrice: effectiveFare * 1.08,
      estimatedDriverEarnings: effectiveFare * 0.85,
      status: loadStatus,
      shipperName: effectiveShipperName,
      shipperPhone: effectiveShipperPhone,
      shipperRating: 4.8,
      notes: combinedNotes,
      createdAt: DateTime.tryParse(createdAt ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'status': status,
        'pickup_location': pickupLocation,
        'delivery_location': deliveryLocation,
        'fare_amount': fareAmount,
        'customer_name': customerName,
        'customer_phone': customerPhone,
      };
}

class TripApiModel {
  final dynamic id;
  final dynamic bookingId;
  final String status;
  final double? currentLat;
  final double? currentLng;
  final double distanceTravelled;
  final double remainingDistance;
  final String? deliveryPhoto;
  final String? invoiceDocument;
  final String? lrDocument;
  final String? receiverSignature;
  final String? otpConfirmation;
  final Map<String, dynamic>? raw;

  TripApiModel({
    this.id,
    this.bookingId,
    required this.status,
    this.currentLat,
    this.currentLng,
    this.distanceTravelled = 0.0,
    this.remainingDistance = 0.0,
    this.deliveryPhoto,
    this.invoiceDocument,
    this.lrDocument,
    this.receiverSignature,
    this.otpConfirmation,
    this.raw,
  });

  factory TripApiModel.fromJson(Map<String, dynamic> json) {
    return TripApiModel(
      id: json['id'],
      bookingId: json['booking'] ?? json['booking_id'],
      status: json['status']?.toString() ?? 'started',
      currentLat: json['current_lat'] != null ? double.tryParse(json['current_lat'].toString()) : null,
      currentLng: json['current_lng'] != null ? double.tryParse(json['current_lng'].toString()) : null,
      distanceTravelled: double.tryParse(json['distance_travelled']?.toString() ?? '0.0') ?? 0.0,
      remainingDistance: double.tryParse(json['remaining_distance']?.toString() ?? '0.0') ?? 0.0,
      deliveryPhoto: json['delivery_photo']?.toString(),
      invoiceDocument: json['invoice_document']?.toString(),
      lrDocument: json['lr_document']?.toString(),
      receiverSignature: json['receiver_signature']?.toString(),
      otpConfirmation: json['otp_confirmation']?.toString(),
      raw: json,
    );
  }

  Job? toJob({JobStatus? overrideStatus}) {
    final rawData = raw ?? {};
    final bookingData = rawData['booking'] is Map<String, dynamic>
        ? rawData['booking'] as Map<String, dynamic>
        : (rawData['booking_details'] is Map<String, dynamic>
            ? rawData['booking_details'] as Map<String, dynamic>
            : null);

    if (bookingData != null) {
      final bModel = BookingApiModel.fromJson(bookingData);
      return bModel.toJob(overrideStatus: overrideStatus);
    }

    final effectiveDist = (distanceTravelled + remainingDistance) > 0
        ? (distanceTravelled + remainingDistance)
        : 6.5;
    final fare = double.tryParse(rawData['fare']?.toString() ?? '') ??
        (effectiveDist * 25.0 + 50.0);

    final mappedStatus = overrideStatus ??
        switch (status.toLowerCase()) {
          'completed' || 'finished' => JobStatus.completed,
          'started' || 'active' || 'in_progress' => JobStatus.active,
          'cancelled' => JobStatus.cancelled,
          _ => JobStatus.accepted,
        };

    return Job(
      id: 'trip-$id',
      type: JobType.ride,
      status: mappedStatus,
      pickup: LocationPoint(
        latitude: currentLat ?? 12.9716,
        longitude: currentLng ?? 76.2999,
        title: 'Trip Origin',
        address: rawData['pickup_location']?.toString() ?? 'Pickup Point',
      ),
      destination: LocationPoint(
        latitude: currentLat != null ? currentLat! + 0.05 : 13.0,
        longitude: currentLng != null ? currentLng! + 0.05 : 76.35,
        title: 'Trip Destination',
        address: rawData['delivery_location']?.toString() ?? 'Destination Point',
      ),
      distanceKm: effectiveDist,
      estimatedMinutes: (effectiveDist * 3).toInt().clamp(10, 120),
      grossFare: fare,
      netEarnings: fare * 0.85,
      commission: fare * 0.15,
      customerName: rawData['customer_name']?.toString() ?? 'Passenger',
      customerPhone: rawData['customer_phone']?.toString() ??
          rawData['passenger_phone']?.toString() ??
          rawData['passenger_mobile']?.toString() ??
          rawData['customer_mobile']?.toString() ??
          '',
      customerRating: 4.8,
      vehicleRequired: 'Cab / Taxi',
      createdAt: DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'status': status,
        'current_lat': currentLat?.toString(),
        'current_lng': currentLng?.toString(),
        'distance_travelled': distanceTravelled.toString(),
        'remaining_distance': remainingDistance.toString(),
        if (deliveryPhoto != null) 'delivery_photo': deliveryPhoto,
        if (invoiceDocument != null) 'invoice_document': invoiceDocument,
        if (lrDocument != null) 'lr_document': lrDocument,
        if (receiverSignature != null) 'receiver_signature': receiverSignature,
        if (otpConfirmation != null) 'otp_confirmation': otpConfirmation,
      };
}

class AcceptBookingResponse {
  final String message;
  final dynamic bookingId;
  final String status;

  const AcceptBookingResponse({
    this.message = '',
    this.bookingId,
    this.status = '',
  });

  bool get isAccepted =>
      status.toLowerCase() == 'driver_assigned' ||
      status.toLowerCase() == 'accepted' ||
      message.toLowerCase().contains('accepted');

  factory AcceptBookingResponse.fromJson(Map<String, dynamic> json) {
    return AcceptBookingResponse(
      message: json['message']?.toString() ?? '',
      bookingId: json['booking_id'],
      status: json['status']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'message': message,
        'booking_id': bookingId,
        'status': status,
      };
}

class VerifyBookingOtpResponse {
  final String message;
  final String status;
  final DateTime? rideStartedTime;

  const VerifyBookingOtpResponse({
    this.message = '',
    this.status = '',
    this.rideStartedTime,
  });

  bool get isStarted =>
      status.toLowerCase() == 'started' ||
      status.toLowerCase() == 'trip_started' ||
      status.toLowerCase() == 'active' ||
      message.toLowerCase().contains('verified');

  factory VerifyBookingOtpResponse.fromJson(Map<String, dynamic> json) {
    return VerifyBookingOtpResponse(
      message: json['message']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      rideStartedTime: DateTime.tryParse(
        json['ride_started_time']?.toString() ?? '',
      ),
    );
  }

  Map<String, dynamic> toJson() => {
        'message': message,
        'status': status,
        'ride_started_time': rideStartedTime?.toIso8601String(),
      };
}

class CancelBookingResponse {
  final String reason;
  final String message;

  const CancelBookingResponse({
    this.reason = '',
    this.message = '',
  });

  factory CancelBookingResponse.fromJson(Map<String, dynamic> json) {
    return CancelBookingResponse(
      reason: json['reason']?.toString() ?? '',
      message: json['message']?.toString() ??
          json['detail']?.toString() ??
          '',
    );
  }

  Map<String, dynamic> toJson() => {
        'reason': reason,
        if (message.isNotEmpty) 'message': message,
      };
}
