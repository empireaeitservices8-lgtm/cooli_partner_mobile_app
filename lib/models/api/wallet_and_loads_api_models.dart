library;

import 'dart:math' as math;

import '../location_point.dart';
import '../truck_load.dart';

/// Wallet, Earnings, Loads, and Notifications API Models

class WalletApiModel {
  final dynamic id;
  final double balance;
  final String currency;
  final double totalWithdrawn;
  final Map<String, dynamic>? raw;

  WalletApiModel({
    this.id,
    this.balance = 0.0,
    this.currency = '₹',
    this.totalWithdrawn = 0.0,
    this.raw,
  });

  factory WalletApiModel.fromJson(Map<String, dynamic> json) {
    return WalletApiModel(
      id: json['id'],
      balance: double.tryParse(json['balance']?.toString() ?? '0.0') ?? 0.0,
      currency: json['currency']?.toString() ?? '₹',
      totalWithdrawn: double.tryParse(json['total_withdrawn']?.toString() ?? '0.0') ?? 0.0,
      raw: json,
    );
  }
}

class WalletTransactionModel {
  final dynamic id;
  final double amount;
  final String transactionType; // 'credit', 'debit', 'withdrawal'
  final String status; // 'completed', 'pending', 'failed'
  final String description;
  final String? createdAt;

  WalletTransactionModel({
    this.id,
    required this.amount,
    required this.transactionType,
    this.status = 'completed',
    this.description = '',
    this.createdAt,
  });

  factory WalletTransactionModel.fromJson(Map<String, dynamic> json) {
    return WalletTransactionModel(
      id: json['id'],
      amount: double.tryParse(json['amount']?.toString() ?? '0.0') ?? 0.0,
      transactionType: json['transaction_type']?.toString() ?? 'credit',
      status: json['status']?.toString() ?? 'completed',
      description: json['description']?.toString() ?? '',
      createdAt: json['created_at']?.toString(),
    );
  }
}

class EarningsSummaryModel {
  final double todayEarnings;
  final double weeklyEarnings;
  final double monthlyEarnings;
  final double totalEarnings;
  final int completedTrips;

  EarningsSummaryModel({
    this.todayEarnings = 0.0,
    this.weeklyEarnings = 0.0,
    this.monthlyEarnings = 0.0,
    this.totalEarnings = 0.0,
    this.completedTrips = 0,
  });

  factory EarningsSummaryModel.fromJson(Map<String, dynamic> json) {
    return EarningsSummaryModel(
      todayEarnings: double.tryParse(json['today_earnings']?.toString() ?? json['today']?.toString() ?? '0.0') ?? 0.0,
      weeklyEarnings: double.tryParse(json['weekly_earnings']?.toString() ?? json['weekly']?.toString() ?? '0.0') ?? 0.0,
      monthlyEarnings: double.tryParse(json['monthly_earnings']?.toString() ?? json['monthly']?.toString() ?? '0.0') ?? 0.0,
      totalEarnings: double.tryParse(json['total_earnings']?.toString() ?? json['total']?.toString() ?? '0.0') ?? 0.0,
      completedTrips: int.tryParse(json['completed_trips']?.toString() ?? json['trips']?.toString() ?? '0') ?? 0,
    );
  }
}

class PorterEarningsFilterModel {
  final int year;
  final int month;
  final String monthName;
  final String monthKey;
  final String selectedDate;
  final String dayLabel;
  final String shortDay;
  final String previousDate;
  final String nextDate;
  final bool showAllMonth;

  const PorterEarningsFilterModel({
    this.year = 0,
    this.month = 0,
    this.monthName = '',
    this.monthKey = '',
    this.selectedDate = '',
    this.dayLabel = '',
    this.shortDay = '',
    this.previousDate = '',
    this.nextDate = '',
    this.showAllMonth = true,
  });

  factory PorterEarningsFilterModel.fromJson(Map<String, dynamic> json) {
    return PorterEarningsFilterModel(
      year: int.tryParse(json['year']?.toString() ?? '0') ?? 0,
      month: int.tryParse(json['month']?.toString() ?? '0') ?? 0,
      monthName: json['month_name']?.toString() ?? '',
      monthKey: json['month_key']?.toString() ?? '',
      selectedDate: json['selected_date']?.toString() ?? '',
      dayLabel: json['day_label']?.toString() ?? '',
      shortDay: json['short_day']?.toString() ?? '',
      previousDate: json['previous_date']?.toString() ?? '',
      nextDate: json['next_date']?.toString() ?? '',
      showAllMonth: json['show_all_month'] == true || json['show_all_month'] == 1,
    );
  }
}

