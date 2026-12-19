import 'package:intl/intl.dart';
import '../models/models.dart';
import '../models/api/api_models.dart';
import 'api/driver_api_repository.dart';

abstract class EarningsRepository {
  Future<EarningsSummary> getEarningsSummary();
  Future<List<DailyChartDataPoint>> getChartData();
  Future<List<EarningsTransaction>> getTransactions();
  Future<EarningsTransaction?> getTransactionById(String id);
  Future<EarningsDashboardData> getEarningsDashboardData({
    required DateTime selectedMonth,
    required DateTime selectedDate,
    bool isRider = false,
    bool isPorter = false,
    bool isBlackbuck = false,
    bool isFleetOwner = false,
    dynamic driverId,
    int? userId,
  });
}

class ApiEarningsRepository implements EarningsRepository {
  final DriverApiRepository _api;

  ApiEarningsRepository(this._api);

  static const _dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Future<EarningsSummary> getEarningsSummary() async {
    try {
      final summary = await _api.getEarningsSummary();
      final totalGross = summary.totalEarnings;
      final net = summary.totalEarnings;
      return EarningsSummary(
        totalGross: totalGross,
        netEarnings: net,
        commissionDeducted: 0.0,
        bonuses: 0.0,
        completedTrips: summary.completedTrips,
        onlineHours: 0.0,
        todayEarnings: summary.todayEarnings,
        weekEarnings: summary.weeklyEarnings,
        monthEarnings: summary.monthlyEarnings,
      );
    } catch (_) {
      return const EarningsSummary(
        totalGross: 0.0,
        netEarnings: 0.0,
        commissionDeducted: 0.0,
        bonuses: 0.0,
        completedTrips: 0,
        onlineHours: 0.0,
        todayEarnings: 0.0,
        weekEarnings: 0.0,
        monthEarnings: 0.0,
      );
    }
  }

  @override
  Future<List<DailyChartDataPoint>> getChartData() async {
    final txns = await getTransactions();
    final now = DateTime.now();
    final List<DailyChartDataPoint> points = [];

    for (int i = 6; i >= 0; i--) {
      final day = now.subtract(Duration(days: i));
      final matching = txns.where((t) =>
          t.timestamp.year == day.year &&
          t.timestamp.month == day.month &&
          t.timestamp.day == day.day);
      final sum = matching.fold<double>(0.0, (acc, t) => acc + t.netAmount);
      points.add(DailyChartDataPoint(
        dayName: _dayNames[day.weekday - 1],
        amount: sum,
        tripCount: matching.length,
      ));
    }

    return points;
  }

  @override
  Future<List<EarningsTransaction>> getTransactions() async {
    final List<EarningsTransaction> results = [];

    try {
      final earningsList = await _api.getEarnings();
      for (final e in earningsList) {
        final gross = double.tryParse(
                (e['gross_amount'] ?? e['amount'] ?? e['total_amount'] ?? '0')
                    .toString()) ??
            0.0;
        final commission = double.tryParse(
                (e['commission'] ?? e['commission_amount'] ?? '0').toString()) ??
            0.0;
        final net = double.tryParse(
                (e['net_amount'] ?? e['net_earnings'] ?? e['amount'] ?? '0')
                    .toString()) ??
            (gross - commission);
        final serviceStr =
            (e['service_type'] ?? e['job_type'] ?? '').toString().toLowerCase();
        final jobType = switch (serviceStr) {
          'porter' || 'parcel_transportation' || 'goods' => JobType.porter,
          'truck' || 'truck_driver' || 'transport' => JobType.truck,
          _ => JobType.ride,
        };
        results.add(EarningsTransaction(
          id: e['id']?.toString() ?? '',
          jobId: (e['booking'] ?? e['trip'] ?? e['job_id'] ?? '').toString(),
          jobType: jobType,
          title: (e['title'] ?? e['description'] ?? 'Trip Earning').toString(),
          routeSummary: (e['route_summary'] ?? e['description'] ?? '').toString(),
          grossAmount: gross,
          commissionAmount: commission,
          netAmount: net,
          paymentMethod: (e['payment_method'] ?? 'Online Wallet').toString(),
          timestamp:
              DateTime.tryParse(e['created_at']?.toString() ?? '') ?? DateTime.now(),
        ));
      }
    } catch (_) {}

    if (results.isEmpty) {
      try {
        final walletTxns = await _api.getWalletTransactions();
        for (final t in walletTxns) {
          results.add(EarningsTransaction(
            id: t.id?.toString() ?? '',
            jobId: '',
            jobType: JobType.ride,
            title: t.description.isNotEmpty
                ? t.description
                : t.transactionType.toUpperCase(),
            routeSummary: t.status,
            grossAmount: t.amount,
            commissionAmount: 0.0,
            netAmount: t.amount,
            paymentMethod: t.transactionType,
            timestamp: DateTime.tryParse(t.createdAt ?? '') ?? DateTime.now(),
          ));
        }
      } catch (_) {}
    }

    return results;
  }

