import 'package:cooli_partner/models/api/vehicle_api_models.dart';
import 'package:cooli_partner/models/partner.dart';
import 'package:cooli_partner/models/vehicle.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/cooli_buttons.dart';
import '../../../core/widgets/cooli_card.dart';
import '../../../core/widgets/cooli_cards_specialized.dart';
import '../../../core/widgets/cooli_text_fields.dart';
import '../../../core/widgets/illustrations.dart';
import '../../../core/widgets/info_rows.dart';
import '../../../core/widgets/selection_widgets.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../providers/providers.dart';

class VehiclesListScreen extends ConsumerStatefulWidget {
  const VehiclesListScreen({super.key});

  @override
  ConsumerState<VehiclesListScreen> createState() => _VehiclesListScreenState();
}

class _VehiclesListScreenState extends ConsumerState<VehiclesListScreen> {
  String _selectedFleetFilter = 'all';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(vehicleNotifierProvider.notifier).loadVehicles();
      }
    });
  }

  void _showAssignDriverDialog(BuildContext context, Vehicle vehicle) {
    final nameController =
        TextEditingController(text: vehicle.assignedDriverName ?? '');
    final phoneController =
        TextEditingController(text: vehicle.assignedDriverPhone ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.person_add_alt_1_rounded,
                color: AppColors.primaryBlue),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Assign Driver to ${vehicle.registrationNumber}',
                style: AppTextStyles.titleMedium
                    .copyWith(fontWeight: FontWeight.w800, fontSize: 16),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Enter driver details for ${vehicle.makeModel}:',
                  style: AppTextStyles.bodySmall),
              const SizedBox(height: 16),
              CooliTextField(
                controller: nameController,
                hintText: 'Driver Full Name (e.g. Arun Raj)',
                prefixIcon: const Icon(Icons.badge_outlined,
                    color: AppColors.primaryBlue),
              ),
              const SizedBox(height: 12),
              CooliTextField(
                controller: phoneController,
                hintText: 'Mobile Number (+91 94471 ...)',
                keyboardType: TextInputType.phone,
                prefixIcon: const Icon(Icons.phone_rounded,
                    color: AppColors.primaryBlue),
              ),
              const SizedBox(height: 12),
              Text('Quick Select Registered Fleet Drivers:',
                  style: AppTextStyles.captionBold
                      .copyWith(color: AppColors.textSecondary)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  ActionChip(
                    label: const Text('Arun Raj (16T Truck)'),
                    onPressed: () {
                      nameController.text = 'Arun Raj (Truck Driver)';
                      phoneController.text = '+91 94471 88301';
                    },
                  ),
                  ActionChip(
                    label: const Text('Anoop Chandran (28T)'),
                    onPressed: () {
                      nameController.text = 'Anoop Chandran';
                      phoneController.text = '+91 94471 88200';
                    },
                  ),
                  ActionChip(
                    label: const Text('Manoj Kumar (28T Freight)'),
                    onPressed: () {
                      nameController.text = 'Manoj Kumar';
                      phoneController.text = '+91 97455 11299';
                    },
                  ),
                  ActionChip(
                    label: const Text('Sanjay Krishnan (Container)'),
                    onPressed: () {
                      nameController.text = 'Sanjay Krishnan';
                      phoneController.text = '+91 98470 11223';
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            onPressed: () async {
              final name = nameController.text.trim();
              final phone = phoneController.text.trim();
              if (name.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Please enter a driver name.')),
                );
                return;
              }
              await ref
                  .read(vehicleNotifierProvider.notifier)
                  .assignDriver(
                    vehicleId: vehicle.id,
                    driverName: name,
                    driverPhone: phone,
                  );
              if (ctx.mounted) Navigator.of(ctx).pop();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                        '✓ Assigned driver $name to ${vehicle.registrationNumber}!'),
                    backgroundColor: AppColors.success,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue),
            child: const Text('CONFIRM ASSIGNMENT',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showDeleteVehicleWarningDialog(BuildContext context, Vehicle vehicle) {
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
                color: const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.warning_amber_rounded,
                  color: AppColors.error, size: 24),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Delete Commercial Truck?',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Vehicle Info Strip
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Row(
                children: [
                  const Icon(Icons.local_shipping_rounded,
                      color: AppColors.primaryBlue, size: 24),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          vehicle.makeModel,
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 14),
                        ),
                        Text(
                          '${vehicle.registrationNumber} • ${vehicle.capacity}',
                          style: const TextStyle(
                              color: AppColors.textSecondary, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Critical Warning Callout Box
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFCA5A5)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.error_outline_rounded,
                          color: Color(0xFFDC2626), size: 16),
                      SizedBox(width: 6),
                      Text(
                        'WARNING: IRREVERSIBLE ACTION',
                        style: TextStyle(
                          color: Color(0xFFDC2626),
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '• Permanent Deletion: This commercial heavy freight truck will be immediately removed from your fleet.',
                    style: TextStyle(
                        fontSize: 11.5,
                        color: Colors.red.shade900,
                        height: 1.3),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    vehicle.assignedDriverName != null
                        ? '• Driver Unlinked: Assigned driver (${vehicle.assignedDriverName}) will be unlinked and reassigned to standby.'
                        : '• Driver Status: No driver is currently linked.',
                    style: TextStyle(
                        fontSize: 11.5,
                        color: Colors.red.shade900,
                        height: 1.3),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '• Active Bids & Dispatch: Any pending freight biddings or dispatch routes for this truck will be revoked.',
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
                style: TextStyle(fontWeight: FontWeight.w700, color: Colors.black54)),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              Navigator.pop(ctx);
              final success = await ref
                  .read(vehicleNotifierProvider.notifier)
                  .deleteVehicle(vehicle.id);
              if (context.mounted) {
                if (success) {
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
                      content: Text('Failed to delete vehicle/depot. Please try again.'),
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

  Widget _buildPorterVehicleScreen(
    BuildContext context,
    VehicleApiModel apiVehicle,
    Vehicle vehicle,
  ) {
    final combinedBrandModel =
        '${apiVehicle.brand.trim()} ${apiVehicle.model.trim()}'.trim();
    final titleText = (apiVehicle.displayName != null &&
            apiVehicle.displayName!.trim().isNotEmpty)
        ? apiVehicle.displayName!.trim()
        : (combinedBrandModel.isNotEmpty
            ? combinedBrandModel
            : ((apiVehicle.vehicleTypeDisplay != null &&
                    apiVehicle.vehicleTypeDisplay!.trim().isNotEmpty)
                ? apiVehicle.vehicleTypeDisplay!.trim()
                : apiVehicle.vehicleType.trim()));
    final vehicleTypeLabel = (apiVehicle.vehicleTypeDisplay != null &&
            apiVehicle.vehicleTypeDisplay!.trim().isNotEmpty)
        ? apiVehicle.vehicleTypeDisplay!.trim()
        : apiVehicle.vehicleType.trim();
    final statusLabel = (apiVehicle.statusDisplay != null &&
            apiVehicle.statusDisplay!.trim().isNotEmpty)
        ? apiVehicle.statusDisplay!.trim()
        : apiVehicle.status.trim();
    final rcNum = apiVehicle.rcBookNumber?.trim() ?? '';
    final partnerRoleValue = (apiVehicle.partnerLabel != null &&
            apiVehicle.partnerLabel!.trim().isNotEmpty)
        ? apiVehicle.partnerLabel!.trim()
        : (apiVehicle.partnerType?.trim() ?? '');

    String valueOrDash(String? val) {
      final clean = val?.trim() ?? '';
      if (clean.isEmpty || clean.toLowerCase() == 'null') {
        return '-';
      }
      return clean;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Vehicle Summary Hero Card
        CooliCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              VehicleIllustration(type: vehicle.type, size: 80),
              if (titleText.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  titleText,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.titleMedium.copyWith(
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                  ),
                ),
              ],
              if (apiVehicle.vehicleNumber.trim().isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  apiVehicle.vehicleNumber.trim(),
                  style: AppTextStyles.captionBold.copyWith(
                    color: AppColors.primaryBlue,
                    fontSize: 14,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  if (statusLabel.isNotEmpty)
                    StatusBadge(
                      label: statusLabel,
                      type: apiVehicle.status.toLowerCase() == 'available' ||
                              apiVehicle.status.toLowerCase() == 'active'
                          ? BadgeType.success
                          : BadgeType.neutral,
                      icon: Icons.circle,
                      isCompact: true,
                    ),
                  apiVehicle.isVerified
                      ? StatusBadge.verified('Verified', true)
                      : StatusBadge.pending('Pending Verification', true),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Vehicle Specifications Card
        CooliCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Vehicle Details',
                style: AppTextStyles.titleMedium.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: 15.5,
                ),
              ),
              const SizedBox(height: 10),
              InfoRow(
                label: 'Vehicle Type',
                value: valueOrDash(vehicleTypeLabel),
              ),
              InfoRow(label: 'Brand', value: valueOrDash(apiVehicle.brand)),
              InfoRow(label: 'Model', value: valueOrDash(apiVehicle.model)),
              InfoRow(
                label: 'Registration Number',
                value: valueOrDash(apiVehicle.vehicleNumber),
              ),
              InfoRow(
                label: 'Capacity',
                value: valueOrDash(apiVehicle.capacity),
              ),
              InfoRow(
                label: 'Fuel Type',
                value: valueOrDash(apiVehicle.fuelType),
              ),
              InfoRow(
                label: 'Status',
                value: valueOrDash(statusLabel),
              ),
              InfoRow(
                label: 'RC Book Number',
                value: valueOrDash(rcNum),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Registered Driver / Partner Card
        if ((apiVehicle.driverName != null &&
                apiVehicle.driverName!.trim().isNotEmpty) ||
            (apiVehicle.driverMobile != null &&
                apiVehicle.driverMobile!.trim().isNotEmpty) ||
            partnerRoleValue.isNotEmpty) ...[
          CooliCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Registered Partner',
                  style: AppTextStyles.titleMedium.copyWith(
                    fontWeight: FontWeight.w800,
                    fontSize: 15.5,
                  ),
                ),
                const SizedBox(height: 10),
                if (apiVehicle.driverName != null &&
                    apiVehicle.driverName!.trim().isNotEmpty)
                  InfoRow(
                    label: 'Driver Name',
                    value: apiVehicle.driverName!.trim(),
                  ),
                if (apiVehicle.driverMobile != null &&
                    apiVehicle.driverMobile!.trim().isNotEmpty)
                  InfoRow(
                    label: 'Mobile Number',
                    value: apiVehicle.driverMobile!.trim(),
                  ),
                if (partnerRoleValue.isNotEmpty)
                  InfoRow(
                    label: 'Partner Role',
                    value: partnerRoleValue,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],

        // Vehicle Documents Summary Card
        CooliCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Vehicle Documents',
                style: AppTextStyles.titleMedium.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: 15.5,
                ),
              ),
              const SizedBox(height: 10),
              InfoRow(
                label: 'RC Document',
                value: valueOrDash(apiVehicle.rcDocument),
              ),
              InfoRow(
                label: 'Insurance Document',
                value: valueOrDash(apiVehicle.insuranceDocument),
              ),
              InfoRow(
                label: 'Fitness Certificate',
                value: valueOrDash(apiVehicle.fitnessCertificate),
              ),
              InfoRow(
                label: 'Permit Document',
                value: valueOrDash(apiVehicle.permitDocument),
              ),
              InfoRow(
                label: 'Pollution Certificate',
                value: valueOrDash(apiVehicle.pollutionCertificate),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final vehicleState = ref.watch(vehicleNotifierProvider);
    final partner = ref.watch(partnerNotifierProvider).partner;
    final allVehicles = vehicleState.vehicles;

    final isFleetOwner = partner.role == PartnerRole.fleetOwner;
    final isTruckDriver = partner.role == PartnerRole.truckDriver;
    final isPorterOrRider =
        partner.role == PartnerRole.porter || partner.role == PartnerRole.rider;

    // Filter vehicles for fleet owner tabs (strictly commercial trucks and containers)
    final filteredVehicles = isFleetOwner
        ? allVehicles.where((v) {
            if (v.type != VehicleType.heavyTruck && v.type != VehicleType.container) {
              return false;
            }
            switch (_selectedFleetFilter) {
              case 'heavy':
                return v.type == VehicleType.heavyTruck;
              case 'container':
                return v.type == VehicleType.container;
              case 'assigned':
                return v.assignedDriverName != null;
              case 'unassigned':
                return v.assignedDriverName == null;
              default:
                return true;
            }
          }).toList()
        : allVehicles;

    final assignedCount =
        allVehicles.where((v) => v.assignedDriverName != null).length;
    final unassignedCount =
        allVehicles.where((v) => v.assignedDriverName == null).length;

    String screenTitle;
    String screenSubtitle;
    Color roleColor;

    switch (partner.role) {
      case PartnerRole.rider:
        screenTitle = 'My Vehicle';
        screenSubtitle = 'Vehicle details linked to your profile.';
        roleColor = AppColors.primaryBlue;
        break;
      case PartnerRole.porter:
        screenTitle = 'My Vehicle';
        screenSubtitle = 'Vehicle details linked to your profile.';
        roleColor = const Color(0xFFD97706);
        break;
      case PartnerRole.truckDriver:
        screenTitle = 'Heavy Freight Trucks';
        screenSubtitle =
            'Registered commercial freight truck linked under K.V. Logistics Fleet.';
        roleColor = AppColors.secondaryPurple;
        break;
      case PartnerRole.fleetOwner:
        screenTitle = 'Commercial Truck Fleet';
        screenSubtitle =
            'All heavy commercial trucks and container carriers registered under K.V. Logistics.';
        roleColor = const Color(0xFF059669);
        break;
    }

    return AppScaffold(
      body: RefreshIndicator(
        onRefresh: () =>
            ref.read(vehicleNotifierProvider.notifier).loadVehicles(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Screen Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        screenTitle,
                        style: AppTextStyles.headline
                            .copyWith(fontWeight: FontWeight.w900),
                      ),
                      Container(
                        margin: const EdgeInsets.only(top: 2),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: roleColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'REGISTERED: ${(isPorterOrRider && vehicleState.porterVehicleDetails?.partnerLabel?.trim().isNotEmpty == true ? vehicleState.porterVehicleDetails!.partnerLabel!.trim() : partner.role.title).toUpperCase()}',
                          style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: roleColor),
                        ),
                      ),
                    ],
                  ),
                  if (!isPorterOrRider)
                    IconButton(
                      icon: Icon(
                          Icons.add_circle_outline_rounded,
                          color: roleColor,
                          size: 28),
                      tooltip: isFleetOwner ? 'Add Fleet Truck' : 'Add Vehicle',
                      onPressed: () => context.push('/vehicles/add'),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                screenSubtitle,
                style: AppTextStyles.bodyMedium.copyWith(fontSize: 13),
              ),

              // Fleet Owner Comprehensive Overview Card
              if (isFleetOwner) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF065F46), Color(0xFF047857)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF047857).withOpacity(0.2),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(Icons.domain_rounded,
                                    color: Colors.white, size: 20),
                              ),
                              const SizedBox(width: 8),
                              const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'K.V. Logistics Fleet Hub',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15,
                                    ),
                                  ),
                                  Text(
                                    'Fleet Owner: Suresh Nair (CP50901)',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${allVehicles.length} FLEET TRUCKS',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Column(
                              children: [
                                Text(
                                  '${allVehicles.length}',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900),
                                ),
                                const Text('Total Trucks',
                                    style: TextStyle(
                                        color: Colors.white70, fontSize: 10)),
                              ],
                            ),
                            Container(
                                width: 1, height: 24, color: Colors.white24),
                            Column(
                              children: [
                                Text(
                                  '$assignedCount',
                                  style: const TextStyle(
                                      color: Color(0xFF6EE7B7),
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900),
                                ),
                                const Text('Drivers Assigned',
                                    style: TextStyle(
                                        color: Colors.white70, fontSize: 10)),
                              ],
                            ),
                            Container(
                                width: 1, height: 24, color: Colors.white24),
                            Column(
                              children: [
                                Text(
                                  '$unassignedCount',
                                  style: TextStyle(
                                      color: unassignedCount > 0
                                          ? const Color(0xFFFCD34D)
                                          : Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900),
                                ),
                                const Text('Unassigned',
                                    style: TextStyle(
                                        color: Colors.white70, fontSize: 10)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Fleet Filter Chips (Commercial Heavy Trucks & Containers Only)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      FilterChipWidget(
                        label: 'All Fleet Trucks (${allVehicles.length})',
                        isSelected: _selectedFleetFilter == 'all',
                        onTap: () =>
                            setState(() => _selectedFleetFilter = 'all'),
                      ),
                      const SizedBox(width: 8),
                      FilterChipWidget(
                        label: 'Heavy Multi-Axle (16T - 28T)',
                        isSelected: _selectedFleetFilter == 'heavy',
                        onTap: () =>
                            setState(() => _selectedFleetFilter = 'heavy'),
                      ),
                      const SizedBox(width: 8),
                      FilterChipWidget(
                        label: 'Closed Containers (19T - 35T)',
                        isSelected: _selectedFleetFilter == 'container',
                        onTap: () =>
                            setState(() => _selectedFleetFilter = 'container'),
                      ),
                      const SizedBox(width: 8),
                      FilterChipWidget(
                        label: 'Assigned Drivers ($assignedCount)',
                        isSelected: _selectedFleetFilter == 'assigned',
                        onTap: () =>
                            setState(() => _selectedFleetFilter = 'assigned'),
                      ),
                      const SizedBox(width: 8),
                      FilterChipWidget(
                        label: 'Unassigned Trucks ($unassignedCount)',
                        isSelected: _selectedFleetFilter == 'unassigned',
                        onTap: () => setState(
                            () => _selectedFleetFilter = 'unassigned'),
                      ),
                    ],
                  ),
                ),
              ] else if (isTruckDriver) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEDE9FE),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFC4B5FD)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.domain_rounded,
                          color: Color(0xFF6D28D9), size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Fleet Affiliation: K.V. Logistics',
                              style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF5B21B6),
                                  fontSize: 12.5),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Fleet Owner: Suresh Nair • Your assigned commercial carrier is displayed below.',
                              style: const TextStyle(
                                  color: Color(0xFF6D28D9), fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 18),
              if (vehicleState.isLoading)
                const LoadingState(message: 'Loading registered vehicles...')
              else if (filteredVehicles.isEmpty && vehicleState.error != null)
                EmptyState(
                  icon: Icons.cloud_off_rounded,
                  title: 'Could Not Load Vehicle',
                  message: vehicleState.error!,
                  actionLabel: 'RETRY',
                  onAction: () =>
                      ref.read(vehicleNotifierProvider.notifier).loadVehicles(),
                )
              else if (filteredVehicles.isEmpty)
                EmptyState(
                  icon: Icons.directions_car_rounded,
                  title: 'No Vehicles Added Yet',
                  message: isPorterOrRider
                      ? 'No vehicle details added in registration.'
                      : 'Add a vehicle to start receiving job requests and managing dispatch.',
                  actionLabel: isPorterOrRider ? null : 'ADD VEHICLE',
                  onAction:
                      isPorterOrRider ? null : () => context.push('/vehicles/add'),
                )
              else if (isPorterOrRider &&
                  vehicleState.porterVehicleDetails != null &&
                  filteredVehicles.isNotEmpty)
                _buildPorterVehicleScreen(
                  context,
                  vehicleState.porterVehicleDetails!,
                  filteredVehicles.first,
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filteredVehicles.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final vehicle = filteredVehicles[index];
                    return CooliVehicleCard(
                      vehicle: vehicle,
                      isFleetView: isFleetOwner,
                      onAssignDriver: isFleetOwner
                          ? () => _showAssignDriverDialog(context, vehicle)
                          : null,
                      onDelete: isFleetOwner
                          ? () => _showDeleteVehicleWarningDialog(context, vehicle)
                          : null,
                      onViewDetails: () {
                        context.push('/vehicles/details', extra: vehicle);
                      },
                      onSetActive: () {
                        ref
                            .read(vehicleNotifierProvider.notifier)
                            .setActiveVehicle(vehicle.id);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('${vehicle.makeModel} set as active commercial vehicle.'),
                            backgroundColor: AppColors.success,
                          ),
                        );
                      },
                    );
                  },
                ),
              if (!isPorterOrRider) ...[
                const SizedBox(height: 24),
                CooliSecondaryButton(
                  label: isFleetOwner
                      ? '+ REGISTER NEW FLEET TRUCK'
                      : '+ REGISTER NEW VEHICLE',
                  icon: Icons.add_rounded,
                  onPressed: () => context.push('/vehicles/add'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