class PorterEarningsMonthlySummaryModel {
  final double totalEarnings;
  final String totalEarningsDisplay;
  final int tripsTaken;
  final int timeSpentMinutes;
  final String timeSpentDisplay;

  const PorterEarningsMonthlySummaryModel({
    this.totalEarnings = 0.0,
    this.totalEarningsDisplay = '₹0.00',
    this.tripsTaken = 0,
    this.timeSpentMinutes = 0,
    this.timeSpentDisplay = '0h 00m',
  });

  factory PorterEarningsMonthlySummaryModel.fromJson(Map<String, dynamic> json) {
    final rawTotal = json['total_earnings'] ??
        json['monthly_earnings'] ??
        json['earnings'] ??
        json['total_amount'] ??
        '0.0';
    final rawTrips = json['trips_taken'] ??
        json['total_trips'] ??
        json['completed_trips'] ??
        json['trips_count'] ??
        '0';
    final rawMinutes = json['time_spent_minutes'] ??
        json['total_minutes'] ??
        json['duration_minutes'] ??
        '0';
    return PorterEarningsMonthlySummaryModel(
      totalEarnings: double.tryParse(rawTotal.toString()) ?? 0.0,
      totalEarningsDisplay: json['total_earnings_display']?.toString() ?? '₹0.00',
      tripsTaken: int.tryParse(rawTrips.toString()) ?? 0,
      timeSpentMinutes: int.tryParse(rawMinutes.toString()) ?? 0,
      timeSpentDisplay: json['time_spent_display']?.toString() ?? '0h 00m',
    );
  }
}

class PorterEarningsDailySummaryModel {
  final String date;
  final String dayLabel;
  final String shortDay;
  final double earnings;
  final String earningsDisplay;
  final int timeSpentMinutes;
  final String timeSpentDisplay;
  final int tripsTaken;

  const PorterEarningsDailySummaryModel({
    this.date = '',
    this.dayLabel = '',
    this.shortDay = '',
    this.earnings = 0.0,
    this.earningsDisplay = '₹0',
    this.timeSpentMinutes = 0,
    this.timeSpentDisplay = '0h 00m',
    this.tripsTaken = 0,
  });

  factory PorterEarningsDailySummaryModel.fromJson(Map<String, dynamic> json) {
    final rawEarnings = json['earnings'] ??
        json['total_earnings'] ??
        json['today_earnings'] ??
        json['amount'] ??
        '0.0';
    final rawMinutes = json['time_spent_minutes'] ??
        json['total_minutes'] ??
        json['duration_minutes'] ??
        '0';
    final rawTrips = json['trips_taken'] ??
        json['trips_count'] ??
        json['completed_trips'] ??
        '0';
    return PorterEarningsDailySummaryModel(
      date: json['date']?.toString() ?? '',
      dayLabel: json['day_label']?.toString() ?? '',
      shortDay: json['short_day']?.toString() ?? '',
      earnings: double.tryParse(rawEarnings.toString()) ?? 0.0,
      earningsDisplay: json['earnings_display']?.toString() ?? '₹0',
      timeSpentMinutes: int.tryParse(rawMinutes.toString()) ?? 0,
      timeSpentDisplay: json['time_spent_display']?.toString() ?? '0h 00m',
      tripsTaken: int.tryParse(rawTrips.toString()) ?? 0,
    );
  }
}

class PorterEarningsResponse {
  final dynamic driverId;
  final String serviceType;
  final String currency;
  final PorterEarningsFilterModel filter;
  final List<Map<String, dynamic>> availableMonths;
  final PorterEarningsMonthlySummaryModel monthlySummary;
  final PorterEarningsDailySummaryModel dailySummary;
  final int tripsCount;
  final List<Map<String, dynamic>> trips;
  final String note;

