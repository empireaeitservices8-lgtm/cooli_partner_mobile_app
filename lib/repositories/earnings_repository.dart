import '../models/models.dart';
import 'api/driver_api_repository.dart';

abstract class EarningsRepository {
  Future<EarningsSummary> getEarningsSummary();
  Future<List<DailyChartDataPoint>> getChartData();
  Future<List<EarningsTransaction>> getTransactions();
  Future<EarningsTransaction?> getTransactionById(String id);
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
}
