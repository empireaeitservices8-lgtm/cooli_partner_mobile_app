import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/cooli_card.dart';
import '../../../providers/auth_provider.dart';
import '../../../services/user_preferences_service.dart';

class PendingApprovalScreen extends ConsumerStatefulWidget {
  final String? phoneNumber;

  const PendingApprovalScreen({
    super.key,
    this.phoneNumber,
  });

  @override
  ConsumerState<PendingApprovalScreen> createState() =>
      _PendingApprovalScreenState();
}

class _PendingApprovalScreenState extends ConsumerState<PendingApprovalScreen>
    with WidgetsBindingObserver {
  Timer? _pollingTimer;
  bool _isChecking = false;
  bool _isRedirecting = false;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkApprovalStatus(manual: false);
    });
    _pollingTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _checkApprovalStatus(manual: false),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkApprovalStatus(manual: false);
    }
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _checkApprovalStatus({required bool manual}) async {
    if (_isChecking || _isRedirecting || !mounted) return;
    setState(() => _isChecking = true);

    try {
      final statusToken = await UserPreferencesService.getStatusToken();
      final res = await ref
          .read(authNotifierProvider.notifier)
          .checkApprovalStatus(statusToken: statusToken);

      if (!mounted) return;

      if (res == null) {
        if (manual) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  'Unable to reach server right now. Please try again shortly.'),
              backgroundColor: AppColors.warning,
            ),
          );
        }
        return;
      }

      if (res.isApproved) {
        _isRedirecting = true;
        _pollingTimer?.cancel();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Account Approved! Welcome.'),
            backgroundColor: AppColors.success,
            duration: Duration(seconds: 2),
          ),
        );
        context.go('/home');
        return;
      }

      if (res.isRejected) {
        _isRedirecting = true;
        _pollingTimer?.cancel();
        context.go('/rejected', extra: res.message);
        return;
      }

      setState(() {
        _statusMessage = res.message;
      });

      if (manual) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(res.message?.trim().isNotEmpty == true
                ? res.message!
                : 'Your account is still under admin review.'),
            backgroundColor: AppColors.primaryBlue,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isChecking = false);
      }
    }
  }

  Future<void> _useDifferentNumber() async {
    _pollingTimer?.cancel();
    await UserPreferencesService.clearStatusToken();
    await UserPreferencesService.clearAuthDetails();
    await ref.read(authNotifierProvider.notifier).logout();
    if (!mounted) return;
    context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final phone =
        widget.phoneNumber ?? ref.watch(authNotifierProvider).partner?.phone;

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
                      color: const Color(0xFFFFFBEB),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFF59E0B),
                        width: 2,
                      ),
                    ),
                    child: const Icon(
                      Icons.hourglass_top_rounded,
                      size: 44,
                      color: Color(0xFFD97706),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Account Verification Pending',
                    style: AppTextStyles.headline,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _statusMessage?.trim().isNotEmpty == true
                        ? _statusMessage!
                        : 'Your registration and documents are currently being reviewed by our admin team. This screen checks automatically and will log you in as soon as your account is approved.',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (phone != null && phone.trim().isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Registered Mobile: $phone',
                      style: AppTextStyles.caption.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  CooliCard(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: _isChecking
                              ? const CircularProgressIndicator(strokeWidth: 2)
                              : const Icon(
                                  Icons.sync_rounded,
                                  color: AppColors.primaryBlue,
                                  size: 20,
                                ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _isChecking
                                ? 'Checking approval status...'
                                : 'Auto-checking every 10 seconds',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: _isChecking
                          ? null
                          : () => _checkApprovalStatus(manual: true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBlue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: _isChecking
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.refresh_rounded),
                      label: const Text(
                        'Check Status / Refresh',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton.icon(
                      onPressed: _useDifferentNumber,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text(
                        'Use Different Number / Logout',
                        style: TextStyle(fontWeight: FontWeight.w600),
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
