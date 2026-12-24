import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/backgrounds.dart';
import '../../../providers/auth_provider.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _scaleAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutBack,
    );

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeIn,
    );

    _controller.forward();

    // After 2.2 seconds, guard startup route by checking saved JWT or status_token
    // against /api/check-approval-status/, or resume registration draft / login.
    Future.wait<dynamic>([
      Future<void>.delayed(const Duration(milliseconds: 2200)),
      ref.read(authNotifierProvider.notifier).evaluateStartupSession(),
      _hasRegistrationDraft(),
    ]).then((results) {
      if (!mounted) return;
      final startup = results[1] as ({String route, String? message});
      final hasDraft = results[2] == true;
      if (startup.route == '/home') {
        context.go('/home');
      } else if (startup.route == '/pending-approval') {
        context.go('/pending-approval');
      } else if (startup.route == '/rejected') {
        context.go('/rejected', extra: startup.message);
      } else if (hasDraft) {
        context.go('/register');
      } else {
        context.go('/login');
      }
    });
  }

  Future<bool> _hasRegistrationDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('partner_registration_draft_v1');
      return raw != null && raw.trim().isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBackground(
        gradient: AppColors.heroGradient,
        child: Stack(
          children: [
            // Ambient city silhouette at bottom
            const Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: CityIllustrationBackground(height: 120, color: Color(0x1AFFFFFF)),
            ),
            Center(
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: ScaleTransition(
                  scale: _scaleAnimation,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Brand Icon Container
                      Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              blurRadius: 24,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.local_shipping_rounded,
                            size: 54,
                            color: AppColors.primaryBlue,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        AppConstants.appName,
                        style: AppTextStyles.display.copyWith(
                          color: Colors.white,
                          letterSpacing: 1.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.18),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          AppConstants.tagline,
                          style: AppTextStyles.captionBold.copyWith(
                            color: const Color(0xFFFDE047),
                            letterSpacing: 2.0,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Loading indicator at bottom
            Positioned(
              bottom: 48,
              left: 0,
              right: 0,
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white.withOpacity(0.8)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
