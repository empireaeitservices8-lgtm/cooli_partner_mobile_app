import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../services/user_preferences_service.dart';
import 'app_providers.dart';
import 'partner_provider.dart';

enum EarningsTimePeriod {
  today,
  week,
  month,
}

const _emptyEarningsSummary = EarningsSummary(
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

class EarningsState {
  final EarningsSummary summary;
  final List<DailyChartDataPoint> chartPoints;
  final List<EarningsTransaction> transactions;
  final EarningsTimePeriod selectedPeriod;
  final DateTime selectedMonth;
  final DateTime selectedDate;
  final PeriodEarningsStats monthlyStats;
  final PeriodEarningsStats dailyStats;
  final List<CompletedTripEarning> monthlyTrips;
  final List<CompletedTripEarning> dailyTrips;
  final bool isLoading;
  final String? error;

  const EarningsState({
    required this.summary,
    required this.selectedMonth,
    required this.selectedDate,
    this.chartPoints = const [],
    this.transactions = const [],
    this.selectedPeriod = EarningsTimePeriod.today,
    this.monthlyStats = const PeriodEarningsStats(),
    this.dailyStats = const PeriodEarningsStats(),
    this.monthlyTrips = const [],
    this.dailyTrips = const [],
    this.isLoading = false,
    this.error,
  });

  EarningsState copyWith({
    EarningsSummary? summary,
    List<DailyChartDataPoint>? chartPoints,
    List<EarningsTransaction>? transactions,
    EarningsTimePeriod? selectedPeriod,
    DateTime? selectedMonth,
    DateTime? selectedDate,
    PeriodEarningsStats? monthlyStats,
    PeriodEarningsStats? dailyStats,
    List<CompletedTripEarning>? monthlyTrips,
    List<CompletedTripEarning>? dailyTrips,
    bool? isLoading,
    String? error,
  }) {
    return EarningsState(
      summary: summary ?? this.summary,
      chartPoints: chartPoints ?? this.chartPoints,
      transactions: transactions ?? this.transactions,
      selectedPeriod: selectedPeriod ?? this.selectedPeriod,
      selectedMonth: selectedMonth ?? this.selectedMonth,
      selectedDate: selectedDate ?? this.selectedDate,
      monthlyStats: monthlyStats ?? this.monthlyStats,
      dailyStats: dailyStats ?? this.dailyStats,
      monthlyTrips: monthlyTrips ?? this.monthlyTrips,
      dailyTrips: dailyTrips ?? this.dailyTrips,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class EarningsNotifier extends StateNotifier<EarningsState> {
  final Ref ref;

  EarningsNotifier(this.ref) : super(_initialState()) {
    ref.listen<PartnerState>(partnerNotifierProvider, (prev, next) {
      if (prev?.partner.id != next.partner.id ||
          prev?.partner.role != next.partner.role) {
        loadEarnings();
      }
    });
    loadEarnings();
  }

  static EarningsState _initialState() {
    final now = DateTime.now();
    return EarningsState(
      summary: _emptyEarningsSummary,
      selectedMonth: DateTime(now.year, now.month),
      selectedDate: DateTime(now.year, now.month, now.day),
    );
  }

  static DateTime _clampDateToMonth(DateTime date, DateTime month) {
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final clampedDay = date.day.clamp(1, daysInMonth);
    return DateTime(month.year, month.month, clampedDay);
  }

  Future<void> loadEarnings() async {
    final targetMonth = state.selectedMonth;
    final targetDate = state.selectedDate;
    state = state.copyWith(isLoading: true, error: null);
    try {
      final partner = ref.read(partnerNotifierProvider).partner;
      final repo = ref.read(earningsRepositoryProvider);
      int? userId;
      if (partner.role == PartnerRole.truckDriver) {
        final savedAuth = await UserPreferencesService.getSavedAuthDetails();
        userId = int.tryParse(savedAuth['user_id']?.toString() ?? '');
        userId ??=
            (await ref.read(driverApiRepositoryProvider).getDriverProfile())
                .userId;
        if (userId == null) {
          throw Exception('BlackBuck user ID not found. Please log in again.');
        }
      }
      final dashboard = await repo.getEarningsDashboardData(
        selectedMonth: targetMonth,
        selectedDate: targetDate,
        isRider: partner.role == PartnerRole.rider,
        isPorter: partner.role == PartnerRole.porter,
        isBlackbuck: partner.role == PartnerRole.truckDriver,
        isFleetOwner: partner.role == PartnerRole.fleetOwner,
        driverId: partner.id,
        userId: userId,
      );
      if (!mounted ||
          state.selectedMonth != targetMonth ||
          state.selectedDate != targetDate) {
        return;
      }
      state = state.copyWith(
        summary: dashboard.summary,
        monthlyStats: dashboard.monthlyStats,
        dailyStats: dashboard.dailyStats,
        monthlyTrips: dashboard.monthlyTrips,
        dailyTrips: dashboard.dailyTrips,
        isLoading: false,
        error: null,
      );
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        error: 'Could not fetch earnings from server. Please try again.',
      );
    }
  }

  Future<void> selectMonth(DateTime month) async {
    final normalizedMonth = DateTime(month.year, month.month);
    final now = DateTime.now();
    final nextDate =
        (normalizedMonth.year == now.year && normalizedMonth.month == now.month)
            ? DateTime(now.year, now.month, now.day)
            : _clampDateToMonth(state.selectedDate, normalizedMonth);
    state = state.copyWith(
      selectedMonth: normalizedMonth,
      selectedDate: nextDate,
    );
    await loadEarnings();
  }

  Future<void> selectDate(DateTime date) async {
    final clamped = _clampDateToMonth(date, state.selectedMonth);
    final filteredDaily = state.monthlyTrips
        .where((t) => t.completedAt.day == clamped.day)
        .toList()
      ..sort((a, b) => b.completedAt.compareTo(a.completedAt));
    final dailyTotal =
        filteredDaily.fold<double>(0.0, (sum, t) => sum + t.earningAmount);
    final dailyMinutes =
        filteredDaily.fold<int>(0, (sum, t) => sum + t.durationMinutes);
    state = state.copyWith(
      selectedDate: clamped,
      dailyTrips: filteredDaily,
      dailyStats: PeriodEarningsStats(
        totalEarnings: dailyTotal,
        tripsTaken: filteredDaily.length,
        totalMinutes: dailyMinutes,
      ),
    );
    await loadEarnings();
  }

  void selectPeriod(EarningsTimePeriod period) {
    state = state.copyWith(selectedPeriod: period);
  }
}

final earningsNotifierProvider =
    StateNotifierProvider<EarningsNotifier, EarningsState>((ref) {
  return EarningsNotifier(ref);
});
