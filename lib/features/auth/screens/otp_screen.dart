import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/cooli_buttons.dart';
import '../../../core/widgets/cooli_text_fields.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/partner_provider.dart';
import '../../../providers/job_provider.dart';
import '../../../models/models.dart';

class OtpScreen extends ConsumerStatefulWidget {
  final String phoneNumber;

  const OtpScreen({
    super.key,
    required this.phoneNumber,
  });

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  String _enteredOtp = '';
  int _secondsRemaining = AppConstants.otpResendCountdownSeconds;
  Timer? _timer;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() {
      _secondsRemaining = AppConstants.otpResendCountdownSeconds;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 0) {
        setState(() {
          _secondsRemaining--;
        });
      } else {
        timer.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _onVerify() async {
    if (_enteredOtp.length < 4) {
      setState(() {
        _errorMessage = 'Please enter the complete 4-digit OTP';
      });
      return;
    }

    setState(() {
      _errorMessage = null;
    });

    final authRes = await ref.read(authNotifierProvider.notifier).verifyOtp(
          _enteredOtp,
          phone: widget.phoneNumber,
          otpType: 'login',
        );

    if (authRes != null && mounted) {
      // 1. Check if user is new or needs registration
      if (authRes.isNewUser || authRes.redirectTo == 'registration') {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'New user detected! Please complete registration to continue.'),
            backgroundColor: AppColors.primaryBlue,
            duration: Duration(seconds: 2),
          ),
        );
        context.go('/register');
        return;
      }

      // 2. Block Home navigation if rejected or not yet approved / missing tokens
      if (authRes.isRejected) {
        context.go('/rejected', extra: authRes.message);
        return;
      }
      if (!authRes.isApproved || authRes.validToken.isEmpty) {
        context.go('/pending-approval', extra: widget.phoneNumber);
        return;
      }

      // 3. User is approved with valid JWT tokens -> proceed to home
      final partner = ref.read(authNotifierProvider).partner;
      if (partner != null) {
        final activePartner = partner.copyWith(status: PartnerStatus.active);
        await ref
            .read(partnerNotifierProvider.notifier)
            .switchPartner(activePartner);
        ref
            .read(jobsNotifierProvider.notifier)
            .setFilter(partner.role.associatedJobType);
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('OTP Verified! Welcome back to COOLI Partner.'),
          backgroundColor: AppColors.success,
          duration: Duration(seconds: 2),
        ),
      );
      context.go('/home');
    } else if (mounted) {
      setState(() {
        _errorMessage = ref.read(authNotifierProvider).errorMessage ??
            'Invalid OTP. Please enter the valid verification code.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);

    return AppScaffold(
      header: BackHeader(
        title: 'Verify Phone',
        onBack: () => context.pop(),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight,
              ),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Verification Icon Badge
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            gradient: AppColors.primaryGradient,
                            borderRadius: BorderRadius.circular(22),
                            boxShadow: AppColors.primaryGlow,
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.sms_rounded,
                              color: Colors.white,
                              size: 38,
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        Text(
                          'Enter Verification Code',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.titleMedium.copyWith(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        RichText(
                          textAlign: TextAlign.center,
                          text: TextSpan(
                            style: AppTextStyles.bodyMedium,
                            children: [
                              const TextSpan(text: 'We sent a 4-digit SMS code to\n'),
                              TextSpan(
                                text: widget.phoneNumber,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        GestureDetector(
                          onTap: () => context.pop(),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4.0),
                            child: Text(
                              'Change Phone Number',
                              textAlign: TextAlign.center,
                              style: AppTextStyles.captionBold
                                  .copyWith(color: AppColors.primaryBlue),
                            ),
                          ),
                        ),
                        const SizedBox(height: 32),

                        // 4-Digit Otp Field Component
                        OtpField(
                          length: 4,
                          onChanged: (val) {
                            setState(() {
                              _enteredOtp = val;
                              _errorMessage = null;
                            });
                          },
                          onCompleted: (val) {
                            setState(() {
                              _enteredOtp = val;
                            });
                            _onVerify();
                          },
                        ),

                        if (_errorMessage != null) ...[
                          const SizedBox(height: 14),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.error_outline_rounded,
                                  color: AppColors.error, size: 16),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  _errorMessage!,
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.captionBold
                                      .copyWith(color: AppColors.error),
                                ),
                              ),
                            ],
                          ),
                        ],

                        const SizedBox(height: 28),

                        // Primary Verification Button
                        CooliPrimaryButton(
                          label: 'VERIFY',
                          icon: Icons.arrow_forward_rounded,
                          isLoading: authState.isLoading,
                          onPressed: _onVerify,
                        ),

                        const SizedBox(height: 18),

                        // Resend countdown
                        Center(
                          child: _secondsRemaining > 0
                              ? Text(
                                  'Resend OTP in 00:${_secondsRemaining.toString().padLeft(2, '0')}',
                                  style: AppTextStyles.bodyMedium
                                      .copyWith(color: AppColors.textTertiary),
                                )
                              : TextButton(
                                  onPressed: () {
                                    _startCountdown();
                                    ref
                                        .read(authNotifierProvider.notifier)
                                        .sendOtp(widget.phoneNumber);
                                  },
                                  child: Text(
                                    'RESEND OTP',
                                    style: AppTextStyles.captionBold.copyWith(
                                      color: AppColors.primaryBlue,
                                      letterSpacing: 1.0,
                                    ),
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
        },
      ),
    );
  }
}
