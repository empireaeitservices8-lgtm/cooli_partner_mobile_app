import 'package:cooli_partner/models/partner.dart';
import 'package:cooli_partner/models/vehicle.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/cooli_buttons.dart';
import '../../../core/widgets/cooli_cards_specialized.dart';
import '../../../core/widgets/cooli_text_fields.dart';
import '../../../core/widgets/selection_widgets.dart';
import '../../../core/widgets/state_views.dart';
import '../../../providers/providers.dart';

class VehiclesListScreen extends ConsumerStatefulWidget {
  const VehiclesListScreen({super.key});

  @override
  ConsumerState<VehiclesListScreen> createState() => _VehiclesListScreenState();
}

class _VehiclesListScreenState extends ConsumerState<VehiclesListScreen> {
  String _selectedFleetFilter = 'all';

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
    final isDepot = vehicle.id.startsWith('depot-') ||
        ref.read(partnerNotifierProvider).partner.role == PartnerRole.supplier;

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
            Expanded(
              child: Text(
                isDepot ? 'Remove Supply Depot / Hub?' : 'Delete Commercial Truck?',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Vehicle / Depot Info Strip
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Row(
                children: [
                  Icon(isDepot ? Icons.warehouse_rounded : Icons.local_shipping_rounded,
                      color: isDepot ? const Color(0xFF0D9488) : AppColors.primaryBlue, size: 24),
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
                    isDepot
                        ? '• Permanent Removal: This wholesale depot / logistics hub will be removed from your supplier registry.'
                        : '• Permanent Deletion: This commercial heavy freight truck will be immediately removed from your fleet.',
                    style: TextStyle(
                        fontSize: 11.5,
                        color: Colors.red.shade900,
                        height: 1.3),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isDepot
                        ? '• Order Fulfillment: Any incoming wholesale orders linked to this hub must be re-routed to an active depot.'
                        : (vehicle.assignedDriverName != null
                            ? '• Driver Unlinked: Assigned driver (${vehicle.assignedDriverName}) will be unlinked and reassigned to standby.'
                            : '• Driver Status: No driver is currently linked.'),
                    style: TextStyle(
                        fontSize: 11.5,
                        color: Colors.red.shade900,
                        height: 1.3),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isDepot
                        ? '• GST & Trade License: You can re-register this hub at any time with valid documentation.'
                        : '• Active Bids & Dispatch: Any pending freight biddings or dispatch routes for this truck will be revoked.',
                    style: TextStyle(
                        fontSize: 11.5,
                        color: Colors.red.shade900,
                        height: 1.3),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              isDepot
                  ? 'Are you sure you want to remove this supply depot from your profile?'
                  : 'Are you sure you want to permanently delete this commercial vehicle from your fleet?',
              style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isDepot ? 'CANCEL / KEEP DEPOT' : 'CANCEL / KEEP TRUCK',
                style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.black54)),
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

  @override
  Widget build(BuildContext context) {
    final vehicleState = ref.watch(vehicleNotifierProvider);
    final partner = ref.watch(partnerNotifierProvider).partner;
    final allVehicles = vehicleState.vehicles;

    final isFleetOwner = partner.role == PartnerRole.fleetOwner;
    final isTruckDriver = partner.role == PartnerRole.truckDriver;
    final isSupplier = partner.role == PartnerRole.supplier;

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
        screenTitle = 'My Cabs & Vehicles';
        screenSubtitle =
            'Registered passenger taxis, cabs, and autos linked to your Rider profile.';
        roleColor = AppColors.primaryBlue;
        break;
      case PartnerRole.porter:
        screenTitle = 'My Mini-Trucks';
        screenSubtitle =
            'Registered Tata Ace and cargo carriers linked to your Porter profile.';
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
      case PartnerRole.supplier:
        screenTitle = 'Depots, Hub & Logistics';
        screenSubtitle =
            'Registered wholesale warehouses, supply hubs, and logistics depots linked to your Supplier profile.';
        roleColor = const Color(0xFF0D9488);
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
                          'REGISTERED: ${partner.role.title.toUpperCase()}',
                          style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: roleColor),
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: Icon(
                        isSupplier
                            ? Icons.add_business_rounded
                            : Icons.add_circle_outline_rounded,
                        color: roleColor,
                        size: 28),
                    tooltip: isSupplier
                        ? 'Add Depot / Logistics Hub'
                        : (isFleetOwner ? 'Add Fleet Truck' : 'Add Vehicle'),
                    onPressed: () => context.push('/vehicles/add'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                screenSubtitle,
                style: AppTextStyles.bodyMedium.copyWith(fontSize: 13),
              ),

              // Supplier Depots & Hub Logistics Overview Card
              if (isSupplier) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF0F766E), Color(0xFF0D9488)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0D9488).withOpacity(0.2),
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
                                child: const Icon(Icons.warehouse_rounded,
                                    color: Colors.white, size: 20),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    partner.name.contains('(')
                                        ? partner.name.split('(').last.replaceAll(')', '').trim()
                                        : 'K.V. Industrial Logistics Hub',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15,
                                    ),
                                  ),
                                  Text(
                                    'Supplier: ${partner.name.split('(').first.trim()} (${partner.id})',
                                    style: const TextStyle(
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
                              '${allVehicles.length} DEPOTS / HUBS',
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
                                const Text('Total Depots',
                                    style: TextStyle(
                                        color: Colors.white70, fontSize: 10)),
                              ],
                            ),
                            Container(
                                width: 1, height: 24, color: Colors.white24),
                            const Column(
                              children: [
                                Text(
                                  'Active Hub',
                                  style: TextStyle(
                                      color: Color(0xFF6EE7B7),
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900),
                                ),
                                Text('Dispatch State',
                                    style: TextStyle(
                                        color: Colors.white70, fontSize: 10)),
                              ],
                            ),
                            Container(
                                width: 1, height: 24, color: Colors.white24),
                            const Column(
                              children: [
                                Text(
                                  'Verified',
                                  style: TextStyle(
                                      color: Color(0xFF5EEAD4),
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900),
                                ),
                                Text('GSTIN & Trade',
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
              ],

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
                LoadingState(
                    message: isSupplier
                        ? 'Loading registered depots & hubs...'
                        : 'Loading registered vehicles...')
              else if (filteredVehicles.isEmpty)
                EmptyState(
                  icon: isSupplier
                      ? Icons.warehouse_rounded
                      : Icons.directions_car_rounded,
                  title: isSupplier
                      ? 'No Depots or Logistics Hubs Registered'
                      : 'No Vehicles Added Yet',
                  message: isSupplier
                      ? 'Add your wholesale inventory warehouse, materials depot, or logistics dispatch hub to fulfill bulk orders.'
                      : 'Add a vehicle to start receiving job requests and managing dispatch.',
                  actionLabel: isSupplier
                      ? 'REGISTER DEPOT / HUB'
                      : 'ADD VEHICLE',
                  onAction: () => context.push('/vehicles/add'),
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
                      isSupplierView: isSupplier,
                      onAssignDriver: isFleetOwner
                          ? () => _showAssignDriverDialog(context, vehicle)
                          : null,
                      onDelete: (isFleetOwner || isSupplier)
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
                            content: Text(isSupplier
                                ? '${vehicle.makeModel} set as primary supply depot.'
                                : '${vehicle.makeModel} set as active commercial vehicle.'),
                            backgroundColor: AppColors.success,
                          ),
                        );
                      },
                    );
                  },
                ),
              const SizedBox(height: 24),
              CooliSecondaryButton(
                label: isSupplier
                    ? '+ REGISTER NEW DEPOT / HUB'
                    : (isFleetOwner
                        ? '+ REGISTER NEW FLEET TRUCK'
                        : '+ REGISTER NEW VEHICLE'),
                icon: isSupplier
                    ? Icons.add_business_rounded
                    : Icons.add_rounded,
                onPressed: () => context.push('/vehicles/add'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
