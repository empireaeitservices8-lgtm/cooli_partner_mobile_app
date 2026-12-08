import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../providers/providers.dart';

class RideCompletedScreen extends ConsumerStatefulWidget {
  const RideCompletedScreen({super.key});

  @override
  ConsumerState<RideCompletedScreen> createState() =>
      _RideCompletedScreenState();
}

class _RideCompletedScreenState extends ConsumerState<RideCompletedScreen> {
  static const Color _emerald = Color(0xFF128A43);
  int _selectedRating = 0;
  bool _isNavigatingHome = false;

  String _formatFare(double amount) {
    if ((amount - amount.roundToDouble()).abs() < 0.01) {
      return amount.toStringAsFixed(0);
    }
    return amount.toStringAsFixed(2);
  }

  String _formatDuration(int totalMinutes) {
    final safeMinutes = totalMinutes > 0 ? totalMinutes : 0;
    if (safeMinutes >= 60) {
      final hrs = safeMinutes ~/ 60;
      final mins = safeMinutes % 60;
      return mins > 0 ? '$hrs hr $mins min' : '$hrs hr';
    }
    return '$safeMinutes min';
  }

  Future<void> _onShowQrTap() async {
    final qr = await ref.read(rideNotifierProvider.notifier).fetchPaymentQr();
    if (!mounted) return;

    if (qr == null || qr.effectiveQrContent.isEmpty) {
      final err = ref.read(rideNotifierProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err != null && err.isNotEmpty
              ? err
              : 'Payment QR is unavailable for this booking.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final displayAmount = qr.amountStr.isNotEmpty
        ? qr.amountStr
        : qr.amount.toStringAsFixed(2);

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Scan & Pay QR',
              style:
                  AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.w800),
            ),
            if (qr.referenceId.isNotEmpty)
              Text(
                qr.referenceId,
                style: AppTextStyles.captionBold
                    .copyWith(color: AppColors.textSecondary),
              ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '₹$displayAmount',
              style: AppTextStyles.numberDisplayLarge.copyWith(
                color: AppColors.primaryBlue,
                fontSize: 28,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: QrImageView(
                data: qr.effectiveQrContent,
                version: QrVersions.auto,
                size: 210,
                backgroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            if (qr.upiId.isNotEmpty)
              Text(
                'UPI ID: ${qr.upiId}',
                style: AppTextStyles.captionBold
                    .copyWith(color: AppColors.textPrimary),
              ),
            const SizedBox(height: 4),
            Text(
              'Status: ${qr.isPaid ? 'PAID' : qr.paymentStatus.toUpperCase()}',
              style: AppTextStyles.caption.copyWith(
                color: qr.isPaid ? AppColors.success : AppColors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('CLOSE'),
          ),
        ],
      ),
    );
  }

  Future<void> _onBackToHome() async {
    if (_isNavigatingHome) return;
    setState(() => _isNavigatingHome = true);
    try {
      if (_selectedRating > 0) {
        await ref
            .read(rideNotifierProvider.notifier)
            .ratePassenger(_selectedRating.toDouble(), null);
      }
    } catch (_) {}
    if (!mounted) return;
    ref.read(rideNotifierProvider.notifier).clearActiveRide();
    ref.read(jobsNotifierProvider.notifier).loadJobs();
    context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final rideState = ref.watch(rideNotifierProvider);
    final ride = rideState.ride;
    final completeRes = rideState.lastCompleteResponse;
    final paymentQr = rideState.lastPaymentQr ?? completeRes?.paymentQr;

    final double totalFare = (completeRes != null && completeRes.finalAmount > 0)
        ? completeRes.finalAmount
        : (ride?.totalFare ?? ride?.netEarnings ?? 0.0);
    final double distanceKm = ride?.distanceKm ?? 0.0;

    int durationMins = ride?.durationMinutes ?? 0;
    if (ride?.startedAt != null && ride?.endedAt != null) {
      final elapsed = ride!.endedAt!.difference(ride.startedAt!).inMinutes;
      if (elapsed > 0) durationMins = elapsed;
    }

    final pickupText = ride != null
        ? (ride.pickup.title.isNotEmpty ? ride.pickup.title : ride.pickup.address)
        : '-';
    final destinationText = ride != null
        ? (ride.dropoff.title.isNotEmpty
            ? ride.dropoff.title
            : ride.dropoff.address)
        : '-';

    final rawStatus = (paymentQr?.isPaid == true)
        ? 'paid'
        : (paymentQr?.paymentStatus ?? completeRes?.paymentStatus ?? 'paid')
            .toLowerCase();
    final isPaid = rawStatus == 'paid' || rawStatus == 'completed';
    final statusText = isPaid
        ? 'Paid'
        : (rawStatus.isEmpty
            ? 'Pending'
            : '${rawStatus[0].toUpperCase()}${rawStatus.substring(1)}');

    return AppScaffold(
      backgroundColor: const Color(0xFFF6F8FA),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            children: [
              // Celebration Checkmark with Confetti
              SizedBox(
                height: 118,
                width: 220,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Positioned.fill(
                      child: CustomPaint(
                        painter: _ConfettiPainter(),
                      ),
                    ),
                    Container(
                      width: 78,
                      height: 78,
                      decoration: const BoxDecoration(
                        color: _emerald,
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.check_rounded,
                          color: Colors.white,
                          size: 46,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Trip completed!',
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF111827),
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Great job! You completed the trip successfully.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  color: Color(0xFF4B5563),
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 22),

              // Trip Details Card
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Total Fare Row
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 16),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.directions_car_filled_rounded,
                            color: Color(0xFF1F2937),
                            size: 26,
                          ),
                          const SizedBox(width: 14),
                          const Text(
                            'Total Fare',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF1F2937),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '₹${_formatFare(totalFare)}',
                            style: const TextStyle(
                              fontSize: 23,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF111827),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: Color(0xFFE5E7EB)),

                    // Pickup & Destination Route Block
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Column(
                            children: [
                              const SizedBox(height: 6),
                              Container(
                                width: 12,
                                height: 12,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF22A06B),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(
                                height: 34,
                                width: 2,
                                child: CustomPaint(
                                  painter: _DashedLinePainter(),
                                ),
                              ),
                              const Icon(
                                Icons.location_on_rounded,
                                color: Color(0xFFDC2626),
                                size: 20,
                              ),
                            ],
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Pickup Location',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF6B7280),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  pickupText,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF111827),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                const Text(
                                  'Destination',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF6B7280),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  destinationText,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF111827),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: Color(0xFFE5E7EB)),

