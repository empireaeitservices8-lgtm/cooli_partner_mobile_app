import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/cooli_card.dart';
import '../../../providers/auth_provider.dart';
import '../../../services/user_preferences_service.dart';

class RejectedScreen extends ConsumerWidget {
  final String? reasonMessage;

  const RejectedScreen({
    super.key,
    this.reasonMessage,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fallbackMessage = ref.watch(authNotifierProvider).errorMessage;
    final displayMessage = (reasonMessage != null &&
            reasonMessage!.trim().isNotEmpty)
        ? reasonMessage!.trim()
        : ((fallbackMessage != null && fallbackMessage.trim().isNotEmpty)
            ? fallbackMessage.trim()
            : 'Your partner application was not approved by the admin team. Please contact Cooli Partner Support or log in with another mobile number.');

    return AppScaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.error,
                        width: 2,
                      ),
                    ),
                    child: const Icon(
                      Icons.cancel_outlined,
                      size: 46,
                      color: AppColors.error,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Application Rejected',
                    style: AppTextStyles.headline,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  CooliCard(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      displayMessage,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textPrimary,
                        height: 1.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Support: support@coolipartner.com',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        await UserPreferencesService.clearStatusToken();
                        await UserPreferencesService.clearAuthDetails();
                        await ref.read(authNotifierProvider.notifier).logout();
                        if (context.mounted) {
                          context.go('/login');
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBlue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.login_rounded),
                      label: const Text(
                        'Use Different Number / Re-login',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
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
