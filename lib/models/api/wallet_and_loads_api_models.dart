library;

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
    return PorterEarningsMonthlySummaryModel(
      totalEarnings:
          double.tryParse(json['total_earnings']?.toString() ?? '0.0') ?? 0.0,
      totalEarningsDisplay: json['total_earnings_display']?.toString() ?? '₹0.00',
      tripsTaken: int.tryParse(json['trips_taken']?.toString() ?? '0') ?? 0,
      timeSpentMinutes:
          int.tryParse(json['time_spent_minutes']?.toString() ?? '0') ?? 0,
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
    return PorterEarningsDailySummaryModel(
      date: json['date']?.toString() ?? '',
      dayLabel: json['day_label']?.toString() ?? '',
      shortDay: json['short_day']?.toString() ?? '',
      earnings: double.tryParse(json['earnings']?.toString() ?? '0.0') ?? 0.0,
      earningsDisplay: json['earnings_display']?.toString() ?? '₹0',
      timeSpentMinutes:
          int.tryParse(json['time_spent_minutes']?.toString() ?? '0') ?? 0,
      timeSpentDisplay: json['time_spent_display']?.toString() ?? '0h 00m',
      tripsTaken: int.tryParse(json['trips_taken']?.toString() ?? '0') ?? 0,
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
    final rawFilter = json['filter'];
    final rawMonthly = json['monthly_summary'];
    final rawDaily = json['daily_summary'];
    final rawMonths = json['available_months'];
    final rawTrips = json['trips'];

    return PorterEarningsResponse(
      driverId: json['driver_id'],
      serviceType: json['service_type']?.toString() ?? 'goods',
      currency: json['currency']?.toString() ?? 'INR',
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
      tripsCount: int.tryParse(json['trips_count']?.toString() ?? '0') ?? 0,
      trips: rawTrips is List
          ? rawTrips
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList()
          : const [],
      note: json['note']?.toString() ?? 'Only completed trips are shown.',
    );
  }
}

class LoadApiModel {
  final dynamic id;
  final String pickupLocation;
  final double? pickupLat;
  final double? pickupLng;
  final String deliveryLocation;
  final double? deliveryLat;
  final double? deliveryLng;
  final String? pickupDate;
  final String? deliveryDate;
  final String loadType;
  final String weight;
  final int quantity;
  final String vehicleRequirement;
  final String bodyType;
  final String? specialRequirements;
  final double expectedPrice;

  LoadApiModel({
    this.id,
    required this.pickupLocation,
    this.pickupLat,
    this.pickupLng,
    required this.deliveryLocation,
    this.deliveryLat,
    this.deliveryLng,
    this.pickupDate,
    this.deliveryDate,
    required this.loadType,
    required this.weight,
    this.quantity = 1,
    required this.vehicleRequirement,
    this.bodyType = 'Open',
    this.specialRequirements,
    this.expectedPrice = 0.0,
  });

  factory LoadApiModel.fromJson(Map<String, dynamic> json) {
    return LoadApiModel(
      id: json['id'],
      pickupLocation: json['pickup_location']?.toString() ?? '',
      pickupLat: json['pickup_lat'] != null ? double.tryParse(json['pickup_lat'].toString()) : null,
      pickupLng: json['pickup_lng'] != null ? double.tryParse(json['pickup_lng'].toString()) : null,
      deliveryLocation: json['delivery_location']?.toString() ?? '',
      deliveryLat: json['delivery_lat'] != null ? double.tryParse(json['delivery_lat'].toString()) : null,
      deliveryLng: json['delivery_lng'] != null ? double.tryParse(json['delivery_lng'].toString()) : null,
      pickupDate: json['pickup_date']?.toString(),
      deliveryDate: json['delivery_date']?.toString(),
      loadType: json['load_type']?.toString() ?? 'General Goods',
      weight: json['weight']?.toString() ?? '',
      quantity: int.tryParse(json['quantity']?.toString() ?? '1') ?? 1,
      vehicleRequirement: json['vehicle_requirement']?.toString() ?? '',
      bodyType: json['body_type']?.toString() ?? 'Open',
      specialRequirements: json['special_requirements']?.toString(),
      expectedPrice: double.tryParse(json['expected_price']?.toString() ?? '0.0') ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'pickup_location': pickupLocation,
        'pickup_lat': pickupLat?.toString(),
        'pickup_lng': pickupLng?.toString(),
        'delivery_location': deliveryLocation,
        'delivery_lat': deliveryLat?.toString(),
        'delivery_lng': deliveryLng?.toString(),
        'pickup_date': pickupDate,
        'delivery_date': deliveryDate,
        'load_type': loadType,
        'weight': weight,
        'quantity': quantity,
        'vehicle_requirement': vehicleRequirement,
        'body_type': bodyType,
        'special_requirements': specialRequirements,
        'expected_price': expectedPrice.toString(),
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