  @override
  Future<EarningsTransaction?> getTransactionById(String id) async {
    final txns = await getTransactions();
    return txns.where((t) => t.id == id).firstOrNull;
  }

  bool _isCompletedStatus(String status) {
    final s = status.trim().toLowerCase();
    return s == 'completed' ||
        s == 'trip_completed' ||
        s == 'delivered' ||
        s == 'finished' ||
        s == 'delivery_completed';
  }

  DateTime? _parseTimestamp(Map<String, dynamic> map, List<String> keys) {
    for (final key in keys) {
      final rawVal = map[key]?.toString().trim();
      if (rawVal != null && rawVal.isNotEmpty && rawVal != 'null') {
        final parsed = DateTime.tryParse(rawVal);
        if (parsed != null) return parsed.toLocal();
      }
    }
    return null;
  }

  String _formatLocationLabel(String rawLoc, String fallback) {
    final trimmed = rawLoc.trim().replaceAll(RegExp(r'^,\s*'), '');
    if (trimmed.isEmpty || trimmed.toLowerCase() == 'null') return fallback;
    final parts = trimmed
        .split(',')
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.length >= 2) {
      final first = parts[0];
      final second = parts[1];
      if (first.toLowerCase() == second.toLowerCase()) {
        return parts.length >= 3 ? '${parts[0]}, ${parts[2]}' : first;
      }
      return '$first, $second';
    }
    return trimmed;
  }

  String _normalizePaymentMethod(Map<String, dynamic> map) {
    final rawMethod = (map['payment_method'] ??
            map['payment_mode'] ??
            map['payment_type'] ??
            map['mode'] ??
            map['method'])
        ?.toString()
        .trim()
        .toLowerCase();
    if (rawMethod != null && rawMethod.isNotEmpty && rawMethod != 'null') {
      if (rawMethod.contains('upi') ||
          rawMethod.contains('qr') ||
          rawMethod.contains('gpay') ||
          rawMethod.contains('phonepe') ||
          rawMethod.contains('paytm') ||
          rawMethod.contains('online')) {
        return 'UPI';
      }
      if (rawMethod.contains('cash')) {
        return 'Cash';
      }
      if (rawMethod.contains('wallet')) {
        return 'Wallet';
      }
      return rawMethod[0].toUpperCase() + rawMethod.substring(1);
    }
    if (map['payment_qr'] is Map) {
      return 'UPI';
    }
    return 'Cash';
  }

  double _extractDouble(Map<String, dynamic> map, List<String> keys) {
    for (final k in keys) {
      final rawVal = map[k];
      if (rawVal == null) continue;
      final parsed = double.tryParse(rawVal.toString().trim());
      if (parsed != null && parsed >= 0) return parsed;
    }
    return 0.0;
  }

  int _extractDurationMinutes(
    Map<String, dynamic> map, {
    DateTime? startedAt,
    DateTime? completedAt,
  }) {
    final direct = _extractDouble(map, const [
      'trip_duration',
      'duration_minutes',
      'ride_duration',
      'duration',
    ]);
    if (direct > 0) return direct.round();
    if (startedAt != null && completedAt != null) {
      final diffMins = completedAt.difference(startedAt).inMinutes;
      if (diffMins > 0 && diffMins <= 1440) return diffMins;
    }
    final est = int.tryParse(
        (map['estimated_time'] ?? map['estimated_duration'])?.toString() ?? '');
    if (est != null && est > 0) return est;
    return 0;
  }

  CompletedTripEarning? _tripFromRawMap(
    Map<String, dynamic> rawMap, {
    bool requireCompletedStatus = true,
    DateTime? fallbackDate,
  }) {
    final nestedBooking = rawMap['booking'] is Map
        ? Map<String, dynamic>.from(rawMap['booking'] as Map)
        : (rawMap['booking_details'] is Map
            ? Map<String, dynamic>.from(rawMap['booking_details'] as Map)
            : null);
    final merged = nestedBooking != null
        ? <String, dynamic>{...nestedBooking, ...rawMap}
        : rawMap;

    final statusStr =
        (merged['status'] ?? merged['customer_status'] ?? '').toString();
    if (requireCompletedStatus && !_isCompletedStatus(statusStr)) {
      return null;
    }

    final dedupeRawId = merged['external_booking_id'] ??
        merged['booking_id'] ??
        (merged['booking'] is! Map ? merged['booking'] : null) ??
        merged['local_booking_id'] ??
        merged['id'] ??
        merged['trip_id'];
    final dedupeKey = dedupeRawId != null && dedupeRawId.toString().isNotEmpty
        ? 'trip_${dedupeRawId.toString()}'
        : 'trip_${merged['created_at']}_${merged['pickup_location']}_${merged['drop_location']}';

    final completedAt = _parseTimestamp(merged, const [
          'ride_completed_time',
          'completed_at',
          'delivered_at',
          'ended_at',
          'trip_date',
          'date',
          'updated_at',
          'created_at',
        ]) ??
        fallbackDate ??
        DateTime.now();

    final startedAt = _parseTimestamp(merged, const [
      'ride_started_time',
      'started_at',
      'pickup_time',
    ]);

    final pickupSender = merged['pickup_sender'] is Map
        ? Map<String, dynamic>.from(merged['pickup_sender'] as Map)
        : null;
    final dropReceiver = merged['drop_receiver'] is Map
        ? Map<String, dynamic>.from(merged['drop_receiver'] as Map)
        : null;

    final pickupRaw = (merged['pickup_location'] ??
            merged['pickup_address'] ??
            merged['pickup_city_state'] ??
            merged['pickup_city'] ??
            merged['origin'] ??
            pickupSender?['address'] ??
            '')
        .toString();
    final dropRaw = (merged['drop_location'] ??
            merged['delivery_location'] ??
            merged['drop_address'] ??
            merged['drop_city_state'] ??
            merged['drop_city'] ??
            merged['destination'] ??
            dropReceiver?['address'] ??
            '')
        .toString();

    final dist = _extractDouble(merged, const [
      'distance_travelled',
      'distance_km',
      'distance',
    ]);
    final remaining = _extractDouble(merged, const ['remaining_distance']);
    final effectiveDist = dist > 0 ? dist : remaining;

    final durationMins = _extractDurationMinutes(
      merged,
      startedAt: startedAt,
      completedAt: completedAt,
    );

    final earning = _extractDouble(merged, const [
      'net_earnings',
      'driver_earnings',
      'partner_payout',
      'net_amount',
      'earning',
      'earnings',
      'final_fare',
      'actual_fare',
      'total_amount',
      'fare',
      'amount',
      'gross_amount',
      'estimated_fare',
    ]);

    return CompletedTripEarning(
      dedupeKey: dedupeKey,
      pickupLocation: _formatLocationLabel(pickupRaw, 'Pickup Location'),
      dropLocation: _formatLocationLabel(dropRaw, 'Drop Location'),
      completedAt: completedAt,
      distanceKm: effectiveDist,
      durationMinutes: durationMins,
      earningAmount: earning,
      paymentMethod: _normalizePaymentMethod(merged),
      status: 'Completed',
    );
  }

  CompletedTripEarning _preferRicherTrip(
    CompletedTripEarning existing,
    CompletedTripEarning incoming,
  ) {
    return CompletedTripEarning(
      dedupeKey: existing.dedupeKey,
      pickupLocation: existing.pickupLocation != 'Pickup Location'
          ? existing.pickupLocation
          : incoming.pickupLocation,
      dropLocation: existing.dropLocation != 'Drop Location'
          ? existing.dropLocation
          : incoming.dropLocation,
      completedAt: incoming.completedAt.isAfter(existing.completedAt)
          ? incoming.completedAt
          : existing.completedAt,
      distanceKm:
          existing.distanceKm > 0 ? existing.distanceKm : incoming.distanceKm,
      durationMinutes: existing.durationMinutes > 0
          ? existing.durationMinutes
          : incoming.durationMinutes,
      earningAmount: incoming.earningAmount > 0
          ? incoming.earningAmount
          : existing.earningAmount,
      paymentMethod:
          incoming.paymentMethod.isNotEmpty ? incoming.paymentMethod : existing.paymentMethod,
      status: 'Completed',
    );
  }

  Future<EarningsDashboardData> _getPorterEarningsDashboardData({
    required DateTime selectedMonth,
    required DateTime selectedDate,
    bool isRider = false,
    bool isBlackbuck = false,
    bool isFleetOwner = false,
    dynamic driverId,
    int? userId,
  }) async {
    final dateStr = DateFormat('yyyy-MM-dd').format(selectedDate);
    final porterRes = isBlackbuck
        ? await _api.getBlackbuckEarnings(
            userId: userId!,
            month: selectedMonth.month,
            year: selectedMonth.year,
            date: dateStr,
          )
        : (isFleetOwner
            ? await _api.getFleetEarnings(
                fleetOwnerId: driverId,
                month: selectedMonth.month,
                year: selectedMonth.year,
                date: dateStr,
              )
            : (isRider
                ? await _api.getRiderEarnings(driverId: driverId)
                : await _api.getPorterEarnings(
                    driverId: driverId,
                    month: selectedMonth.month,
                    year: selectedMonth.year,
                    showAllMonth: true,
                  )));

    final Map<String, CompletedTripEarning> deduped = {};
    for (final rawTrip in porterRes.trips) {
      final statusVal = (rawTrip['status'] ?? '').toString().toLowerCase();
      if (statusVal == 'cancelled' ||
          statusVal == 'failed' ||
          statusVal == 'rejected') {
        continue;
      }
      final parsedTrip = _tripFromRawMap(
        rawTrip,
        requireCompletedStatus: false,
        fallbackDate: (isFleetOwner || isBlackbuck) ? selectedDate : null,
      );
      if (parsedTrip == null) continue;
      final existing = deduped[parsedTrip.dedupeKey];
      deduped[parsedTrip.dedupeKey] = existing != null
          ? _preferRicherTrip(existing, parsedTrip)
          : parsedTrip;
    }

    final monthlyTrips = deduped.values
        .where((t) =>
            t.completedAt.year == selectedMonth.year &&
            t.completedAt.month == selectedMonth.month)
        .toList()
      ..sort((a, b) => b.completedAt.compareTo(a.completedAt));

    final dailyTrips = monthlyTrips
        .where((t) => t.completedAt.day == selectedDate.day)
        .toList()
      ..sort((a, b) => b.completedAt.compareTo(a.completedAt));

    final monthlySummary = porterRes.monthlySummary;
    final matchesSelectedMonth = !isRider ||
        porterRes.filter.month == 0 ||
        (porterRes.filter.year == selectedMonth.year &&
            porterRes.filter.month == selectedMonth.month);
    final monthlyTotalFromTrips =
        monthlyTrips.fold<double>(0.0, (sum, t) => sum + t.earningAmount);
    final monthlyMinutesFromTrips =
        monthlyTrips.fold<int>(0, (sum, t) => sum + t.durationMinutes);

    final monthlyStats = PeriodEarningsStats(
      totalEarnings: matchesSelectedMonth &&
              (monthlySummary.totalEarnings > 0 || monthlyTrips.isEmpty)
          ? monthlySummary.totalEarnings
          : monthlyTotalFromTrips,
      tripsTaken: matchesSelectedMonth &&
              (monthlySummary.tripsTaken > 0 || monthlyTrips.isEmpty)
          ? monthlySummary.tripsTaken
          : monthlyTrips.length,
      totalMinutes: matchesSelectedMonth &&
              (monthlySummary.timeSpentMinutes > 0 || monthlyTrips.isEmpty)
          ? monthlySummary.timeSpentMinutes
          : monthlyMinutesFromTrips,
    );

    final dailySummary = porterRes.dailySummary;
    final matchesSelectedDate = dailySummary.date == dateStr ||
        (dailySummary.date.isEmpty && (isFleetOwner || isBlackbuck || isRider));
    final dailyTotalFromTrips =
        dailyTrips.fold<double>(0.0, (sum, t) => sum + t.earningAmount);
    final dailyMinutesFromTrips =
        dailyTrips.fold<int>(0, (sum, t) => sum + t.durationMinutes);

    final dailyStats = PeriodEarningsStats(
      totalEarnings: matchesSelectedDate
          ? (dailySummary.earnings > 0 || dailyTrips.isEmpty
              ? dailySummary.earnings
              : dailyTotalFromTrips)
          : dailyTotalFromTrips,
      tripsTaken: matchesSelectedDate
          ? (dailySummary.tripsTaken > 0 || dailyTrips.isEmpty
              ? dailySummary.tripsTaken
              : dailyTrips.length)
          : dailyTrips.length,
      totalMinutes: matchesSelectedDate
          ? (dailySummary.timeSpentMinutes > 0 || dailyTrips.isEmpty
              ? dailySummary.timeSpentMinutes
              : dailyMinutesFromTrips)
          : dailyMinutesFromTrips,
    );

    final summary = EarningsSummary(
      totalGross: monthlyStats.totalEarnings,
      netEarnings: monthlyStats.totalEarnings,
      commissionDeducted: 0.0,
      bonuses: 0.0,
      completedTrips: monthlyStats.tripsTaken,
      onlineHours: monthlyStats.totalMinutes / 60.0,
      todayEarnings: dailyStats.totalEarnings,
      weekEarnings: 0.0,
      monthEarnings: monthlyStats.totalEarnings,
    );

    return EarningsDashboardData(
      summary: summary,
      monthlyStats: monthlyStats,
      dailyStats: dailyStats,
      monthlyTrips: monthlyTrips,
      dailyTrips: dailyTrips,
    );
  }

  @override
  Future<EarningsDashboardData> getEarningsDashboardData({
    required DateTime selectedMonth,
    required DateTime selectedDate,
    bool isRider = false,
    bool isPorter = false,
    bool isBlackbuck = false,
    bool isFleetOwner = false,
    dynamic driverId,
    int? userId,
  }) async {
    if (isRider || isPorter || isBlackbuck || isFleetOwner) {
      return _getPorterEarningsDashboardData(
        selectedMonth: selectedMonth,
        selectedDate: selectedDate,
        isRider: isRider,
        isBlackbuck: isBlackbuck,
        isFleetOwner: isFleetOwner,
        driverId: driverId,
        userId: userId,
      );
    }
    final dateStr = DateFormat('yyyy-MM-dd').format(selectedDate);
    int primaryFailures = 0;

    Future<T?> safeFetch<T>(
      Future<T> Function() fn, {
      void Function()? onError,
    }) async {
      try {
        return await fn();
      } catch (_) {
        onError?.call();
        return null;
      }
    }

    final primaryResults = await Future.wait([
      safeFetch(
        () => _api.getEarningsSummary(
          month: selectedMonth.month,
          year: selectedMonth.year,
        ),
        onError: () => primaryFailures++,
      ),
      safeFetch(
        () => _api.getEarningsSummary(
          month: selectedMonth.month,
          year: selectedMonth.year,
          date: dateStr,
        ),
      ),
      safeFetch(
        () => _api.getEarnings(
          month: selectedMonth.month,
          year: selectedMonth.year,
        ),
        onError: () => primaryFailures++,
      ),
    ]);

    final monthlyApiSummary = primaryResults[0] as EarningsSummaryModel?;
    final dailyApiSummary = primaryResults[1] as EarningsSummaryModel?;
    final earningsRows =
        (primaryResults[2] as List<Map<String, dynamic>>?) ?? const [];

    final secondaryResults = await Future.wait([
      safeFetch(() => _api.getBookings()),
      safeFetch(() => _api.getRiderBookings()),
      safeFetch(() => _api.getParcelBookings()),
      safeFetch(() => _api.getTruckBookings()),
      safeFetch(() => _api.getTrips()),
    ]);

    final bookings = (secondaryResults[0] as List<BookingApiModel>?) ?? const [];
    final riderBookings =
        (secondaryResults[1] as List<BookingApiModel>?) ?? const [];
    final parcelBookings =
        (secondaryResults[2] as List<BookingApiModel>?) ?? const [];
    final truckBookings =
        (secondaryResults[3] as List<BookingApiModel>?) ?? const [];
    final trips = (secondaryResults[4] as List<TripApiModel>?) ?? const [];

    if (primaryFailures >= 2 &&
        bookings.isEmpty &&
        riderBookings.isEmpty &&
        parcelBookings.isEmpty &&
        truckBookings.isEmpty &&
        trips.isEmpty) {
      throw Exception('Unable to load earnings data from backend.');
    }

    final Map<String, CompletedTripEarning> deduped = {};

    void addCandidate(CompletedTripEarning? trip) {
      if (trip == null) return;
      final existing = deduped[trip.dedupeKey];
      deduped[trip.dedupeKey] =
          existing != null ? _preferRicherTrip(existing, trip) : trip;
    }

    for (final b in [
      ...bookings,
      ...riderBookings,
      ...parcelBookings,
      ...truckBookings,
    ]) {
      final raw = b.raw ?? b.toJson();
      addCandidate(_tripFromRawMap(raw, requireCompletedStatus: true));
    }

    for (final t in trips) {
      final raw = t.raw ?? <String, dynamic>{'id': t.id, 'status': t.status};
      addCandidate(_tripFromRawMap(raw, requireCompletedStatus: true));
    }

    for (final e in earningsRows) {
      final statusVal = (e['status'] ?? '').toString().toLowerCase();
      if (statusVal == 'cancelled' ||
          statusVal == 'failed' ||
          statusVal == 'rejected') {
        continue;
      }
      addCandidate(_tripFromRawMap(e, requireCompletedStatus: false));
    }

    final monthlyTrips = deduped.values
        .where((t) =>
            t.completedAt.year == selectedMonth.year &&
            t.completedAt.month == selectedMonth.month)
        .toList()
      ..sort((a, b) => b.completedAt.compareTo(a.completedAt));

    final dailyTrips = monthlyTrips
        .where((t) => t.completedAt.day == selectedDate.day)
        .toList()
      ..sort((a, b) => b.completedAt.compareTo(a.completedAt));

    final now = DateTime.now();
    final isCurrentMonth = selectedMonth.year == now.year &&
        selectedMonth.month == now.month;
    final isToday = isCurrentMonth && selectedDate.day == now.day;

    final monthlyTotalFromTrips =
        monthlyTrips.fold<double>(0.0, (sum, t) => sum + t.earningAmount);
    final monthlyMinutes =
        monthlyTrips.fold<int>(0, (sum, t) => sum + t.durationMinutes);

    final dailyTotalFromTrips =
        dailyTrips.fold<double>(0.0, (sum, t) => sum + t.earningAmount);
    final dailyMinutes =
        dailyTrips.fold<int>(0, (sum, t) => sum + t.durationMinutes);

    final useApiMonthlyFallback = monthlyTrips.isEmpty &&
        isCurrentMonth &&
        (monthlyApiSummary?.monthlyEarnings ?? 0) > 0;
    final useApiDailyFallback = dailyTrips.isEmpty &&
        isToday &&
        (dailyApiSummary?.todayEarnings ?? 0) > 0;

    final monthlyStats = PeriodEarningsStats(
      totalEarnings: useApiMonthlyFallback
          ? monthlyApiSummary!.monthlyEarnings
          : monthlyTotalFromTrips,
      tripsTaken: useApiMonthlyFallback
          ? monthlyApiSummary!.completedTrips
          : monthlyTrips.length,
      totalMinutes: monthlyMinutes,
    );

    final dailyStats = PeriodEarningsStats(
      totalEarnings: useApiDailyFallback
          ? dailyApiSummary!.todayEarnings
          : dailyTotalFromTrips,
      tripsTaken: dailyTrips.length,
      totalMinutes: dailyMinutes,
    );

    final summary = EarningsSummary(
      totalGross: monthlyApiSummary?.totalEarnings ?? monthlyStats.totalEarnings,
      netEarnings:
          monthlyApiSummary?.totalEarnings ?? monthlyStats.totalEarnings,
      commissionDeducted: 0.0,
      bonuses: 0.0,
      completedTrips: monthlyApiSummary?.completedTrips ?? monthlyTrips.length,
      onlineHours: monthlyMinutes / 60.0,
      todayEarnings: dailyApiSummary?.todayEarnings ?? dailyStats.totalEarnings,
      weekEarnings: monthlyApiSummary?.weeklyEarnings ?? 0.0,
      monthEarnings:
          monthlyApiSummary?.monthlyEarnings ?? monthlyStats.totalEarnings,
    );

    return EarningsDashboardData(
      summary: summary,
      monthlyStats: monthlyStats,
      dailyStats: dailyStats,
      monthlyTrips: monthlyTrips,
      dailyTrips: dailyTrips,
    );
  }
}
