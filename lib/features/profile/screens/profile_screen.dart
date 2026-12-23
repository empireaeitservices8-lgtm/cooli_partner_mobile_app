import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/api_exceptions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/cooli_card.dart';
import '../../../core/widgets/dialogs_and_sheets.dart';
import '../../../core/widgets/info_rows.dart';
import '../../../models/models.dart';
import '../../../providers/providers.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  void _onLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await ConfirmationDialog.show(
      context,
      title: 'Log Out of COOLI Partner?',
      message:
          'You will not receive any new ride notifications or freight loads while logged out.',
      confirmLabel: 'LOG OUT',
      cancelLabel: 'STAY LOGGED IN',
      isDangerous: true,
      icon: Icons.logout_rounded,
    );

    if (confirmed == true && context.mounted) {
      final logoutMsg = await ref.read(authNotifierProvider.notifier).logout();
      if (context.mounted) {
        if (logoutMsg != null && logoutMsg.isNotEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(logoutMsg),
              backgroundColor: AppColors.success,
            ),
          );
        }
        context.go('/login');
      }
    }
  }

  Future<void> _onDeleteAccount(BuildContext context, WidgetRef ref) async {
    final confirmed = await ConfirmationDialog.show(
      context,
      title: 'Delete Account?',
      message: 'Are you sure you want to delete your account?',
      confirmLabel: 'Delete',
      cancelLabel: 'Cancel',
      isDangerous: true,
      icon: Icons.delete_forever_outlined,
    );
    if (confirmed != true || !context.mounted) return;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(color: AppColors.primaryBlue),
      ),
    );

    try {
      await ref.read(authNotifierProvider.notifier).deleteAccount();
      if (!context.mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      context.go('/login');
    } catch (error) {
      if (!context.mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.toString().replaceFirst('Exception: ', ''),
          ),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<T?> _fetchWithLoading<T>(
    BuildContext context,
    Future<T> Function() loader, {
    required String errorMessage,
  }) async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(color: AppColors.primaryBlue),
      ),
    );

    T? result;
    String? caughtError;
    try {
      result = await loader();
    } catch (e) {
      result = null;
      if (e is ApiException && e.message.trim().isNotEmpty) {
        caughtError = e.message.trim();
      }
    }

    if (context.mounted &&
        Navigator.of(context, rootNavigator: true).canPop()) {
      Navigator.of(context, rootNavigator: true).pop();
    }
    if (!context.mounted) return null;

    if (result == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(caughtError ?? errorMessage),
          backgroundColor: AppColors.error,
        ),
      );
      return null;
    }
    return result;
  }

  Future<void> _showPersonalInformation(
    BuildContext context,
    WidgetRef ref,
    Partner partner,
  ) async {
    final profile = await _fetchWithLoading(
      context,
      () {
        final api = ref.read(driverApiRepositoryProvider);
        return switch (partner.role) {
          PartnerRole.rider => api.getRiderProfileDetails(driverId: partner.id),
          PartnerRole.truckDriver =>
            api.getBlackbuckProfileDetails(blackbuckId: partner.id),
          PartnerRole.fleetOwner =>
            api.getFleetProfileDetails(driverId: partner.id),
          _ => api.getDriverProfileDetails(driverId: partner.id),
        };
      },
      errorMessage: 'Could not load personal information.',
    );
    if (profile == null || !context.mounted) return;

    final displayName =
        (profile.fullName != null && profile.fullName!.trim().isNotEmpty)
            ? profile.fullName!.trim()
            : (profile.username.isNotEmpty ? profile.username : partner.name);
    final roleLabel = (profile.partnerLabel != null &&
            profile.partnerLabel!.trim().isNotEmpty)
        ? profile.partnerLabel!.trim()
        : partner.role.title;
    final verification = (profile.verificationStatus ?? 'approved').trim();
    final statusLabel = verification.isEmpty
        ? 'Approved'
        : verification[0].toUpperCase() + verification.substring(1);

    CooliBottomSheet.show(
      context,
      title: 'Personal Information',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          InfoRow(
            label: 'Full Name',
            value: displayName,
            icon: Icons.person_outline_rounded,
          ),
          InfoRow(
            label: 'Mobile Number',
            value: profile.mobile.isNotEmpty ? profile.mobile : partner.phone,
            icon: Icons.phone_outlined,
          ),
          InfoRow(
            label: 'Email Address',
            value: profile.email.isNotEmpty
                ? profile.email
                : (partner.email.isNotEmpty ? partner.email : 'Not added'),
            icon: Icons.email_outlined,
          ),
          InfoRow(
            label: 'Partner Type',
            value: roleLabel,
            icon: switch (partner.role) {
              PartnerRole.rider => Icons.local_taxi_outlined,
              PartnerRole.truckDriver => Icons.local_shipping_outlined,
              _ => Icons.inventory_2_outlined,
            },
          ),
          InfoRow(
            label: 'Verification Status',
            value: statusLabel,
            icon: Icons.verified_user_outlined,
          ),
          InfoRow(
            label: 'Completed Trips',
            value: '${profile.totalTrips}',
            icon: Icons.local_shipping_outlined,
          ),
        ],
      ),
    );
  }

  Future<void> _showPrivacyPolicy(
    BuildContext context,
    WidgetRef ref,
    Partner partner,
  ) async {
    final policy = await _fetchWithLoading(
      context,
      () {
        final api = ref.read(driverApiRepositoryProvider);
        return partner.role == PartnerRole.rider
            ? api.getRiderPrivacyPolicy()
            : api.getDriverPrivacyPolicy();
      },
      errorMessage: 'Could not load privacy & security policy.',
    );
    if (policy == null || !context.mounted) return;

    CooliBottomSheet.show(
      context,
      title: policy.title,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.65,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (policy.version.isNotEmpty || policy.lastUpdated.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    [
                      if (policy.version.isNotEmpty)
                        'Version ${policy.version}',
                      if (policy.lastUpdated.isNotEmpty)
                        'Updated ${policy.lastUpdated}',
                    ].join(' • '),
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ...policy.sections.map(
                (section) => Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        section.heading,
                        style: AppTextStyles.body.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        section.body,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (policy.contactEmail.isNotEmpty)
                InfoRow(
                  label: 'Privacy Contact',
                  value: policy.contactEmail,
                  icon: Icons.email_outlined,
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final partnerState = ref.watch(partnerNotifierProvider);
    final vehicleState = ref.watch(vehicleNotifierProvider);
    final partner = partnerState.partner;

    final rawVehicleType =
        (partner.vehicleType != null && partner.vehicleType!.trim().isNotEmpty)
            ? partner.vehicleType!.trim()
            : ((vehicleState.porterVehicleDetails?.vehicleTypeDisplay
                        ?.trim()
                        .isNotEmpty ==
                    true)
                ? vehicleState.porterVehicleDetails!.vehicleTypeDisplay!.trim()
                : (vehicleState.porterVehicleDetails?.vehicleType
                            .trim()
                            .isNotEmpty ==
                        true
                    ? vehicleState.porterVehicleDetails!.vehicleType.trim()
                    : (vehicleState.activeVehicle?.typeDisplayName ?? '')));
    final displayVehicleType = rawVehicleType.isEmpty
        ? partner.role.defaultVehicle
        : switch (rawVehicleType.toLowerCase()) {
            'bike' => 'Bike',
            'auto' => 'Auto',
            'car' || 'car_sedan' || 'sedan' => 'Car',
            'premium_car' || 'premium car' || 'car_premium' => 'Premium Car',
            'tata_ace' || 'tata ace' || 'ace' => 'Tata Ace',
            'minitruck' || 'mini_truck' => 'Mini Truck',
            'pickuptruck' || 'pickup_truck' => 'Pickup Truck',
            'heavytruck' || 'heavy_truck' => 'Heavy Truck',
            'container' => 'Container',
            'rental' => 'Rental',
            _ => rawVehicleType
                .replaceAll('_', ' ')
                .split(RegExp(r'\s+'))
                .where((w) => w.isNotEmpty)
                .map((w) => w[0].toUpperCase() + w.substring(1))
                .join(' '),
          };

    return AppScaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        child: Column(
          children: [
            // Profile Header Card
            ProfileHeader(
              name: partner.name,
              partnerId: partner.id,
              rating: partner.rating,
              avatarUrl: partner.avatarUrl,
              vehicleName: '$displayVehicleType • ${partner.role.title}',
            ),
            const SizedBox(height: 20),

            // Navigation Menu Card 1: Operations
            CooliCard(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                children: [
                  _buildMenuItem(
                    icon: Icons.badge_outlined,
                    title: 'Personal Information',
                    onTap: () {
                      if (partner.role == PartnerRole.porter ||
                          partner.role == PartnerRole.rider ||
                          partner.role == PartnerRole.truckDriver ||
                          partner.role == PartnerRole.fleetOwner) {
                        _showPersonalInformation(context, ref, partner);
                        return;
                      }
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text(
                                'Viewing credentials for ${partner.name}')),
                      );
                    },
                  ),
                  const Divider(indent: 56),
                  _buildMenuItem(
                    icon: Icons.description_outlined,
                    title: 'Documents',
                    onTap: () {
                      ref
                          .read(documentNotifierProvider.notifier)
                          .loadDocuments(driverId: partner.id);
                      context.push('/documents');
                    },
                  ),
                  const Divider(indent: 56),
                  _buildMenuItem(
                    icon: Icons.local_shipping_outlined,
                    title: 'Vehicle Details',
                    onTap: () => context.push('/vehicles'),
                  ),
                  const Divider(indent: 56),
                  _buildMenuItem(
                    icon: Icons.account_balance_outlined,
                    title: 'Bank Details',
                    onTap: () {
                      ref.invalidate(bankAccountProvider);
                      context.push('/profile/bank');
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Navigation Menu Card 2: Performance & Community
            CooliCard(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                children: [
                  _buildMenuItem(
                    icon: Icons.star_outline_rounded,
                    title: 'Ratings & Customer Reviews',
                    onTap: () {
                      ref.invalidate(driverRatingsProvider);
                      context.push('/profile/ratings');
                    },
                  ),
                  if (partner.role != PartnerRole.porter &&
                      partner.role != PartnerRole.rider &&
                      partner.role != PartnerRole.truckDriver &&
                      partner.role != PartnerRole.fleetOwner) ...[
                    const Divider(indent: 56),
                    _buildMenuItem(
                      icon: Icons.shield_outlined,
                      title: 'Safety Center & SOS',
                      subtitle: 'Emergency contacts and assistance',
                      onTap: () {
                        ref.invalidate(driverSafetySosProvider);
                        context.push('/safety');
                      },
                    ),
                  ],
                  const Divider(indent: 56),
                  _buildMenuItem(
                    icon: Icons.help_outline_rounded,
                    title: 'Help & Partner Support',
                    onTap: () {
                      ref.invalidate(driverSupportProvider);
                      context.push('/profile/support');
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Navigation Menu Card 3: System
            CooliCard(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                children: [
                  _buildMenuItem(
                    icon: Icons.lock_outline_rounded,
                    title: 'Privacy & Security Policy',
                    onTap: () {
                      if (partner.role == PartnerRole.porter ||
                          partner.role == PartnerRole.rider) {
                        _showPrivacyPolicy(context, ref, partner);
                      }
                    },
                  ),
                  const Divider(indent: 56),
                  _buildMenuItem(
                    icon: Icons.logout_rounded,
                    title: 'Log Out',
                    titleColor: AppColors.error,
                    iconColor: AppColors.error,
                    showArrow: false,
                    onTap: () => _onLogout(context, ref),
                  ),
                  const Divider(indent: 56),
                  _buildMenuItem(
                    icon: Icons.delete_outline_rounded,
                    title: 'Delete Account',
                    titleColor: AppColors.error,
                    iconColor: AppColors.error,
                    showArrow: false,
                    onTap: () => _onDeleteAccount(context, ref),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    String? subtitle,
    Color? titleColor,
    Color? iconColor,
    bool showArrow = true,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: (iconColor ?? AppColors.primaryBlue).withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor ?? AppColors.primaryBlue, size: 20),
      ),
      title: Text(
        title,
        style: AppTextStyles.body.copyWith(
          fontWeight: FontWeight.w700,
          color: titleColor ?? AppColors.textPrimary,
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle,
              style: AppTextStyles.caption
                  .copyWith(color: AppColors.textSecondary),
            )
          : null,
      trailing: showArrow
          ? const Icon(Icons.arrow_forward_ios_rounded,
              size: 14, color: AppColors.textTertiary)
          : null,
      onTap: onTap,
    );
  }
}
