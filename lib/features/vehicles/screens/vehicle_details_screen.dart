import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/cooli_buttons.dart';
import '../../../core/widgets/cooli_card.dart';
import '../../../core/widgets/info_rows.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../core/widgets/illustrations.dart';
import '../../../models/models.dart';
import '../../../providers/providers.dart';

class VehicleDetailsScreen extends ConsumerStatefulWidget {
  final Vehicle vehicle;

  const VehicleDetailsScreen({super.key, required this.vehicle});

  @override
  ConsumerState<VehicleDetailsScreen> createState() =>
      _VehicleDetailsScreenState();
}

class _VehicleDetailsScreenState extends ConsumerState<VehicleDetailsScreen> {
  late Vehicle _currentVehicle;
  bool _isLoadingDetails = false;
  String? _detailsError;

  @override
  void initState() {
    super.initState();
    _currentVehicle = widget.vehicle;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadRentalDetailsIfNeeded();
    });
  }

  Future<void> _loadRentalDetailsIfNeeded() async {
    final partner = ref.read(partnerNotifierProvider).partner;
    if (!partner.isRentalPartner || _currentVehicle.id.trim().isEmpty) {
      return;
    }
    setState(() {
      _isLoadingDetails = true;
      _detailsError = null;
    });
    try {
      final detailed = await ref
          .read(vehicleRepositoryProvider)
          .getRentalVehicleDetails(_currentVehicle.id);
      if (mounted) {
        setState(() {
          _currentVehicle = detailed;
          _isLoadingDetails = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoadingDetails = false;
          _detailsError = 'Could not refresh latest rental vehicle details.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final vehicle = _currentVehicle;
    final isRental = ref.watch(partnerNotifierProvider).partner.isRentalPartner;

    return AppScaffold(
      header: BackHeader(
        title: 'Vehicle Information',
        onBack: () => context.pop(),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        child: Column(
          children: [
            if (_isLoadingDetails)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: LinearProgressIndicator(minHeight: 3),
              ),
            if (_detailsError != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _detailsError!,
                        style: AppTextStyles.caption
                            .copyWith(color: AppColors.error),
                      ),
                    ),
                    TextButton(
                      onPressed: _loadRentalDetailsIfNeeded,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            // Hero Header Card (Vehicle Illustration)
            CooliCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  VehicleIllustration(type: vehicle.type, size: 90),
                  const SizedBox(height: 14),
                  Text(
                    vehicle.makeModel,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.titleMedium
                        .copyWith(fontWeight: FontWeight.w900, fontSize: 19),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    vehicle.registrationNumber,
                    style: AppTextStyles.captionBold.copyWith(
                      color: AppColors.primaryBlue,
                      fontSize: 14.5,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      StatusBadge.verified(
                        vehicle.verificationState ==
                                VehicleVerificationState.verified
                            ? 'Approved on COOLI'
                            : 'Pending Audit',
                      ),
                      if (vehicle.isActive) ...[
                        const SizedBox(width: 8),
                        StatusBadge.online(),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Technical Details
            CooliCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Technical Details',
                    style: AppTextStyles.titleMedium
                        .copyWith(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                  const SizedBox(height: 12),
                  InfoRow(
                      label: 'Vehicle Category',
                      value: isRental ? 'Rental' : vehicle.typeDisplayName),
                  InfoRow(label: 'Load Capacity', value: vehicle.capacity),
                  InfoRow(label: 'Fuel / Propulsion', value: vehicle.fuelType),
                  InfoRow(label: 'RC Book Reference', value: vehicle.rcNumber),
                  InfoRow(
                    label: 'Insurance Validity',
                    value: vehicle.insuranceExpiry == null
                        ? 'Not provided'
                        : DateFormat('dd MMM yyyy')
                            .format(vehicle.insuranceExpiry!),
                  ),
                  InfoRow(
                    label: 'Fitness Certificate (FC)',
                    value: vehicle.fitnessExpiry == null
                        ? 'Not provided'
                        : DateFormat('dd MMM yyyy')
                            .format(vehicle.fitnessExpiry!),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            if (!isRental && !vehicle.isActive) ...[
              CooliPrimaryButton(
                label: 'SET AS ACTIVE VEHICLE',
                icon: Icons.check_circle_rounded,
                onPressed: () {
                  ref
                      .read(vehicleNotifierProvider.notifier)
                      .setActiveVehicle(vehicle.id);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                          '${vehicle.makeModel} is now your active vehicle!'),
                      backgroundColor: AppColors.success,
                    ),
                  );
                  context.pop();
                },
              ),
              const SizedBox(height: 12),
            ],

            if (!isRental) ...[
              CooliSecondaryButton(
                label: 'UPDATE VEHICLE DOCUMENTS',
                icon: Icons.upload_file_rounded,
                onPressed: () async {
                  final role = ref.read(partnerNotifierProvider).partner.role;
                  if (role == PartnerRole.fleetOwner) {
                    final updated = await context.push<Vehicle>(
                      '/vehicles/add',
                      extra: vehicle,
                    );
                    if (updated != null && mounted) {
                      setState(() {
                        _currentVehicle = updated;
                      });
                    }
                  } else {
                    context.push('/documents');
                  }
                },
              ),
              const SizedBox(height: 14),
              CooliSecondaryButton(
                label: 'DELETE VEHICLE FROM FLEET',
                icon: Icons.delete_forever_rounded,
                textColor: AppColors.error,
                borderColor: AppColors.error.withOpacity(0.5),
                onPressed: () => _showDeleteWarningDialog(context, ref, vehicle),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showDeleteWarningDialog(
      BuildContext context, WidgetRef ref, Vehicle vehicle) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        contentPadding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
        actionsPadding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.error.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.warning_amber_rounded,
                  color: AppColors.error, size: 22),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Delete Vehicle',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'WARNING: IRREVERSIBLE ACTION',
                    style: TextStyle(
                      color: Color(0xFFDC2626),
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '• Permanent Deletion: This commercial heavy truck will be permanently removed from your fleet.',
                    style: TextStyle(
                        fontSize: 11.5,
                        color: Colors.red.shade900,
                        height: 1.3),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    vehicle.assignedDriverName != null
                        ? '• Driver Unlinked: Assigned driver (${vehicle.assignedDriverName}) will be unlinked.'
                        : '• Driver Status: No driver is currently linked.',
                    style: TextStyle(
                        fontSize: 11.5,
                        color: Colors.red.shade900,
                        height: 1.3),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '• Active Bids & Routes: Any pending freight bids or dispatch routes for this vehicle will be cancelled.',
                    style: TextStyle(
                        fontSize: 11.5,
                        color: Colors.red.shade900,
                        height: 1.3),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Are you sure you want to permanently delete this commercial vehicle from your fleet?',
              style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('CANCEL / KEEP TRUCK',
                style: TextStyle(
                    fontWeight: FontWeight.w700, color: Colors.black54)),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              Navigator.pop(ctx);
              final success = await ref
                  .read(vehicleNotifierProvider.notifier)
                  .deleteVehicle(vehicle.id);
              if (context.mounted) {
                if (success) {
                  context.pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                          '✓ ${vehicle.makeModel} (${vehicle.registrationNumber}) has been removed.'),
                      backgroundColor: AppColors.error,
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content:
                          Text('Failed to delete vehicle. Please try again.'),
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            icon: const Icon(Icons.delete_forever_rounded, size: 16),
            label: const Text('DELETE VEHICLE',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}