  const PorterEarningsResponse({
    this.driverId,
    this.serviceType = 'goods',
    this.currency = 'INR',
    this.filter = const PorterEarningsFilterModel(),
    this.availableMonths = const [],
    this.monthlySummary = const PorterEarningsMonthlySummaryModel(),
    this.dailySummary = const PorterEarningsDailySummaryModel(),
    this.tripsCount = 0,
    this.trips = const [],
    this.note = 'Only completed trips are shown.',
  });

  factory PorterEarningsResponse.fromJson(Map<String, dynamic> json) {
    final effectiveJson = json['data'] is Map
        ? Map<String, dynamic>.from(json['data'] as Map)
        : json;
    final rawFilter = effectiveJson['filter'];
    final rawMonthly = effectiveJson['monthly_summary'] ??
        effectiveJson['monthly'] ??
        effectiveJson['summary'];
    final rawDaily =
        effectiveJson['daily_summary'] ?? effectiveJson['daily'];
    final rawMonths = effectiveJson['available_months'];
    final rawTrips = effectiveJson['trips'] ??
        effectiveJson['daily_trips'] ??
        effectiveJson['completed_trips'] ??
        effectiveJson['earnings_trips'] ??
        effectiveJson['results'];

    return PorterEarningsResponse(
      driverId: effectiveJson['fleet_owner_id'] ??
          effectiveJson['driver_id'] ??
          json['fleet_owner_id'] ??
          json['driver_id'],
      serviceType: effectiveJson['service_type']?.toString() ?? 'goods',
      currency: effectiveJson['currency']?.toString() ?? 'INR',
      filter: rawFilter is Map
          ? PorterEarningsFilterModel.fromJson(
              Map<String, dynamic>.from(rawFilter))
          : const PorterEarningsFilterModel(),
      availableMonths: rawMonths is List
          ? rawMonths
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList()
          : const [],
      monthlySummary: rawMonthly is Map
          ? PorterEarningsMonthlySummaryModel.fromJson(
              Map<String, dynamic>.from(rawMonthly))
          : const PorterEarningsMonthlySummaryModel(),
      dailySummary: rawDaily is Map
          ? PorterEarningsDailySummaryModel.fromJson(
              Map<String, dynamic>.from(rawDaily))
          : const PorterEarningsDailySummaryModel(),
      tripsCount: int.tryParse(
              effectiveJson['trips_count']?.toString() ?? '0') ??
          0,
      trips: rawTrips is List
          ? rawTrips
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList()
          : const [],
      note: effectiveJson['note']?.toString() ?? 'Only completed trips are shown.',
    );
  }
}

class LoadApiModel {
  final dynamic id;
  final String? loadId;
  final String status;
  final String? statusDisplay;
  final String pickupLocation;
  final String? pickupCityState;
  final double? pickupLat;
  final double? pickupLng;
  final String deliveryLocation;
  final String? dropCityState;
  final double? deliveryLat;
  final double? deliveryLng;
  final String? pickupDate;
  final String? pickupTime;
  final String? deliveryDate;
  final String loadType;
  final String weight;
  final int quantity;
  final String vehicleRequirement;
  final String bodyType;
  final String? specialRequirements;
  final double expectedPrice;
  final double? expectedFareMax;
  final String? customerName;
  final String? customerPhone;
  final String? paymentMethod;
  final String? bidId;
  final String? createdAt;

  LoadApiModel({
    this.id,
    this.loadId,
    this.status = 'bidding',
    this.statusDisplay,
    required this.pickupLocation,
    this.pickupCityState,
    this.pickupLat,
    this.pickupLng,
    required this.deliveryLocation,
    this.dropCityState,
    this.deliveryLat,
    this.deliveryLng,
    this.pickupDate,
    this.pickupTime,
    this.deliveryDate,
    required this.loadType,
    required this.weight,
    this.quantity = 1,
    required this.vehicleRequirement,
    this.bodyType = 'Open',
    this.specialRequirements,
    this.expectedPrice = 0.0,
    this.expectedFareMax,
    this.customerName,
    this.customerPhone,
    this.paymentMethod,
    this.bidId,
    this.createdAt,
  });