                    // Distance Travelled & Trip Duration
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 14),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.edit_road_rounded,
                                size: 20,
                                color: Color(0xFF4B5563),
                              ),
                              const SizedBox(width: 14),
                              const Text(
                                'Distance Travelled',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Color(0xFF374151),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                '${distanceKm.toStringAsFixed(1)} km',
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF111827),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              const Icon(
                                Icons.access_time_rounded,
                                size: 20,
                                color: Color(0xFF4B5563),
                              ),
                              const SizedBox(width: 14),
                              const Text(
                                'Trip Duration',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Color(0xFF374151),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                _formatDuration(durationMins),
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF111827),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: Color(0xFFE5E7EB)),

                    // Payment Method & Payment Status (tap to open UPI Payment QR)
                    InkWell(
                      onTap: _onShowQrTap,
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(18),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 14),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.credit_card_rounded,
                                  size: 20,
                                  color: Color(0xFF4B5563),
                                ),
                                const SizedBox(width: 14),
                                const Text(
                                  'Payment Method',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Color(0xFF374151),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const Spacer(),
                                const Text(
                                  'UPI',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF111827),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.play_arrow_rounded,
                                  size: 18,
                                  color: Color(0xFFE67E22),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                const Icon(
                                  Icons.check_circle_rounded,
                                  size: 20,
                                  color: _emerald,
                                ),
                                const SizedBox(width: 14),
                                const Text(
                                  'Payment Status',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Color(0xFF374151),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const Spacer(),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: isPaid
                                        ? const Color(0xFFDCFCE7)
                                        : const Color(0xFFFEF3C7),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    statusText,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: isPaid
                                          ? const Color(0xFF15803D)
                                          : const Color(0xFFB45309),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Rate Your Passenger Card
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFDDF0E4), Color(0xFFEFF8F2)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    const Text(
                      'Rate Your Passenger',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (index) {
                        final starValue = index + 1;
                        final isSelected = starValue <= _selectedRating;
                        return InkWell(
                          onTap: () {
                            setState(() => _selectedRating = starValue);
                          },
                          borderRadius: BorderRadius.circular(20),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 5),
                            child: Icon(
                              isSelected
                                  ? Icons.star_rounded
                                  : Icons.star_border_rounded,
                              size: 32,
                              color: isSelected
                                  ? const Color(0xFFF5B400)
                                  : const Color(0xFF9CA3AF),
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Your rating helps us improve the service',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF4B5563),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Back to Home Button
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: _isNavigatingHome ? null : _onBackToHome,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _emerald,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: _isNavigatingHome
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.home_rounded, size: 22),
                  label: const Text(
                    'Back to Home',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  const _DashedLinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF9CA3AF)
      ..strokeWidth = 1.6;
    const dashHeight = 4.0;
    const dashSpace = 4.0;
    double startY = 2;
    while (startY < size.height) {
      canvas.drawLine(
        Offset(size.width / 2, startY),
        Offset(size.width / 2, (startY + dashHeight).clamp(0, size.height)),
        paint,
      );
      startY += dashHeight + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ConfettiPainter extends CustomPainter {
  const _ConfettiPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const pieces = [
      (Offset(18, 22), -0.45, Color(0xFF34A853), Size(10, 5)),
      (Offset(46, 14), 0.35, Color(0xFFF6C343), Size(8, 4)),
      (Offset(38, 52), -0.30, Color(0xFFA7F3D0), Size(8, 4)),
      (Offset(26, 86), -0.55, Color(0xFF6EE7B7), Size(9, 4)),
      (Offset(64, 92), 0.25, Color(0xFFFDE68A), Size(9, 4)),
      (Offset(174, 16), 0.55, Color(0xFF22A06B), Size(10, 5)),
      (Offset(154, 46), 0.25, Color(0xFFFDE68A), Size(8, 4)),
      (Offset(196, 48), 0.30, Color(0xFF6EE7B7), Size(10, 5)),
      (Offset(176, 84), -0.40, Color(0xFFF6C343), Size(9, 4)),
      (Offset(202, 74), -0.60, Color(0xFF86EFAC), Size(9, 4)),
    ];

    for (final (pos, angle, color, rectSize) in pieces) {
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(angle);
      final paint = Paint()..color = color;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: rectSize.width,
            height: rectSize.height,
          ),
          const Radius.circular(1.5),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
