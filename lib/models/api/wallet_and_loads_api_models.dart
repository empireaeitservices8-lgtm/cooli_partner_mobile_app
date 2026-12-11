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
              json['vehicle_requirement'] ??
              json['truck_type'] ??
              '')
          .toString(),
      bodyType: json['body_type']?.toString() ?? '',
      specialRequirements: json['special_requirements']?.toString(),
      expectedPrice: double.tryParse(
              (json['expected_fare_min'] ?? json['expected_price'])
                      ?.toString() ??
                  '0.0') ??
          0.0,
      expectedFareMax: double.tryParse(
          json['expected_fare_max']?.toString() ?? ''),
      customerName: userMap?['username']?.toString(),
      customerPhone:
          (json['user_mobile'] ?? userMap?['mobile'])?.toString(),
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

  TruckLoad toTruckLoad() {
    final parsedTons = double.tryParse(
          weight.replaceAll(RegExp(r'[^\d.]'), ''),
        ) ??
        10.0;
    final formattedWeight = parsedTons == parsedTons.roundToDouble()
        ? '${parsedTons.toInt()} Ton'
        : '${parsedTons.toStringAsFixed(1)} Ton';

    final minFare = expectedPrice > 0 ? expectedPrice : 20000.0;
    final maxFare = (expectedFareMax != null && expectedFareMax! > 0)
        ? expectedFareMax!
        : (minFare * 1.1);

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
      vehicleRequired:
          vehicleLabel.isNotEmpty ? vehicleLabel : 'Commercial Truck',
      pickup: LocationPoint(
        latitude: pickupLat ?? 9.9312,
        longitude: pickupLng ?? 76.2673,
        title: pickupLocation.split(',').first.trim(),
        address: pickupAddr,
      ),
      destination: LocationPoint(
        latitude: deliveryLat ?? 11.2588,
        longitude: deliveryLng ?? 75.7804,
        title: deliveryLocation.split(',').first.trim(),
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

  QuotationApiModel({
    this.id,
    required this.loadId,
    required this.quotedPrice,
    this.status = 'submitted',
    this.createdAt,
  });

  factory QuotationApiModel.fromJson(Map<String, dynamic> json) {
    return QuotationApiModel(
      id: json['id'],
      loadId: json['load'] ?? json['load_id'],
      quotedPrice: double.tryParse(json['quoted_price']?.toString() ?? '0.0') ?? 0.0,
      status: json['status']?.toString() ?? 'submitted',
      createdAt: json['created_at']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'load': loadId,
        'quoted_price': quotedPrice.toString(),
      };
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