  factory LoadApiModel.fromJson(Map<String, dynamic> json) {
    final userMap = json['user'] is Map
        ? Map<String, dynamic>.from(json['user'] as Map)
        : null;
    final pickupTitle = (json['pickup_location'] ??
            json['pickup_city'] ??
            json['pickup_city_state'] ??
            '')
        .toString();
    final dropTitle = (json['drop_location'] ??
            json['delivery_location'] ??
            json['drop_city'] ??
            json['drop_city_state'] ??
            '')
        .toString();

    final rawBidRef = json['bid_id'] ??
        json['accepted_bid_id'] ??
        (json['bid'] is Map
            ? (json['bid'] as Map)['bid_id'] ?? (json['bid'] as Map)['id']
            : json['bid']);
    final parsedBidId = rawBidRef?.toString().trim();

    return LoadApiModel(
      id: json['id'],
      loadId: json['load_id']?.toString(),
      status: json['status']?.toString() ?? 'bidding',
      statusDisplay: json['status_display']?.toString(),
      pickupLocation: pickupTitle,
      pickupCityState: json['pickup_city_state']?.toString(),
      pickupLat: double.tryParse(
          (json['pickup_latitude'] ?? json['pickup_lat'])?.toString() ?? ''),
      pickupLng: double.tryParse(
          (json['pickup_longitude'] ?? json['pickup_lng'])?.toString() ?? ''),
      deliveryLocation: dropTitle,
      dropCityState: json['drop_city_state']?.toString(),
      deliveryLat: double.tryParse(
          (json['drop_latitude'] ?? json['delivery_lat'])?.toString() ?? ''),
      deliveryLng: double.tryParse(
          (json['drop_longitude'] ?? json['delivery_lng'])?.toString() ?? ''),
      pickupDate: json['pickup_date']?.toString(),
      pickupTime: json['pickup_time']?.toString(),
      deliveryDate: json['delivery_date']?.toString(),
      loadType: (json['material_type_display'] ??
              json['load_type'] ??
              json['material_type'] ??
              'General Goods')
          .toString(),
      weight: (json['load_weight'] ?? json['weight'] ?? '').toString(),
      quantity: int.tryParse(json['quantity']?.toString() ?? '1') ?? 1,
      vehicleRequirement: (json['truck_type_display'] ??
              json['vehicle_type_display'] ??
              json['vehicle_requirement'] ??
              json['truck_type'] ??
              json['vehicle_type'] ??
              '')
          .toString(),
      bodyType: json['body_type']?.toString() ?? '',
      specialRequirements: json['special_requirements']?.toString(),
      expectedPrice: double.tryParse(
              (json['expected_fare_min'] ??
                          json['expected_price'] ??
                          json['estimated_fare'] ??
                          json['final_fare'] ??
                          json['fare'])
                      ?.toString() ??
                  '0.0') ??
          0.0,
      expectedFareMax: double.tryParse(
          json['expected_fare_max']?.toString() ?? ''),
      customerName: userMap?['username']?.toString(),
      customerPhone: [
        json['user_mobile'],
        userMap?['mobile'],
        json['customer_mobile'],
        json['phone'],
      ]
          .map((e) => e?.toString().trim() ?? '')
          .firstWhere((e) => e.isNotEmpty, orElse: () => ''),
      paymentMethod:
          (json['payment_method_display'] ?? json['payment_method'])?.toString(),
      bidId: (parsedBidId != null &&
              parsedBidId.isNotEmpty &&
              parsedBidId.toLowerCase() != 'null')
          ? parsedBidId
          : null,
      createdAt: json['created_at']?.toString(),
    );
  }

