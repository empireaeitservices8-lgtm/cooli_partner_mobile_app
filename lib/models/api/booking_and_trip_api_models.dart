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

  static Map<String, dynamic>? _asStringMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return null;
  }

  static String extractPhoneFromJson(Map<String, dynamic> json) {
    final customerPart =
        _asStringMap(json['customer'] ?? json['customer_details']);
    final passengerPart =
        _asStringMap(json['passenger'] ?? json['passenger_details']);
    final userPart = _asStringMap(json['user']);

    final candidates = [
      customerPart?['mobile'],
      customerPart?['mobile_number'],
      customerPart?['phone'],
      customerPart?['phone_number'],
      customerPart?['contact_number'],
      passengerPart?['mobile'],
      passengerPart?['mobile_number'],
      passengerPart?['phone'],
      passengerPart?['phone_number'],
      passengerPart?['contact_number'],
      json['customer_phone'],
      json['customer_mobile'],
      json['customer_mobile_number'],
      json['customer_contact'],
      json['passenger_phone'],
      json['passenger_mobile'],
      json['pickup_contact_mobile'],
      json['contact_number'],
      userPart?['mobile'],
      userPart?['phone'],
      json['mobile'],
      json['phone'],
      json['phone_number'],
    ];

    for (final c in candidates) {
      final s = c?.toString().trim() ?? '';
      if (s.isNotEmpty && s.toLowerCase() != 'null') return s;
    }
    return '';
  }

  static double? firstPositiveDouble(
    Map<String, dynamic> map,
    List<String> keys,
  ) {
    for (final key in keys) {
      final rawVal = map[key];
      if (rawVal == null) continue;
      final parsed = double.tryParse(rawVal.toString().trim());
      if (parsed != null && parsed > 0) return parsed;
    }
    return null;
  }

  static double? firstNonNegativeDouble(
    Map<String, dynamic> map,
    List<String> keys,
  ) {
    for (final key in keys) {
      final rawVal = map[key];
      if (rawVal == null) continue;
      final parsed = double.tryParse(rawVal.toString().trim());
      if (parsed != null && parsed >= 0) return parsed;
    }
    return null;
  }

  factory BookingApiModel.fromJson(Map<String, dynamic> json) {
    final effectiveJson =
        (json['id'] == null && (json['booking'] is Map || json['data'] is Map))
            ? (_asStringMap(json['booking'] ?? json['data']) ?? json)
            : json;

    final customerPart = _asStringMap(
        effectiveJson['customer'] ?? effectiveJson['customer_details']);
    final passengerPart = _asStringMap(
        effectiveJson['passenger'] ?? effectiveJson['passenger_details']);

    final dropLoc = effectiveJson['drop_location']?.toString() ??
        effectiveJson['delivery_location']?.toString() ??
        effectiveJson['drop_address']?.toString() ??
        'Delivery Location';

    final pickupLoc = effectiveJson['pickup_location']?.toString() ??
        effectiveJson['pickup_address']?.toString() ??
        'Pickup Location';

    final fareVal = firstPositiveDouble(effectiveJson, const [
          'final_fare',
          'actual_fare',
          'total_amount',
          'total_fare',
          'fare_amount',
          'fare',
          'amount',
          'estimated_fare',
          'expected_fare_min',
          'expected_fare_max',
        ]) ??
        firstPositiveDouble(json, const [
          'final_fare',
          'actual_fare',
          'total_amount',
          'total_fare',
          'fare_amount',
          'fare',
          'amount',
          'estimated_fare',
          'expected_fare_min',
          'expected_fare_max',
        ]) ??
        0.0;

    final custName = customerPart?['username']?.toString() ??
        passengerPart?['username']?.toString() ??
        effectiveJson['customer_name']?.toString() ??
        effectiveJson['passenger_name']?.toString() ??
        (effectiveJson['customer'] is String
            ? effectiveJson['customer'].toString()
            : 'Customer');

    final custPhone = extractPhoneFromJson(effectiveJson);
    final pickupSenderPart = _asStringMap(effectiveJson['pickup_sender']);
    final effectivePhone = custPhone.isNotEmpty
        ? custPhone
        : (pickupSenderPart?['mobile']?.toString().trim() ?? '');

    return BookingApiModel(
      id: effectiveJson['id'] ?? effectiveJson['booking_id'] ?? json['booking_id'],
      status: effectiveJson['status']?.toString() ??
          json['status']?.toString() ??
          'pending',
      pickupLocation: pickupLoc,
      deliveryLocation: dropLoc,
      pickupLat: _firstValidCoord(
        effectiveJson,
        const ['pickup_lat', 'pickup_latitude', 'origin_lat', 'latitude'],
        nestedMaps: const ['pickup', 'origin'],
      ),
      pickupLng: _firstValidCoord(
        effectiveJson,
        const ['pickup_lng', 'pickup_longitude', 'origin_lng', 'longitude'],
        nestedMaps: const ['pickup', 'origin'],
      ),
      deliveryLat: _firstValidCoord(
        effectiveJson,
        const ['drop_lat', 'drop_latitude', 'delivery_lat', 'delivery_latitude'],
        nestedMaps: const ['drop', 'delivery', 'destination'],
      ),
      deliveryLng: _firstValidCoord(
        effectiveJson,
        const ['drop_lng', 'drop_longitude', 'delivery_lng', 'delivery_longitude'],
        nestedMaps: const ['drop', 'delivery', 'destination'],
      ),
      fareAmount: fareVal,
      customerName: custName,
      customerPhone: effectivePhone,
      createdAt: effectiveJson['created_at']?.toString(),
      raw: {
        ...json,
        ...effectiveJson,
      },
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
      'truck_driver' || 'fleet_owner' => JobType.truck,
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

    final parsedActualFare = firstPositiveDouble(rawData, const [
          'final_fare',
          'actual_fare',
          'total_amount',
          'total_fare',
          'fare_amount',
          'fare',
          'amount',
          'estimated_fare',
        ]) ??
        0.0;
    final double rawFare = fareAmount > 0 ? fareAmount : parsedActualFare;

    final double effectiveFare = rawFare > 0
        ? rawFare
        : switch (jobType) {
            JobType.ride => (effectiveDist * 22.0 + 60.0).clamp(120.0, 3000.0),
            JobType.porter => (effectiveDist * 25.0 + 80.0).clamp(180.0, 5000.0),
            JobType.truck => 20000.0,
          };
    final rawCommission = firstNonNegativeDouble(rawData, const [
      'commission',
      'platform_commission',
      'platform_fee',
      'admin_commission',
    ]);
    final rawNet = firstNonNegativeDouble(rawData, const [
      'net_earnings',
      'driver_earnings',
      'partner_payout',
      'partner_earnings',
      'payout_amount',
      'net_amount',
    ]);
    final net = rawNet ??
        (rawCommission != null
            ? (effectiveFare - rawCommission).clamp(0.0, double.infinity)
            : ((jobType == JobType.ride || jobType == JobType.porter)
                ? effectiveFare
                : effectiveFare * 0.85));
    final effectiveCommission = rawCommission ??
        (effectiveFare - net).clamp(0.0, double.infinity);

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

    final pickupSenderPart = _asStringMap(rawData['pickup_sender']);
    final dropReceiverPart = _asStringMap(rawData['drop_receiver']);

    final rawContactPerson = rawData['pickup_contact_person']?.toString().trim();
    final contactPerson = (rawContactPerson != null && rawContactPerson.isNotEmpty)
        ? rawContactPerson
        : pickupSenderPart?['name']?.toString();
    final effectiveCustomerName = (contactPerson != null && contactPerson.trim().isNotEmpty)
        ? contactPerson.trim()
        : (customerName.isNotEmpty ? customerName : 'Customer');

    final rawContactMobile = rawData['pickup_contact_mobile']?.toString().trim();
    final contactMobile = (rawContactMobile != null &&
            rawContactMobile.isNotEmpty &&
            rawContactMobile.toLowerCase() != 'null')
        ? rawContactMobile
        : pickupSenderPart?['mobile']?.toString().trim();
    final effectiveCustomerPhone = (contactMobile != null &&
            contactMobile.isNotEmpty &&
            contactMobile.toLowerCase() != 'null')
        ? contactMobile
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
    final rawRecName = rawData['receiver_name']?.toString().trim();
    final recNameRaw = (rawRecName != null && rawRecName.isNotEmpty)
        ? rawRecName
        : dropReceiverPart?['name']?.toString().trim();
    if (recNameRaw != null && recNameRaw.isNotEmpty) {
      final rawRecMobile = rawData['receiver_mobile']?.toString().trim();
      final recMobile = (rawRecMobile != null &&
              rawRecMobile.isNotEmpty &&
              rawRecMobile.toLowerCase() != 'null')
          ? rawRecMobile
          : (dropReceiverPart?['mobile']?.toString().trim() ?? '');
      instructionsList.add('Receiver: $recNameRaw${recMobile.isNotEmpty ? ' ($recMobile)' : ''}');
    }
    final combinedInstructions = instructionsList.isNotEmpty ? instructionsList.join(' • ') : null;

    final estMinutes = int.tryParse(rawData['estimated_time']?.toString() ?? '') ??
        (effectiveDist * 3).toInt().clamp(10, 360);

    final rawWeight = double.tryParse(
        (rawData['goods_weight'] ?? rawData['load_weight'])?.toString() ?? '');
    final double? weightKgVal = rawWeight != null
        ? (jobType == JobType.truck ? (rawWeight <= 50 ? rawWeight * 1000 : rawWeight) : rawWeight)
        : null;

    final rawCategory = (rawData['goods_category'] ??
            rawData['material_type_display'] ??
            rawData['material_type'])
        ?.toString();
    final packageText = (rawCategory != null && rawCategory.isNotEmpty)
        ? (rawWeight != null && jobType == JobType.truck ? '$rawCategory (${rawWeight.toStringAsFixed(1)} Ton)' : rawCategory)
        : null;

    final rawBidRef = rawData['bid_id'] ??
        rawData['accepted_bid_id'] ??
        (rawData['bid'] is Map
            ? (rawData['bid'] as Map)['bid_id'] ?? (rawData['bid'] as Map)['id']
            : rawData['bid']);
    final parsedBidId = rawBidRef?.toString().trim();
    final rawLoadCode =
        (rawData['load_code'] ?? rawData['load_id'])?.toString().trim();
    final fallbackLoadCode = rawData['special_instructions']?.toString().trim();
    final resolvedLoadCode = (rawLoadCode != null &&
            rawLoadCode.isNotEmpty &&
            rawLoadCode.toLowerCase() != 'null')
        ? rawLoadCode
        : (fallbackLoadCode != null && fallbackLoadCode.startsWith('LOAD-')
            ? fallbackLoadCode
            : null);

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
      commission: effectiveCommission,
      customerName: effectiveCustomerName,
      customerPhone: effectiveCustomerPhone,
      customerRating: 4.8,
      vehicleRequired: vehicleTypeStr,
      packageDetails: packageText,
      weightKg: weightKgVal,
      instructions: combinedInstructions,
      helperRequirement: extractHelperRequirement(rawData),
      bidId: (parsedBidId != null &&
              parsedBidId.isNotEmpty &&
              parsedBidId.toLowerCase() != 'null')
          ? parsedBidId
          : null,
      loadCode: resolvedLoadCode,
      localBookingId: _cleanOptionalId(
        rawData['local_booking_id'] ?? rawData['local_id'],
      ),
      externalBookingId: _cleanOptionalId(
        rawData['external_booking_id'] ?? rawData['booking_id'],
      ),
      createdAt: DateTime.tryParse(createdAt ?? '') ?? DateTime.now(),
    );
  }

  static String? extractHelperRequirement(Map<String, dynamic> rawData) {
    bool isTruthy(dynamic v) =>
        v == true || v?.toString().trim().toLowerCase() == 'true';

    final bookingPart = _asStringMap(rawData['booking']);
    final loadingBool = isTruthy(rawData['loading_required']) ||
        isTruthy(bookingPart?['loading_required']) ||
        isTruthy(rawData['loading_helper']) ||
        isTruthy(rawData['needs_loading']) ||
        isTruthy(rawData['loading']) ||
        isTruthy(rawData['is_loading_helper']);
    final unloadingBool = isTruthy(rawData['unloading_required']) ||
        isTruthy(bookingPart?['unloading_required']) ||
        isTruthy(rawData['unloading_helper']) ||
        isTruthy(rawData['needs_unloading']) ||
        isTruthy(rawData['unloading']) ||
        isTruthy(rawData['is_unloading_helper']);

    if (loadingBool && unloadingBool) return 'Loading & Unloading';
    if (loadingBool) return 'Loading';
    if (unloadingBool) return 'Unloading';

    for (final key in const [
      'helper_requirement_display',
      'helper_display',
      'helper_requirement',
      'helper_required',
      'helper_type',
      'helper_needed',
      'helper_service',
      'loading_unloading',
      'loading_help',
      'helper',
    ]) {
      final rawVal = rawData[key];
      if (rawVal == null) continue;
      if (rawVal is bool) {
        if (rawVal) return 'Loading & Unloading';
        continue;
      }
      final str = rawVal.toString().trim();
      final lower = str.toLowerCase();
      if (str.isEmpty ||
          lower == 'null' ||
          lower == 'none' ||
          lower == 'no' ||
          lower == 'false' ||
          lower == 'no helper' ||
          lower == 'no helper required' ||
          lower == 'not required') {
        return null;
      }
      if (lower == 'both' ||
          lower.contains('loading_and_unloading') ||
          lower.contains('loading & unloading') ||
          (RegExp(r'\bloading\b').hasMatch(lower) &&
              RegExp(r'\bunloading\b').hasMatch(lower))) {
        return 'Loading & Unloading';
      }
      if (lower == 'loading' || lower == 'loading_only') {
        return 'Loading';
      }
      if (lower == 'unloading' || lower == 'unloading_only') {
        return 'Unloading';
      }
      if (lower == 'true' || lower == 'yes') {
        return 'Loading & Unloading';
      }
      return str;
    }
    return null;
  }

  static String? _cleanOptionalId(dynamic raw) {
    final s = raw?.toString().trim() ?? '';
    return (s.isNotEmpty && s.toLowerCase() != 'null') ? s : null;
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

    final contactMobile = rawData['pickup_contact_mobile']?.toString().trim();
    final effectiveShipperPhone = (contactMobile != null &&
            contactMobile.isNotEmpty &&
            contactMobile.toLowerCase() != 'null')
        ? contactMobile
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
      netEarnings: fare,
      commission: 0.0,
      customerName: rawData['customer_name']?.toString() ?? 'Passenger',
      customerPhone: BookingApiModel.extractPhoneFromJson(rawData),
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
  final dynamic localBookingId;
  final dynamic externalBookingId;
  final String status;
  final BookingApiModel? booking;
  final Map<String, dynamic>? raw;

  const AcceptBookingResponse({
    this.message = '',
    this.bookingId,
    this.localBookingId,
    this.externalBookingId,
    this.status = '',
    this.booking,
    this.raw,
  });

  bool get isAccepted =>
      status.toLowerCase() == 'driver_assigned' ||
      status.toLowerCase() == 'accepted' ||
      message.toLowerCase().contains('accepted');

  factory AcceptBookingResponse.fromJson(Map<String, dynamic> json) {
    final bookingMap = BookingApiModel._asStringMap(json['booking']);
    BookingApiModel? parsedBooking;
    if (bookingMap != null) {
      final merged = <String, dynamic>{...json};
      bookingMap.forEach((key, value) {
        if (value != null) {
          merged[key] = value;
        }
      });
      parsedBooking = BookingApiModel.fromJson(merged);
    } else if (json['pickup_location'] != null ||
        json['drop_location'] != null) {
      parsedBooking = BookingApiModel.fromJson(json);
    }

    return AcceptBookingResponse(
      message: json['message']?.toString() ?? '',
      bookingId: json['booking_id'] ?? bookingMap?['id'],
      localBookingId: json['local_booking_id'] ?? bookingMap?['local_id'],
      externalBookingId:
          json['external_booking_id'] ?? bookingMap?['external_booking_id'],
      status: json['status']?.toString() ??
          bookingMap?['status']?.toString() ??
          '',
      booking: parsedBooking,
      raw: json,
    );
  }

  Map<String, dynamic> toJson() => {
        'message': message,
        'booking_id': bookingId,
        if (localBookingId != null) 'local_booking_id': localBookingId,
        if (externalBookingId != null) 'external_booking_id': externalBookingId,
        'status': status,
        if (booking != null) 'booking': booking!.raw,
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

class PaymentQrModel {
  final dynamic bookingId;
  final dynamic localBookingId;
  final String referenceId;
  final dynamic driverId;
  final String driverName;
  final String driverMobile;
  final double amount;
  final String amountStr;
  final String currency;
  final String paymentStatus;
  final bool isPaid;
  final String upiId;
  final String upiUri;
  final String cooliQrData;
  final String qrData;
  final Map<String, dynamic>? qrPayload;
  final List<String> acceptedMethods;

  const PaymentQrModel({
    this.bookingId,
    this.localBookingId,
    this.referenceId = '',
    this.driverId,
    this.driverName = '',
    this.driverMobile = '',
    this.amount = 0.0,
    this.amountStr = '',
    this.currency = 'INR',
    this.paymentStatus = 'pending',
    this.isPaid = false,
    this.upiId = '',
    this.upiUri = '',
    this.cooliQrData = '',
    this.qrData = '',
    this.qrPayload,
    this.acceptedMethods = const [],
  });

  String get effectiveQrContent => qrData.isNotEmpty
      ? qrData
      : (upiUri.isNotEmpty ? upiUri : cooliQrData);

  factory PaymentQrModel.fromJson(Map<String, dynamic> json) {
    return PaymentQrModel(
      bookingId: json['booking_id'],
      localBookingId: json['local_booking_id'],
      referenceId: json['reference_id']?.toString() ?? '',
      driverId: json['driver_id'],
      driverName: json['driver_name']?.toString() ?? '',
      driverMobile: json['driver_mobile']?.toString() ?? '',
      amount: double.tryParse(json['amount']?.toString() ?? '0') ?? 0.0,
      amountStr: json['amount_str']?.toString() ?? '',
      currency: json['currency']?.toString() ?? 'INR',
      paymentStatus: json['payment_status']?.toString() ?? 'pending',
      isPaid: json['is_paid'] == true,
      upiId: json['upi_id']?.toString() ?? '',
      upiUri: json['upi_uri']?.toString() ?? '',
      cooliQrData: json['cooli_qr_data']?.toString() ?? '',
      qrData: json['qr_data']?.toString() ?? '',
      qrPayload: BookingApiModel._asStringMap(json['qr_payload']),
      acceptedMethods: json['accepted_methods'] is List
          ? (json['accepted_methods'] as List)
              .map((e) => e.toString())
              .toList()
          : const [],
    );
  }
}

class CompleteBookingResponse {
  final String message;
  final dynamic bookingId;
  final dynamic localBookingId;
  final dynamic externalBookingId;
  final String status;
  final String customerStatus;
  final String statusDisplay;
  final double finalAmount;
  final double estimatedFare;
  final double actualFare;
  final double commission;
  final double netEarnings;
  final double? walletBalance;
  final String paymentStatus;
  final String currency;
  final PaymentQrModel? paymentQr;
  final DateTime? rideCompletedTime;
  final Map<String, dynamic> raw;

  const CompleteBookingResponse({
    this.message = '',
    this.bookingId,
    this.localBookingId,
    this.externalBookingId,
    this.status = '',
    this.customerStatus = '',
    this.statusDisplay = '',
    this.finalAmount = 0.0,
    this.estimatedFare = 0.0,
    this.actualFare = 0.0,
    this.commission = 0.0,
    this.netEarnings = 0.0,
    this.walletBalance,
    this.paymentStatus = 'pending',
    this.currency = 'INR',
    this.paymentQr,
    this.rideCompletedTime,
    this.raw = const {},
  });

  factory CompleteBookingResponse.fromJson(Map<String, dynamic> json) {
    final qrMap = BookingApiModel._asStringMap(json['payment_qr']);
    final amountVal = BookingApiModel.firstNonNegativeDouble(json, const [
          'final_fare',
          'actual_fare',
          'total_amount',
          'fare',
          'amount',
          'estimated_fare',
        ]) ??
        0.0;
    final commissionVal = BookingApiModel.firstNonNegativeDouble(json, const [
          'commission',
          'platform_commission',
          'platform_fee',
        ]) ??
        0.0;
    final netVal = BookingApiModel.firstNonNegativeDouble(json, const [
          'net_earnings',
          'driver_earnings',
          'partner_payout',
          'net_amount',
        ]) ??
        (amountVal - commissionVal).clamp(0.0, double.infinity);

    return CompleteBookingResponse(
      message: json['message']?.toString() ?? '',
      bookingId: json['booking_id'] ?? json['id'],
      localBookingId: json['local_booking_id'],
      externalBookingId: json['external_booking_id'],
      status: json['status']?.toString() ?? '',
      customerStatus: json['customer_status']?.toString() ?? '',
      statusDisplay: json['status_display']?.toString() ?? '',
      finalAmount: amountVal,
      estimatedFare:
          double.tryParse(json['estimated_fare']?.toString() ?? '0') ?? 0.0,
      actualFare:
          double.tryParse(json['actual_fare']?.toString() ?? '0') ?? amountVal,
      commission: commissionVal,
      netEarnings: netVal,
      walletBalance: json['wallet_balance'] != null
          ? double.tryParse(json['wallet_balance'].toString())
          : null,
      paymentStatus: json['payment_status']?.toString() ?? 'pending',
      currency: json['currency']?.toString() ?? 'INR',
      paymentQr: qrMap != null ? PaymentQrModel.fromJson(qrMap) : null,
      rideCompletedTime: DateTime.tryParse(
        json['ride_completed_time']?.toString() ?? '',
      ),
      raw: json,
    );
  }
}

class ParcelWorkflowStep {
  final int stepNumber;
  final String key;
  final String title;
  final String subtitle;
  final bool completed;
  final bool isCurrent;
  final bool isUpcoming;

  const ParcelWorkflowStep({
    required this.stepNumber,
    required this.key,
    required this.title,
    required this.subtitle,
    this.completed = false,
    this.isCurrent = false,
    this.isUpcoming = false,
  });

  factory ParcelWorkflowStep.fromJson(Map<String, dynamic> json) {
    return ParcelWorkflowStep(
      stepNumber: int.tryParse(json['step_number']?.toString() ?? '0') ?? 0,
      key: json['key']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      subtitle: json['subtitle']?.toString() ?? '',
      completed: json['completed'] == true,
      isCurrent: json['is_current'] == true,
      isUpcoming: json['is_upcoming'] == true,
    );
  }
}

class ParcelNextAction {
  final String key;
  final String buttonLabel;
  final String nextStatus;
  final bool requiresPin;

  const ParcelNextAction({
    this.key = '',
    this.buttonLabel = '',
    this.nextStatus = '',
    this.requiresPin = false,
  });

  factory ParcelNextAction.fromJson(Map<String, dynamic> json) {
    return ParcelNextAction(
      key: json['key']?.toString() ?? '',
      buttonLabel: json['button_label']?.toString() ?? '',
      nextStatus: json['next_status']?.toString() ?? '',
      requiresPin: json['requires_pin'] == true,
    );
  }
}

class ParcelWorkflowResponse {
  final String message;
  final BookingApiModel booking;
  final String parcelStage;
  final String tripStatus;
  final bool requiresReceiverPin;
  final bool receiverPinVerified;
  final bool verified;
  final PaymentQrModel? paymentQr;
  final List<ParcelWorkflowStep> workflowSteps;
  final ParcelNextAction? nextAction;
  final double? driverLat;
  final double? driverLng;
  final Map<String, dynamic> raw;

  const ParcelWorkflowResponse({
    this.message = '',
    required this.booking,
    this.parcelStage = '',
    this.tripStatus = '',
    this.requiresReceiverPin = false,
    this.receiverPinVerified = false,
    this.verified = false,
    this.paymentQr,
    this.workflowSteps = const [],
    this.nextAction,
    this.driverLat,
    this.driverLng,
    this.raw = const {},
  });

  factory ParcelWorkflowResponse.fromJson(Map<String, dynamic> json) {
    final stepsList = json['workflow_steps'] is List
        ? (json['workflow_steps'] as List)
            .whereType<Map>()
            .map((e) => ParcelWorkflowStep.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : const <ParcelWorkflowStep>[];
    final nextActionMap = BookingApiModel._asStringMap(json['next_action']);
    final qrMap = BookingApiModel._asStringMap(json['payment_qr']);
    final pinVerified = json['receiver_pin_verified'] == true;

    return ParcelWorkflowResponse(
      message: json['message']?.toString() ?? '',
      booking: BookingApiModel.fromJson(json),
      parcelStage: json['parcel_stage']?.toString() ?? '',
      tripStatus: json['trip_status']?.toString() ?? '',
      requiresReceiverPin: json['requires_receiver_pin'] == true,
      receiverPinVerified: pinVerified,
      verified: json['verified'] == true || pinVerified,
      paymentQr: qrMap != null ? PaymentQrModel.fromJson(qrMap) : null,
      workflowSteps: stepsList,
      nextAction: nextActionMap != null
          ? ParcelNextAction.fromJson(nextActionMap)
          : null,
      driverLat: BookingApiModel._firstValidCoord(
        json,
        const ['driver_lat', 'driver_latitude'],
        nestedMaps: const ['driver_live', 'origin'],
      ),
      driverLng: BookingApiModel._firstValidCoord(
        json,
        const ['driver_lng', 'driver_longitude'],
        nestedMaps: const ['driver_live', 'origin'],
      ),
      raw: json,
    );
  }
}

class FleetCargoLocationResponse {
  final dynamic bookingId;
  final dynamic localBookingId;
  final dynamic externalBookingId;
  final String status;
  final String customerName;
  final String customerMobile;
  final double? customerLat;
  final double? customerLng;
  final double? pickupLat;
  final double? pickupLng;
  final String pickupLocation;
  final double? dropLat;
  final double? dropLng;
  final String dropLocation;
  final double? driverLat;
  final double? driverLng;
  final String routeStage;
  final Map<String, dynamic> raw;

  const FleetCargoLocationResponse({
    this.bookingId,
    this.localBookingId,
    this.externalBookingId,
    this.status = '',
    this.customerName = '',
    this.customerMobile = '',
    this.customerLat,
    this.customerLng,
    this.pickupLat,
    this.pickupLng,
    this.pickupLocation = '',
    this.dropLat,
    this.dropLng,
    this.dropLocation = '',
    this.driverLat,
    this.driverLng,
    this.routeStage = '',
    this.raw = const {},
  });

  factory FleetCargoLocationResponse.fromJson(Map<String, dynamic> json) {
    final routeMap = BookingApiModel._asStringMap(json['route']);
    final routePickup = BookingApiModel._asStringMap(routeMap?['pickup']);
    final routeDrop = BookingApiModel._asStringMap(routeMap?['dropoff']) ??
        BookingApiModel._asStringMap(routeMap?['destination']);
    final driverLive = BookingApiModel._asStringMap(routeMap?['driver_live']);

    double? parseCoord(dynamic val) {
      if (val == null) return null;
      final d = double.tryParse(val.toString());
      if (d == null || d == 0.0) return null;
      return d;
    }

    return FleetCargoLocationResponse(
      bookingId: json['booking_id'] ?? json['id'],
      localBookingId: json['local_booking_id'],
      externalBookingId: json['external_booking_id'],
      status: json['status']?.toString() ?? '',
      customerName: json['customer_name']?.toString() ?? '',
      customerMobile: json['customer_mobile']?.toString() ?? '',
      customerLat: BookingApiModel._firstValidCoord(
        json,
        const ['customer_lat', 'customer_latitude'],
      ),
      customerLng: BookingApiModel._firstValidCoord(
        json,
        const ['customer_lng', 'customer_longitude'],
      ),
      pickupLat: BookingApiModel._firstValidCoord(
            json,
            const ['pickup_lat', 'pickup_latitude'],
          ) ??
          parseCoord(routePickup?['lat']),
      pickupLng: BookingApiModel._firstValidCoord(
            json,
            const ['pickup_lng', 'pickup_longitude'],
          ) ??
          parseCoord(routePickup?['lng']),
      pickupLocation: json['pickup_location']?.toString() ??
          routePickup?['address']?.toString() ??
          '',
      dropLat: BookingApiModel._firstValidCoord(
            json,
            const ['drop_lat', 'drop_latitude'],
          ) ??
          parseCoord(routeDrop?['lat']),
      dropLng: BookingApiModel._firstValidCoord(
            json,
            const ['drop_lng', 'drop_longitude'],
          ) ??
          parseCoord(routeDrop?['lng']),
      dropLocation: json['drop_location']?.toString() ??
          routeDrop?['address']?.toString() ??
          '',
      driverLat: BookingApiModel._firstValidCoord(
            json,
            const ['driver_lat', 'driver_latitude'],
          ) ??
          parseCoord(driverLive?['lat']),
      driverLng: BookingApiModel._firstValidCoord(
            json,
            const ['driver_lng', 'driver_longitude'],
          ) ??
          parseCoord(driverLive?['lng']),
      routeStage: routeMap?['stage']?.toString() ?? '',
      raw: json,
    );
  }
}

class BookingStatusResponse {
  final dynamic bookingId;
  final dynamic localBookingId;
  final dynamic externalBookingId;
  final String serviceType;
  final String status;
  final bool isCancelled;
  final bool isExpired;
  final bool isAvailable;
  final dynamic driverId;
  final String? message;
  final String? cancellationMessage;

  const BookingStatusResponse({
    this.bookingId,
    this.localBookingId,
    this.externalBookingId,
    this.serviceType = '',
    this.status = '',
    this.isCancelled = false,
    this.isExpired = false,
    this.isAvailable = true,
    this.driverId,
    this.message,
    this.cancellationMessage,
  });

  String get displayMessage {
    final m = message?.trim() ?? '';
    if (m.isNotEmpty && m.toLowerCase() != 'null') return m;
    final cm = cancellationMessage?.trim() ?? '';
    if (cm.isNotEmpty && cm.toLowerCase() != 'null') return cm;
    return isCancelled ? 'Ride booking cancelled' : 'Booking is no longer available.';
  }

  bool get shouldDismiss {
    final st = status.trim().toLowerCase();
    final hasDriver = driverId != null &&
        driverId.toString().trim().isNotEmpty &&
        driverId.toString().trim().toLowerCase() != 'null';
    return isCancelled ||
        isExpired ||
        !isAvailable ||
        hasDriver ||
        st == 'cancelled' ||
        st == 'canceled' ||
        st == 'expired' ||
        st == 'taken' ||
        st == 'driver_assigned' ||
        st == 'accepted' ||
        st == 'completed' ||
        st == 'closed';
  }

  factory BookingStatusResponse.fromJson(Map<String, dynamic> json) {
    final st = json['status']?.toString().trim().toLowerCase() ?? '';
    final cancelledFlag = json['is_cancelled'] == true ||
        json['is_cancelled']?.toString().toLowerCase() == 'true' ||
        st == 'cancelled' ||
        st == 'canceled';
    final expiredFlag = json['is_expired'] == true ||
        json['is_expired']?.toString().toLowerCase() == 'true' ||
        st == 'expired';
    final availableFlag = json.containsKey('is_available')
        ? (json['is_available'] == true ||
            json['is_available']?.toString().toLowerCase() == 'true')
        : (!cancelledFlag &&
            !expiredFlag &&
            (st.isEmpty ||
                st == 'pending' ||
                st == 'requested' ||
                st == 'searching' ||
                st == 'drivers_notified'));

    return BookingStatusResponse(
      bookingId: json['booking_id'] ?? json['id'],
      localBookingId: json['local_booking_id'],
      externalBookingId: json['external_booking_id'],
      serviceType: json['service_type']?.toString() ?? '',
      status: st,
      isCancelled: cancelledFlag,
      isExpired: expiredFlag,
      isAvailable: availableFlag,
      driverId: json['driver_id'],
      message: json['message']?.toString(),
      cancellationMessage: json['cancellation_message']?.toString(),
    );
  }
}

class PendingBookingsPollResult {
  final List<BookingApiModel> pendingRequests;
  final List<String> cancelledBookingIds;
  final List<Map<String, dynamic>> cancelledBookings;
  final String? cancellationMessage;
  final bool hasPendingRequestsField;

  const PendingBookingsPollResult({
    this.pendingRequests = const [],
    this.cancelledBookingIds = const [],
    this.cancelledBookings = const [],
    this.cancellationMessage,
    this.hasPendingRequestsField = false,
  });

  String? messageForBookingIds(Iterable<String> candidateIds) {
    final targets = candidateIds.map((e) => e.trim()).where((e) => e.isNotEmpty).toSet();
    for (final entry in cancelledBookings) {
      final entryIds = <String>[
        for (final key in const ['booking_id', 'local_booking_id', 'external_booking_id', 'id'])
          if (entry[key] != null) entry[key].toString().trim(),
      ];
      if (entryIds.any(targets.contains)) {
        final msg = entry['message']?.toString().trim() ?? '';
        if (msg.isNotEmpty && msg.toLowerCase() != 'null') return msg;
      }
    }
    final cm = cancellationMessage?.trim() ?? '';
    return (cm.isNotEmpty && cm.toLowerCase() != 'null') ? cm : null;
  }

  factory PendingBookingsPollResult.fromJson(dynamic data) {
    if (data is List) {
      return PendingBookingsPollResult(
        pendingRequests: data
            .whereType<Map>()
            .map((e) => BookingApiModel.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        hasPendingRequestsField: true,
      );
    }
    if (data is Map) {
      final map = Map<String, dynamic>.from(data);
      final hasPendingField = map.containsKey('pending_requests');
      final rawList =
          map['pending_requests'] ?? map['data'] ?? map['results'] ?? [];
      final rawCancelled = map['cancelled_booking_ids'] ?? [];
      final rawCancelledMaps = map['cancelled_bookings'] ?? [];

      final cancelledMaps = rawCancelledMaps is List
          ? rawCancelledMaps
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList()
          : const <Map<String, dynamic>>[];

      final cancelledIds = <String>{
        if (rawCancelled is List)
          ...rawCancelled
              .map((e) => e?.toString().trim() ?? '')
              .where((s) => s.isNotEmpty && s.toLowerCase() != 'null'),
      };
      for (final entry in cancelledMaps) {
        for (final key in const ['booking_id', 'local_booking_id', 'external_booking_id', 'id']) {
          final v = entry[key]?.toString().trim() ?? '';
          if (v.isNotEmpty && v.toLowerCase() != 'null') {
            cancelledIds.add(v);
          }
        }
      }

      return PendingBookingsPollResult(
        pendingRequests: rawList is List
            ? rawList
                .whereType<Map>()
                .map((e) =>
                    BookingApiModel.fromJson(Map<String, dynamic>.from(e)))
                .toList()
            : const [],
        cancelledBookingIds: cancelledIds.toList(),
        cancelledBookings: cancelledMaps,
        cancellationMessage: map['cancellation_message']?.toString(),
        hasPendingRequestsField: hasPendingField,
      );
    }
    return const PendingBookingsPollResult();
  }
}
