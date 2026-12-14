import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/cooli_buttons.dart';
import '../../../core/widgets/cooli_card.dart';
import '../../../core/widgets/cooli_text_fields.dart';
import '../../../core/widgets/dialogs_and_sheets.dart';
import '../../../core/widgets/info_rows.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../models/models.dart';
import '../../../providers/providers.dart';

class BankAccountScreen extends ConsumerWidget {
  const BankAccountScreen({super.key});

  Future<void> _showEditRiderBankSheet(
    BuildContext context,
    WidgetRef ref,
    Partner partner,
    BankAccount current, {
    bool isBlackbuck = false,
  }) async {
    final bankNameController = TextEditingController(
      text: current.bankName == 'Not added' ? '' : current.bankName,
    );
    final accountNumberController = TextEditingController(
      text: current.fullAccountNumber,
    );
    final ifscController = TextEditingController(
      text: current.ifscCode == 'Not added' ? '' : current.ifscCode,
    );
    bool isSaving = false;
    String? formError;

    try {
      await CooliBottomSheet.show<void>(
        context,
        title: 'Edit Bank Settlement Account',
        child: StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CooliTextField(
                  controller: bankNameController,
                  label: 'Bank Entity',
                  hintText: 'e.g. HDFC Bank',
                  prefixIcon: const Icon(Icons.account_balance_outlined),
                ),
                const SizedBox(height: 12),
                CooliTextField(
                  controller: accountNumberController,
                  label: 'Account Number',
                  hintText: 'Enter bank account number',
                  keyboardType: TextInputType.number,
                  prefixIcon: const Icon(Icons.numbers_rounded),
                ),
                const SizedBox(height: 12),
                CooliTextField(
                  controller: ifscController,
                  label: 'NEFT / RTGS IFSC',
                  hintText: 'e.g. HDFC0001234',
                  prefixIcon: const Icon(Icons.code_rounded),
                ),
                if (formError != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    formError!,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                CooliPrimaryButton(
                  label: 'SAVE BANK ACCOUNT',
                  icon: Icons.check_circle_outline_rounded,
                  isLoading: isSaving,
                  onPressed: isSaving
                      ? null
                      : () async {
                          final bankName = bankNameController.text.trim();
                          final accNum = accountNumberController.text.trim();
                          final ifsc = ifscController.text.trim().toUpperCase();

                          if (bankName.isEmpty ||
                              accNum.isEmpty ||
                              ifsc.isEmpty) {
                            setSheetState(() {
                              formError =
                                  'Please enter bank name, account number, and IFSC code.';
                            });
                            return;
                          }

                          setSheetState(() {
                            isSaving = true;
                            formError = null;
                          });

                          try {
                            await ref
                                .read(profileRepositoryProvider)
                                .updateBankAccount(
                                  BankAccount(
                                    id: partner.id,
                                    accountHolderName:
                                        current.accountHolderName,
                                    bankName: bankName,
                                    accountNumber: accNum,
                                    fullAccountNumber: accNum,
                                    ifscCode: ifsc,
                                    isVerified: true,
                                    isPrimary: true,
                                  ),
                                  driverId: partner.id,
                                  isRider: partner.role == PartnerRole.rider,
                                  isBlackbuck: isBlackbuck,
                                  isFleetOwner:
                                      partner.role == PartnerRole.fleetOwner,
                                );
                            if (sheetCtx.mounted) {
                              Navigator.of(sheetCtx).pop();
                            }
                            ref.invalidate(bankAccountProvider);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Bank settlement account updated successfully.',
                                  ),
                                  backgroundColor: AppColors.success,
                                ),
                              );
                            }
                          } catch (e) {
                            setSheetState(() {
                              isSaving = false;
                              formError =
                                  e.toString().replaceFirst('Exception: ', '');
                            });
                          }
                        },
                ),
              ],
            );
          },
        ),
      );
    } finally {
      bankNameController.dispose();
      accountNumberController.dispose();
      ifscController.dispose();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bankAccountAsync = ref.watch(bankAccountProvider);
    final partner = ref.watch(partnerNotifierProvider).partner;
    final role = partner.role;
    final isCompactSettlementView = role == PartnerRole.porter ||
        role == PartnerRole.rider ||
        role == PartnerRole.truckDriver ||
        role == PartnerRole.fleetOwner;

    return AppScaffold(
      header: BackHeader(
        title: 'Settlement Account',
        onBack: () => context.pop(),
      ),
      body: bankAccountAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Could not load settlement account: $error'),
          ),
        ),
        data: (bankAccount) => SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isCompactSettlementView) ...[
                // Bank Card Visual Display
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFF0F172A),
                        Color(0xFF1E293B),
                        Color(0xFF334155)
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: AppColors.cardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            bankAccount.bankName,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 16),
                          ),
                          const Icon(Icons.contactless_rounded,
                              color: Colors.white70, size: 28),
                        ],
                      ),
                      const SizedBox(height: 28),
                      Text(
                        bankAccount.accountNumber, // Masked: •••• 4521
                        style: AppTextStyles.numberDisplayLarge.copyWith(
                          color: Colors.white,
                          fontSize: 26,
                          letterSpacing: 4.0,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('ACCOUNT HOLDER',
                                  style: TextStyle(
                                      color: Colors.white54,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold)),
                              const SizedBox(height: 2),
                              Text(bankAccount.accountHolderName,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13)),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text('IFSC CODE',
                                  style: TextStyle(
                                      color: Colors.white54,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold)),
                              const SizedBox(height: 2),
                              Text(bankAccount.ifscCode,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13)),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // Account Details Card
              CooliCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!isCompactSettlementView) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Verification Status',
                              style: AppTextStyles.titleMedium.copyWith(
                                  fontWeight: FontWeight.w800, fontSize: 16)),
                          bankAccount.isVerified
                              ? StatusBadge.verified('Verified Bank Account')
                              : StatusBadge.pending('Verification pending'),
                        ],
                      ),
                      const Divider(height: 24),
                    ],
                    InfoRow(label: 'Bank Entity', value: bankAccount.bankName),
                    InfoRow(
                        label: 'Account Holder',
                        value: bankAccount.accountHolderName),
                    InfoRow(
                        label: 'Account Number',
                        value: bankAccount.accountNumber),
                    InfoRow(
                        label: 'NEFT / RTGS IFSC', value: bankAccount.ifscCode),
                    if (!isCompactSettlementView) ...[
                      InfoRow(
                          label: 'Auto Payout Cycle',
                          value: 'Daily 11:30 PM (T+0)'),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 28),

              if (!isCompactSettlementView) ...[
                CooliPrimaryButton(
                  label: 'TEST PENNY DROP VERIFICATION',
                  icon: Icons.check_circle_outline_rounded,
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Penny-drop verification is not available from the backend.',
                        ),
                        backgroundColor: AppColors.error,
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
              ],

              CooliSecondaryButton(
                label: 'EDIT OR CHANGE BANK ACCOUNT',
                icon: Icons.edit_outlined,
                onPressed: () {
                  if (role == PartnerRole.rider) {
                    _showEditRiderBankSheet(context, ref, partner, bankAccount);
                    return;
                  }
                  if (role == PartnerRole.truckDriver) {
                    _showEditRiderBankSheet(
                      context,
                      ref,
                      partner,
                      bankAccount,
                      isBlackbuck: true,
                    );
                    return;
                  }
                  if (role == PartnerRole.porter ||
                      role == PartnerRole.fleetOwner) {
                    _showEditRiderBankSheet(
                      context,
                      ref,
                      partner,
                      bankAccount,
                    );
                    return;
                  }
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text(
                            'Please contact support desk for changing primary settlement account.')),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