  static double _calculateDistanceKm(
    double? lat1,
    double? lng1,
    double? lat2,
    double? lng2,
  ) {
    if (lat1 == null || lng1 == null || lat2 == null || lng2 == null) {
      return 100.0;
    }
    const earthRadiusKm = 6371.0;
    final dLat = (lat2 - lat1) * math.pi / 180.0;
    final dLng = (lng2 - lng1) * math.pi / 180.0;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180.0) *
            math.cos(lat2 * math.pi / 180.0) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    final km = earthRadiusKm * c;
    return double.parse(km.toStringAsFixed(1));
  }

  static String _extractReadablePlaceTitle(
    String rawLocation,
    String? cityStateFallback,
  ) {
    final parts = rawLocation
        .split(',')
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    final plusCodePattern = RegExp(r'^[A-Z0-9]{4,8}\+[A-Z0-9]{2,4}$');
    for (final part in parts) {
      if (!plusCodePattern.hasMatch(part)) {
        return part;
      }
    }
    if (cityStateFallback != null && cityStateFallback.trim().isNotEmpty) {
      return cityStateFallback.trim();
    }
    return rawLocation.trim();
  }

  TruckLoad toTruckLoad() {
    final parsedTons = double.tryParse(
          weight.replaceAll(RegExp(r'[^\d.]'), ''),
        ) ??
        0.0;
    final formattedWeight = parsedTons > 0
        ? (parsedTons == parsedTons.roundToDouble()
            ? '${parsedTons.toInt()} Ton'
            : '${parsedTons.toStringAsFixed(1)} Ton')
        : (weight.trim().isNotEmpty ? weight.trim() : 'N/A');

    final minFare = expectedPrice > 0 ? expectedPrice : 0.0;
    final maxFare = (expectedFareMax != null && expectedFareMax! > 0)
        ? expectedFareMax!
        : minFare;

    final pickupAddr = (pickupCityState != null && pickupCityState!.isNotEmpty)
        ? pickupCityState!
        : pickupLocation;
    final dropAddr = (dropCityState != null && dropCityState!.isNotEmpty)
        ? dropCityState!
        : deliveryLocation;

    final vehicleLabel = [
      if (vehicleRequirement.trim().isNotEmpty) vehicleRequirement.trim(),
      if (bodyType.trim().isNotEmpty &&
          !vehicleRequirement.toLowerCase().contains(bodyType.toLowerCase()))
        bodyType.trim(),
    ].join(' ');

    final mappedStatus = switch (status.toLowerCase()) {
      'bid_placed' => TruckLoadStatus.bidPlaced,
      'counter_offer' || 'countered' => TruckLoadStatus.counterOfferReceived,
      'booked' || 'accepted' || 'assigned' => TruckLoadStatus.booked,
      'in_transit' || 'started' => TruckLoadStatus.inTransit,
      'delivered' || 'completed' => TruckLoadStatus.delivered,
      'expired' || 'cancelled' => TruckLoadStatus.expired,
      _ => TruckLoadStatus.openForBidding,
    };

    DateTime? parsedDeadline = DateTime.tryParse(deliveryDate ?? '');
    if (parsedDeadline == null && pickupDate != null && pickupDate!.isNotEmpty) {
      final timePart = (pickupTime != null && pickupTime!.isNotEmpty)
          ? pickupTime!
          : '10:00:00';
      parsedDeadline = DateTime.tryParse('${pickupDate!}T$timePart');
    }

    final cleanNotes = specialRequirements?.trim();

    return TruckLoad(
      id: '${id ?? loadId ?? ''}',
      material: loadType.isNotEmpty ? loadType : 'Commercial Freight',
      weightDescription: formattedWeight,
      weightTons: parsedTons,
      vehicleRequired: vehicleLabel,
      pickup: LocationPoint(
        latitude: pickupLat ?? 0.0,
        longitude: pickupLng ?? 0.0,
        title: _extractReadablePlaceTitle(pickupLocation, pickupCityState),
        address: pickupAddr,
      ),
      destination: LocationPoint(
        latitude: deliveryLat ?? 0.0,
        longitude: deliveryLng ?? 0.0,
        title: _extractReadablePlaceTitle(deliveryLocation, dropCityState),
        address: dropAddr,
      ),
      distanceKm: _calculateDistanceKm(
          pickupLat, pickupLng, deliveryLat, deliveryLng),
      loadingType: 'Shipper Loading',
      deliveryDeadline:
          parsedDeadline ?? DateTime.now().add(const Duration(days: 1)),
      customerOfferedPrice: minFare,
      suggestedPrice: maxFare,
      estimatedDriverEarnings: minFare * 0.85,
      status: mappedStatus,
      shipperName: (customerName != null && customerName!.isNotEmpty)
          ? customerName!
          : 'Verified Shipper',
      shipperPhone: customerPhone ?? '',
      shipperRating: 4.8,
      notes: (cleanNotes != null && cleanNotes.isNotEmpty) ? cleanNotes : null,
      createdAt: DateTime.tryParse(createdAt ?? '') ?? DateTime.now(),
      loadCode: loadId,
      statusDisplay: statusDisplay,
      expectedFareMax: expectedFareMax,
      pickupDate: pickupDate,
      pickupTime: pickupTime,
      pickupFullAddress: pickupLocation.trim().isNotEmpty
          ? pickupLocation.trim()
          : pickupAddr,
      dropFullAddress: deliveryLocation.trim().isNotEmpty
          ? deliveryLocation.trim()
          : dropAddr,
      paymentMethod: paymentMethod,
      bidId: bidId,
    );
  }

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        if (loadId != null) 'load_id': loadId,
        'status': status,
        if (statusDisplay != null) 'status_display': statusDisplay,
        'pickup_location': pickupLocation,
        if (pickupCityState != null) 'pickup_city_state': pickupCityState,
        'pickup_lat': pickupLat?.toString(),
        'pickup_lng': pickupLng?.toString(),
        'delivery_location': deliveryLocation,
        if (dropCityState != null) 'drop_city_state': dropCityState,
        'delivery_lat': deliveryLat?.toString(),
        'delivery_lng': deliveryLng?.toString(),
        'pickup_date': pickupDate,
        if (pickupTime != null) 'pickup_time': pickupTime,
        'delivery_date': deliveryDate,
        'load_type': loadType,
        'weight': weight,
        'quantity': quantity,
        'vehicle_requirement': vehicleRequirement,
        'body_type': bodyType,
        'special_requirements': specialRequirements,
        'expected_price': expectedPrice.toString(),
        if (expectedFareMax != null)
          'expected_fare_max': expectedFareMax.toString(),
      };
}

