import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/cooli_card.dart';
import '../../../models/models.dart';
import '../../../providers/providers.dart';

class EarningsDashboardScreen extends ConsumerStatefulWidget {
  const EarningsDashboardScreen({super.key});

  @override
  ConsumerState<EarningsDashboardScreen> createState() =>
      _EarningsDashboardScreenState();
}

class _EarningsDashboardScreenState
    extends ConsumerState<EarningsDashboardScreen> {
  String _formatAmount(double value, {bool alwaysDecimals = false}) {
    if (alwaysDecimals || value.truncateToDouble() != value) {
      return '₹${NumberFormat('#,##0.00', 'en_IN').format(value)}';
    }
    return '₹${NumberFormat('#,##0', 'en_IN').format(value)}';
  }

  String _formatDuration(int totalMinutes) {
    if (totalMinutes <= 0) return '0m';
    final hours = totalMinutes ~/ 60;
    final mins = totalMinutes % 60;
    if (hours == 0) return '${mins}m';
    if (mins == 0) return '${hours}h 0m';
    return '${hours}h ${mins}m';
  }

  String _formatTripDuration(int totalMinutes) {
    if (totalMinutes <= 0) return '0 min';
    if (totalMinutes < 60) return '$totalMinutes min';
    return _formatDuration(totalMinutes);
  }

  Future<void> _showMonthYearPicker(DateTime currentMonth) async {
    int pickerYear = currentMonth.year;
    final selectedMonth = await showModalBottomSheet<DateTime>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Container(
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.cardBorder,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Select Month & Year',
                              style: AppTextStyles.titleMedium
                                  .copyWith(fontWeight: FontWeight.w800),
                              maxLines: 1,
                              softWrap: false,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 34,
                              minHeight: 34,
                            ),
                            onPressed: () =>
                                setModalState(() => pickerYear -= 1),
                            icon: const Icon(Icons.chevron_left_rounded,
                                color: AppColors.textPrimary),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Text(
                              '$pickerYear',
                              style: AppTextStyles.titleMedium.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColors.primaryBlue,
                              ),
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 34,
                              minHeight: 34,
                            ),
                            onPressed: () =>
                                setModalState(() => pickerYear += 1),
                            icon: const Icon(Icons.chevron_right_rounded,
                                color: AppColors.textPrimary),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: 12,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 2.35,
                    ),
                    itemBuilder: (context, idx) {
                      final monthNum = idx + 1;
                      final isSelected = pickerYear == currentMonth.year &&
                          monthNum == currentMonth.month;
                      final label = DateFormat('MMM')
                          .format(DateTime(pickerYear, monthNum));
                      return InkWell(
                        onTap: () => Navigator.of(ctx)
                            .pop(DateTime(pickerYear, monthNum)),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primaryBlue
                                : AppColors.surfaceMuted,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.primaryBlue
                                  : AppColors.cardBorder,
                            ),
                          ),
                          child: Text(
                            label,
                            style: AppTextStyles.bodySmall.copyWith(
                              fontWeight: FontWeight.w700,
                              color: isSelected
                                  ? AppColors.textWhite
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    if (selectedMonth != null && mounted) {
      await ref
          .read(earningsNotifierProvider.notifier)
          .selectMonth(selectedMonth);
    }
  }

  Future<void> _showDatePickerWithinMonth(
    DateTime selectedMonth,
    DateTime selectedDate,
  ) async {
    final firstDay = DateTime(selectedMonth.year, selectedMonth.month, 1);
    final lastDay = DateTime(selectedMonth.year, selectedMonth.month + 1, 0);
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: firstDay,
      lastDate: lastDay,
    );
    if (picked != null && mounted) {
      await ref.read(earningsNotifierProvider.notifier).selectDate(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(earningsNotifierProvider);
    final selectedMonth = state.selectedMonth;
    final selectedDate = state.selectedDate;
    final daysInMonth =
        DateTime(selectedMonth.year, selectedMonth.month + 1, 0).day;
    final canGoPrevDay = selectedDate.day > 1;
    final canGoNextDay = selectedDate.day < daysInMonth;

    return AppScaffold(
      safeAreaTop: false,
      body: Column(
        children: [
          _buildAppBar(selectedMonth, state.isLoading),
          if (state.isLoading)
            const LinearProgressIndicator(
              minHeight: 2.5,
              backgroundColor: AppColors.infoLight,
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryBlue),
            ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primaryBlue,
              onRefresh: () =>
                  ref.read(earningsNotifierProvider.notifier).loadEarnings(),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 108),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (state.error != null) ...[
                      _buildErrorBanner(state.error!),
                      const SizedBox(height: 12),
                    ],
                    _buildMonthlySummaryCards(
                      state.monthlyStats,
                      selectedMonth,
                    ),
                    const SizedBox(height: 14),
                    _buildDailyNavigatorAndSummary(
                      selectedMonth: selectedMonth,
                      selectedDate: selectedDate,
                      dailyStats: state.dailyStats,
                      canGoPrevDay: canGoPrevDay,
                      canGoNextDay: canGoNextDay,
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Trip Details (${state.dailyTrips.length} ${state.dailyTrips.length == 1 ? 'Trip' : 'Trips'})',
                          style: AppTextStyles.titleMedium.copyWith(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        if (state.isLoading)
                          const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.primaryBlue,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (state.isLoading && state.dailyTrips.isEmpty)
                      _buildLoadingCard()
                    else if (state.dailyTrips.isEmpty)
                      _buildEmptyTripsCard()
                    else
                      ...state.dailyTrips.map(_buildTripCard),
                    const SizedBox(height: 6),
                    _buildCompletedInfoFooter(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar(DateTime selectedMonth, bool isLoading) {
    final monthLabel = DateFormat('MMM yyyy').format(selectedMonth);
    return Container(
      decoration: const BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 12, 14),
          child: Row(
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                icon: const Icon(Icons.arrow_back_rounded,
                    color: AppColors.textWhite),
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/home');
                  }
                },
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'My Earnings',
                      style: AppTextStyles.headline.copyWith(
                        color: AppColors.textWhite,
                        fontWeight: FontWeight.w800,
                        fontSize: 20,
                      ),
                      maxLines: 1,
                      softWrap: false,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 32),
                icon: const Icon(Icons.chevron_left_rounded,
                    color: AppColors.textWhite, size: 22),
                onPressed: isLoading
                    ? null
                    : () => ref
                        .read(earningsNotifierProvider.notifier)
                        .selectMonth(DateTime(
                            selectedMonth.year, selectedMonth.month - 1)),
              ),
              InkWell(
                onTap: () => _showMonthYearPicker(selectedMonth),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: AppColors.softShadow,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.calendar_month_rounded,
                        size: 16,
                        color: AppColors.primaryBlue,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        monthLabel,
                        style: AppTextStyles.captionBold.copyWith(
                          color: AppColors.textPrimary,
                          fontSize: 12.5,
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 32),
                icon: const Icon(Icons.chevron_right_rounded,
                    color: AppColors.textWhite, size: 22),
                onPressed: isLoading
                    ? null
                    : () => ref
                        .read(earningsNotifierProvider.notifier)
                        .selectMonth(DateTime(
                            selectedMonth.year, selectedMonth.month + 1)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorBanner(String message) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.errorLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.error.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded,
              color: AppColors.error, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.caption.copyWith(
                color: AppColors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () =>
                ref.read(earningsNotifierProvider.notifier).loadEarnings(),
            child: const Text(
              'RETRY',
              style: TextStyle(
                color: AppColors.error,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthlySummaryCards(
    PeriodEarningsStats stats,
    DateTime selectedMonth,
  ) {
    final monthYearText = DateFormat('MMMM yyyy').format(selectedMonth);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CooliCard(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.successLight,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.account_balance_wallet_rounded,
                  size: 28,
                  color: AppColors.success,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Earnings',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _formatAmount(stats.totalEarnings, alwaysDecimals: true),
                        style: AppTextStyles.numberDisplayLarge.copyWith(
                          color: AppColors.success,
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      monthYearText,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 340;
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _MonthlySummaryCard(
                      icon: Icons.directions_car_rounded,
                      iconBg: AppColors.infoLight,
                      iconColor: AppColors.primaryBlue,
                      label: 'Trips Taken',
                      value: '${stats.tripsTaken}',
                      valueColor: AppColors.textPrimary,
                      compact: compact,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MonthlySummaryCard(
                      icon: Icons.access_time_filled_rounded,
                      iconBg: AppColors.successLight,
                      iconColor: AppColors.success,
                      label: 'Time Spent',
                      value: _formatDuration(stats.totalMinutes),
                      valueColor: AppColors.textPrimary,
                      compact: compact,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildDailyNavigatorAndSummary({
    required DateTime selectedMonth,
    required DateTime selectedDate,
    required PeriodEarningsStats dailyStats,
    required bool canGoPrevDay,
    required bool canGoNextDay,
  }) {
    final fullDate = DateFormat('EEEE, MMMM d').format(selectedDate);
    final shortWeekday = DateFormat('EEE').format(selectedDate);

    return CooliCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: canGoPrevDay
                    ? () => ref
                        .read(earningsNotifierProvider.notifier)
                        .selectDate(
                            selectedDate.subtract(const Duration(days: 1)))
                    : null,
                icon: Icon(
                  Icons.chevron_left_rounded,
                  size: 26,
                  color: canGoPrevDay
                      ? AppColors.textPrimary
                      : AppColors.textTertiary.withOpacity(0.45),
                ),
              ),
              Expanded(
                child: InkWell(
                  onTap: () =>
                      _showDatePickerWithinMonth(selectedMonth, selectedDate),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      children: [
                        Text(
                          fullDate,
                          style: AppTextStyles.titleMedium.copyWith(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '($shortWeekday)',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              IconButton(
                onPressed: canGoNextDay
                    ? () => ref
                        .read(earningsNotifierProvider.notifier)
                        .selectDate(selectedDate.add(const Duration(days: 1)))
                    : null,
                icon: Icon(
                  Icons.chevron_right_rounded,
                  size: 26,
                  color: canGoNextDay
                      ? AppColors.textPrimary
                      : AppColors.textTertiary.withOpacity(0.45),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.successLight.withOpacity(0.45),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _DailySummaryColumn(
                    label: 'Earnings',
                    value: _formatAmount(dailyStats.totalEarnings),
                    valueColor: AppColors.success,
                  ),
                ),
                _verticalDivider(),
                Expanded(
                  child: _DailySummaryColumn(
                    icon: Icons.access_time_rounded,
                    iconColor: AppColors.success,
                    label: 'Time Spent',
                    value: _formatDuration(dailyStats.totalMinutes),
                    valueColor: AppColors.textPrimary,
                  ),
                ),
                _verticalDivider(),
                Expanded(
                  child: _DailySummaryColumn(
                    icon: Icons.directions_car_rounded,
                    iconColor: AppColors.primaryBlue,
                    label: 'Trips Taken',
                    value: '${dailyStats.tripsTaken}',
                    valueColor: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _verticalDivider() {
    return Container(
      width: 1,
      height: 36,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      color: AppColors.cardBorder,
    );
  }

  Widget _buildTripCard(CompletedTripEarning trip) {
    final dateStr = DateFormat('MMM d, hh:mm a').format(trip.completedAt);
    final distStr = trip.distanceKm > 0
        ? '${trip.distanceKm.toStringAsFixed(1)} km'
        : '0.0 km';
    final durStr = _formatTripDuration(trip.durationMinutes);
    final isCash = trip.paymentMethod.toLowerCase() == 'cash';
    final isWallet = trip.paymentMethod.toLowerCase() == 'wallet';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: CooliCard(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Pickup & Drop Locations with visual connector
            Expanded(
              flex: 11,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        size: 16,
                        color: AppColors.success,
                      ),
                      Container(
                        width: 1.5,
                        height: 18,
                        margin: const EdgeInsets.symmetric(vertical: 2),
                        color: AppColors.cardBorder,
                      ),
                      const Icon(
                        Icons.location_on_rounded,
                        size: 16,
                        color: AppColors.error,
                      ),
                    ],
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          trip.pickupLocation,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 2),
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            size: 12,
                            color: AppColors.textTertiary,
                          ),
                        ),
                        Text(
                          trip.dropLocation,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Trip Information: date/time + distance + duration
            Expanded(
              flex: 10,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: 13,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          dateStr,
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 11.5,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.route_outlined,
                        size: 13,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '$distStr • $durStr',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                            fontSize: 11.5,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Payment Information: earning, method, Completed status
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _formatAmount(trip.earningAmount),
                  style: AppTextStyles.titleMedium.copyWith(
                    color: AppColors.success,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isCash
                          ? Icons.payments_outlined
                          : (isWallet
                              ? Icons.account_balance_wallet_outlined
                              : Icons.qr_code_2_rounded),
                      size: 13,
                      color: isCash ? AppColors.success : AppColors.primaryBlue,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      trip.paymentMethod,
                      style: AppTextStyles.captionBold.copyWith(
                        color: AppColors.textPrimary,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.successLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        size: 12,
                        color: AppColors.success,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        trip.status,
                        style: AppTextStyles.captionBold.copyWith(
                          color: AppColors.success,
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingCard() {
    return CooliCard(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
      child: const Center(
        child: CircularProgressIndicator(
          color: AppColors.primaryBlue,
        ),
      ),
    );
  }

  Widget _buildEmptyTripsCard() {
    return CooliCard(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
      child: Center(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: const BoxDecoration(
                color: AppColors.surfaceMuted,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.directions_car_outlined,
                size: 30,
                color: AppColors.textTertiary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'No trips completed on this day',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompletedInfoFooter() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.successLight.withOpacity(0.55),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_rounded,
            size: 18,
            color: AppColors.success,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Only completed trips are shown.',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthlySummaryCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String label;
  final String value;
  final Color valueColor;
  final bool compact;

  const _MonthlySummaryCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.valueColor,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return CooliCard(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: 12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textSecondary,
              fontSize: compact ? 10.5 : 11.5,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AppTextStyles.titleMedium.copyWith(
                color: valueColor,
                fontWeight: FontWeight.w900,
                fontSize: compact ? 14 : 16,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DailySummaryColumn extends StatelessWidget {
  final IconData? icon;
  final Color? iconColor;
  final String label;
  final String value;
  final Color valueColor;

  const _DailySummaryColumn({
    this.icon,
    this.iconColor,
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: iconColor ?? AppColors.primaryBlue),
                const SizedBox(width: 4),
              ],
              Text(
                value,
                style: AppTextStyles.titleMedium.copyWith(
                  color: valueColor,
                  fontWeight: FontWeight.w900,
                  fontSize: 17,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(
            color: AppColors.textSecondary,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
