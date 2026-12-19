import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../providers/providers.dart';

class BidSubmittedSuccessScreen extends ConsumerWidget {
  final double bidAmount;

  const BidSubmittedSuccessScreen({
    super.key,
    required this.bidAmount,
  });

  String get _formattedAmount => bidAmount == bidAmount.roundToDouble()
      ? bidAmount.toStringAsFixed(0)
      : bidAmount.toStringAsFixed(2);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _CornerWavesPainter(),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isCompact = constraints.maxHeight < 640;
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 26,
                          vertical: 24,
                        ),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 400),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _SuccessBadgeIllustration(
                                size: isCompact ? 128 : 148,
                              ),
                              SizedBox(height: isCompact ? 16 : 24),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 22,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.successLight.withOpacity(0.85),
                                  borderRadius: BorderRadius.circular(30),
                                ),
                                child: Text(
                                  'Bid Submitted ',
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.headline.copyWith(
                                    fontSize: isCompact ? 15 : 16,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  '₹$_formattedAmount',
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.numberDisplayLarge.copyWith(
                                    fontSize: isCompact ? 21 : 23,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.darkBlue,
                                    letterSpacing: -0.6,
                                  ),
                                ),
                              ),
                              SizedBox(height: isCompact ? 28 : 38),
                              _PillActionButton(
                                label: 'VIEW',
                                icon: Icons.gavel_rounded,
                                isPrimary: true,
                                onPressed: () {
                                  ref
                                      .read(bookingsRequestedSubTabProvider
                                          .notifier)
                                      .state = 3;
                                  context.go('/bookings?tab=3');
                                },
                              ),
                              const SizedBox(height: 14),
                              _PillActionButton(
                                label: 'BACK TO BOOKINGS',
                                icon: Icons.storefront_outlined,
                                isPrimary: false,
                                onPressed: () {
                                  if (context.canPop()) {
                                    context.pop();
                                  } else {
                                    context.go('/bookings');
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SuccessBadgeIllustration extends StatelessWidget {
  final double size;

  const _SuccessBadgeIllustration({required this.size});

  @override
  Widget build(BuildContext context) {
    final outerCircle = size * 0.72;
    final middleCircle = size * 0.58;
    final innerCircle = size * 0.45;
    final iconSize = size * 0.27;

    return SizedBox(
      width: size * 1.25,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _CelebrationAccentsPainter(),
            ),
          ),
          Container(
            width: outerCircle,
            height: outerCircle,
            decoration: BoxDecoration(
              color: AppColors.successLight.withOpacity(0.55),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Container(
                width: middleCircle,
                height: middleCircle,
                decoration: BoxDecoration(
                  color: AppColors.successLight,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Container(
                    width: innerCircle,
                    height: innerCircle,
                    decoration: const BoxDecoration(
                      color: Color(0xFF00AD50),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: iconSize,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PillActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isPrimary;
  final VoidCallback onPressed;

  const _PillActionButton({
    required this.label,
    required this.icon,
    required this.isPrimary,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final fgColor = isPrimary ? Colors.white : AppColors.darkBlue;
    final dividerColor = isPrimary
        ? Colors.white.withOpacity(0.45)
        : AppColors.primaryBlue.withOpacity(0.28);

    return Container(
      width: double.infinity,
      height: 50,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: isPrimary ? AppColors.primaryGradient : null,
        color: isPrimary ? null : Colors.white,
        border: isPrimary
            ? null
            : Border.all(color: AppColors.primaryBlue, width: 1.4),
        boxShadow: isPrimary ? AppColors.primaryGlow : AppColors.softShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(30),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(30),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 20, color: fgColor),
                  const SizedBox(width: 12),
                  Container(
                    width: 1.2,
                    height: 18,
                    color: dividerColor,
                  ),
                  const SizedBox(width: 14),
                  Text(
                    label,
                    style: AppTextStyles.button.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: fgColor,
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CelebrationAccentsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.height * 0.44;

    final rayPaint = Paint()
      ..color = const Color(0xFF00AD50)
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;

    void drawRay(double startAngleDeg, double len) {
      final rad = startAngleDeg * math.pi / 180;
      final p1 = Offset(cx + math.cos(rad) * r, cy + math.sin(rad) * r);
      final p2 = Offset(
        cx + math.cos(rad) * (r + len),
        cy + math.sin(rad) * (r + len),
      );
      canvas.drawLine(p1, p2, rayPaint);
    }

    drawRay(-136, 14);
    drawRay(-120, 10);
    drawRay(-58, 10);
    drawRay(-44, 14);

    final dotPaint = Paint()..color = const Color(0xFF6AD0EE);
    final softDotPaint = Paint()
      ..color = const Color(0xFF6AD0EE).withOpacity(0.65);

    canvas.drawCircle(
      Offset(cx - r * 1.18, cy - r * 0.16),
      3.5,
      dotPaint,
    );
    canvas.drawCircle(
      Offset(cx - r * 0.92, cy + r * 0.44),
      2.6,
      softDotPaint,
    );
    canvas.drawCircle(
      Offset(cx - r * 1.24, cy + r * 0.62),
      2.0,
      softDotPaint,
    );
    canvas.drawCircle(
      Offset(cx + r * 1.16, cy - r * 0.18),
      2.8,
      dotPaint,
    );
    canvas.drawCircle(
      Offset(cx + r * 1.24, cy + r * 0.36),
      3.6,
      dotPaint,
    );
    canvas.drawCircle(
      Offset(cx + r * 0.84, cy + r * 0.86),
      3.2,
      softDotPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CornerWavesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final topLight = Paint()
      ..color = AppColors.lightBlue.withOpacity(0.08)
      ..style = PaintingStyle.fill;
    final topDeep = Paint()
      ..color = AppColors.primaryBlue.withOpacity(0.11)
      ..style = PaintingStyle.fill;

    final topPath1 = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 0.62, 0)
      ..quadraticBezierTo(
        size.width * 0.42,
        size.height * 0.12,
        0,
        size.height * 0.19,
      )
      ..close();
    canvas.drawPath(topPath1, topLight);

    final topPath2 = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 0.38, 0)
      ..quadraticBezierTo(
        size.width * 0.24,
        size.height * 0.08,
        0,
        size.height * 0.14,
      )
      ..close();
    canvas.drawPath(topPath2, topDeep);

    final bottomPath1 = Path()
      ..moveTo(size.width, size.height)
      ..lineTo(size.width * 0.28, size.height)
      ..quadraticBezierTo(
        size.width * 0.56,
        size.height * 0.85,
        size.width,
        size.height * 0.81,
      )
      ..close();
    canvas.drawPath(bottomPath1, topLight);

    final bottomPath2 = Path()
      ..moveTo(size.width, size.height)
      ..lineTo(size.width * 0.52, size.height)
      ..quadraticBezierTo(
        size.width * 0.72,
        size.height * 0.88,
        size.width,
        size.height * 0.85,
      )
      ..close();
    canvas.drawPath(bottomPath2, topDeep);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