class QuotationApiModel {
  final dynamic id;
  final dynamic loadId;
  final double quotedPrice;
  final String status;
  final String? createdAt;
  final String? loadCode;

  QuotationApiModel({
    this.id,
    required this.loadId,
    required this.quotedPrice,
    this.status = 'submitted',
    this.createdAt,
    this.loadCode,
  });

  factory QuotationApiModel.fromJson(Map<String, dynamic> json) {
    return QuotationApiModel(
      id: json['bid_id'] ?? json['id'],
      loadId: json['load'] ?? json['load_id'],
      quotedPrice: double.tryParse(
              (json['quoted_price'] ?? json['bid_amount'] ?? '0.0')
                  .toString()) ??
          0.0,
      status: json['status']?.toString() ?? 'submitted',
      createdAt: json['created_at']?.toString(),
      loadCode: json['load_code']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'load': loadId,
        'quoted_price': quotedPrice.toString(),
      };
}

class LoadBidModel {
  final dynamic id;
  final dynamic load;
  final String loadCode;
  final String loadStatus;
  final dynamic transporter;
  final String? transporterName;
  final String bidderType;
  final double? transporterRating;
  final int transporterRatingCount;
  final double bidAmount;
  final String truckType;
  final String truckNumber;
  final String driverName;
  final String driverMobileNumber;
  final int etaHours;
  final String status;
  final String? createdAt;
  final String? updatedAt;
  final LoadApiModel? loadDetails;

  LoadBidModel({
    this.id,
    this.load,
    this.loadCode = '',
    this.loadStatus = '',
    this.transporter,
    this.transporterName,
    this.bidderType = '',
    this.transporterRating,
    this.transporterRatingCount = 0,
    required this.bidAmount,
    this.truckType = '',
    this.truckNumber = '',
    this.driverName = '',
    this.driverMobileNumber = '',
    this.etaHours = 0,
    this.status = 'pending',
    this.createdAt,
    this.updatedAt,
    this.loadDetails,
  });

  factory LoadBidModel.fromJson(Map<String, dynamic> json) {
    LoadApiModel? parsedLoad;
    final rawLoadObj = json['load_details'] ?? json['load_info'];
    if (rawLoadObj is Map) {
      parsedLoad = LoadApiModel.fromJson(Map<String, dynamic>.from(rawLoadObj));
    } else if (json['load'] is Map) {
      parsedLoad = LoadApiModel.fromJson(
        Map<String, dynamic>.from(json['load'] as Map),
      );
    } else if (json.containsKey('pickup_location') ||
        json.containsKey('drop_location') ||
        json.containsKey('expected_fare_min')) {
      parsedLoad = LoadApiModel.fromJson(json);
    }

    return LoadBidModel(
      id: json['id'],
      load: json['load'] is Map ? (json['load'] as Map)['id'] : json['load'],
      loadCode: (json['load_code'] ?? parsedLoad?.loadId)?.toString() ?? '',
      loadStatus:
          (json['load_status'] ?? parsedLoad?.status)?.toString() ?? '',
      transporter: json['transporter'],
      transporterName: json['transporter_name']?.toString(),
      bidderType: json['bidder_type']?.toString() ?? '',
      transporterRating: json['transporter_rating'] != null
          ? double.tryParse(json['transporter_rating'].toString())
          : null,
      transporterRatingCount:
          int.tryParse(json['transporter_rating_count']?.toString() ?? '0') ?? 0,
      bidAmount: double.tryParse(json['bid_amount']?.toString() ?? '0') ?? 0.0,
      truckType: json['truck_type']?.toString() ?? '',
      truckNumber: json['truck_number']?.toString() ?? '',
      driverName: json['driver_name']?.toString() ?? '',
      driverMobileNumber: json['driver_mobile_number']?.toString() ?? '',
      etaHours: int.tryParse(json['eta_hours']?.toString() ?? '0') ?? 0,
      status: json['status']?.toString() ?? 'pending',
      createdAt: json['created_at']?.toString(),
      updatedAt: json['updated_at']?.toString(),
      loadDetails: parsedLoad,
    );
  }
}

class FleetBidDetailsResponse {
  final dynamic bidId;
  final String status;
  final String loadCode;
  final String pickupLocation;
  final String dropLocation;
  final String materialType;
  final String loadWeight;
  final String truckType;
  final String pickupDatetime;
  final String amount;
  final String? paymentMethod;

  const FleetBidDetailsResponse({
    this.bidId,
    this.status = '',
    this.loadCode = '',
    this.pickupLocation = '',
    this.dropLocation = '',
    this.materialType = '',
    this.loadWeight = '',
    this.truckType = '',
    this.pickupDatetime = '',
    this.amount = '',
    this.paymentMethod,
  });

  factory FleetBidDetailsResponse.fromJson(Map<String, dynamic> json) {
    final rawPayment = json['payment_method']?.toString().trim();
    return FleetBidDetailsResponse(
      bidId: json['bid_id'] ?? json['id'],
      status: json['status']?.toString() ?? '',
      loadCode: json['load_code']?.toString() ?? '',
      pickupLocation: json['pickup_location']?.toString() ?? '',
      dropLocation: json['drop_location']?.toString() ?? '',
      materialType: json['material_type']?.toString() ?? '',
      loadWeight: json['load_weight']?.toString() ?? '',
      truckType: json['truck_type']?.toString() ?? '',
      pickupDatetime: json['pickup_datetime']?.toString() ?? '',
      amount: json['amount']?.toString() ?? '',
      paymentMethod: (rawPayment != null &&
              rawPayment.isNotEmpty &&
              rawPayment.toLowerCase() != 'null')
          ? rawPayment
          : null,
    );
  }
}

class LoadBidResponse {
  final String message;
  final LoadBidModel? bid;

  LoadBidResponse({
    required this.message,
    this.bid,
  });

  factory LoadBidResponse.fromJson(Map<String, dynamic> json) {
    final bidJson = json['bid'];
    return LoadBidResponse(
      message: json['message']?.toString() ?? 'Bid submitted successfully',
      bid: bidJson is Map
          ? LoadBidModel.fromJson(Map<String, dynamic>.from(bidJson))
          : null,
    );
  }
}

class NotificationApiModel {
  final dynamic id;
  final String title;
  final String message;
  final bool isRead;
  final String? createdAt;

  NotificationApiModel({
    this.id,
    required this.title,
    required this.message,
    this.isRead = false,
    this.createdAt,
  });

  factory NotificationApiModel.fromJson(Map<String, dynamic> json) {
    return NotificationApiModel(
      id: json['id'],
      title: json['title']?.toString() ?? 'Notification',
      message: json['message']?.toString() ?? json['body']?.toString() ?? '',
      isRead: json['is_read'] == true || json['is_read'] == 1,
      createdAt: json['created_at']?.toString(),
    );
  }
}
