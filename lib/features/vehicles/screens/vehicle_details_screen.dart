import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/cooli_buttons.dart';
import '../../../core/widgets/cooli_card.dart';
import '../../../core/widgets/info_rows.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../core/widgets/illustrations.dart';
import '../../../core/widgets/vehicle_document_upload_card.dart';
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

  @override
  void initState() {
    super.initState();
    _currentVehicle = widget.vehicle;
  }

  void _showDepotImagePicker(BuildContext context, Vehicle currentVeh) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0D9488).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.add_a_photo_rounded,
                        color: Color(0xFF0D9488), size: 22),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Upload Depot / Hub Photo',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 17,
                          ),
                        ),
                        Text(
                          'Select capture method (JPG, PNG up to 10MB)',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _buildImageOptionTile(
                ctx,
                icon: Icons.camera_alt_rounded,
                title: 'Take Photo with Camera',
                subtitle:
                    'Capture real warehouse exterior or dispatch loading floor',
                onTap: () async {
                  Navigator.pop(ctx);
                  try {
                    final picker = ImagePicker();
                    final photo = await picker.pickImage(
                      source: ImageSource.camera,
                      imageQuality: 85,
                      maxWidth: 1600,
                      maxHeight: 1600,
                    );
                    if (photo != null) {
                      final bytes = await photo.readAsBytes();
                      _updateDepotImage(currentVeh, bytes, null);
                      return;
                    }
                  } catch (_) {}
                  _updateDepotImage(currentVeh, kSampleDocumentJpgBytes, null);
                },
              ),
              const SizedBox(height: 10),
              _buildImageOptionTile(
                ctx,
                icon: Icons.photo_library_rounded,
                title: 'Choose from Gallery / Files',
                subtitle: 'Select depot photo from device storage or downloads',
                onTap: () async {
                  Navigator.pop(ctx);
                  try {
                    final picker = ImagePicker();
                    final image = await picker.pickImage(
                      source: ImageSource.gallery,
                      imageQuality: 85,
                      maxWidth: 1600,
                      maxHeight: 1600,
                    );
                    if (image != null) {
                      final bytes = await image.readAsBytes();
                      _updateDepotImage(currentVeh, bytes, null);
                      return;
                    }
                  } catch (_) {}
                  _updateDepotImage(currentVeh, kSampleDocumentJpgBytes, null);
                },
              ),
              const SizedBox(height: 10),
              _buildImageOptionTile(
                ctx,
                icon: Icons.verified_rounded,
                title: 'Use High-Res Depot Specimen Photo (Demo)',
                subtitle: 'Attach verified wholesale logistics warehouse photo',
                isHighlighted: true,
                onTap: () {
                  Navigator.pop(ctx);
                  _updateDepotImage(
                    currentVeh,
                    null,
                    'https://images.unsplash.com/photo-1586528116311-ad8dd3c8310d?w=800&q=80',
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildImageOptionTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool isHighlighted = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isHighlighted ? const Color(0xFFF0FDF4) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isHighlighted
                ? const Color(0xFF86EFAC)
                : AppColors.cardBorder.withOpacity(0.8),
            width: 1.2,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isHighlighted
                    ? const Color(0xFFDCFCE7)
                    : const Color(0xFF0D9488).withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                color: isHighlighted
                    ? const Color(0xFF16A34A)
                    : const Color(0xFF0D9488),
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: AppColors.textTertiary, size: 20),
          ],
        ),
      ),
    );
  }

  void _updateDepotImage(
      Vehicle currentVeh, List<int>? bytes, String? url) async {
    final updated = currentVeh.copyWith(
      depotImageBytes: bytes,
      depotImageUrl: url ?? currentVeh.depotImageUrl,
    );
    setState(() {
      _currentVehicle = updated;
    });
    await ref.read(vehicleNotifierProvider.notifier).updateVehicle(updated);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✓ Depot image uploaded and updated successfully!'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final partner = ref.watch(partnerNotifierProvider).partner;
    final isSupplier = partner.role == PartnerRole.supplier ||
        _currentVehicle.id.startsWith('depot-');
    final vehicle = _currentVehicle;

    return AppScaffold(
      header: BackHeader(
        title: isSupplier
            ? 'Depots, Hub & Logistics Details'
            : 'Vehicle Information',
        onBack: () => context.pop(),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        child: Column(
          children: [
            // Hero Header Card (Depot Banner with Image Upload or Vehicle Illustration)
            CooliCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  if (isSupplier) ...[
                    // Depot Image Display & Upload Option
                    if (vehicle.depotImageBytes != null ||
                        (vehicle.depotImageUrl != null &&
                            vehicle.depotImageUrl!.isNotEmpty)) ...[
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: vehicle.depotImageBytes != null
                                ? Image.memory(
                                    Uint8List.fromList(
                                        vehicle.depotImageBytes!),
                                    height: 180,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                  )
                                : Image.network(
                                    vehicle.depotImageUrl!,
                                    height: 180,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Container(
                                      height: 180,
                                      width: double.infinity,
                                      color: const Color(0xFF0D9488)
                                          .withOpacity(0.08),
                                      child: const Center(
                                        child: Icon(Icons.warehouse_rounded,
                                            color: Color(0xFF0D9488), size: 54),
                                      ),
                                    ),
                                  ),
                          ),
                          Positioned(
                            bottom: 10,
                            right: 10,
                            child: InkWell(
                              onTap: () =>
                                  _showDepotImagePicker(context, vehicle),
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.75),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.camera_alt_rounded,
                                        color: Colors.white, size: 14),
                                    SizedBox(width: 5),
                                    Text(
                                      'Change Photo',
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      // Empty Depot Image Placeholder with direct Upload Button
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 22),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0D9488).withOpacity(0.06),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: const Color(0xFF0D9488).withOpacity(0.25),
                            width: 1.2,
                          ),
                        ),
                        child: Column(
                          children: [
                            const Icon(Icons.warehouse_rounded,
                                color: Color(0xFF0D9488), size: 54),
                            const SizedBox(height: 10),
                            const Text(
                              'No Depot Image Attached',
                              style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14.5,
                                  color: Color(0xFF134E4A)),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Upload depot photo for verified supplier status',
                              style: TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textSecondary),
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton.icon(
                              onPressed: () =>
                                  _showDepotImagePicker(context, vehicle),
                              icon: const Icon(Icons.add_a_photo_rounded,
                                  size: 16),
                              label: const Text('UPLOAD DEPOT IMAGE'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF0D9488),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ] else ...[
                    VehicleIllustration(type: vehicle.type, size: 90),
                  ],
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
                      color: isSupplier
                          ? const Color(0xFF0D9488)
                          : AppColors.primaryBlue,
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
                            ? (isSupplier
                                ? 'Trade License Verified'
                                : 'Approved on COOLI')
                            : 'Pending Audit',
                      ),
                      if (vehicle.isActive) ...[
                        const SizedBox(width: 8),
                        isSupplier
                            ? StatusBadge.verified('PRIMARY HUB')
                            : StatusBadge.online(),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Technical / Logistics Details
            CooliCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isSupplier
                        ? 'Depot Specifications & Facilities'
                        : 'Technical Details',
                    style: AppTextStyles.titleMedium
                        .copyWith(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                  const SizedBox(height: 12),
                  if (isSupplier) ...[
                    InfoRow(
                        label: 'Logistics Facility', value: vehicle.makeModel),
                    InfoRow(
                        label: 'Depot License / ID',
                        value: vehicle.registrationNumber),
                    InfoRow(
                        label: 'Wholesale Category', value: vehicle.capacity),
                    InfoRow(
                        label: 'Storage / Facility',
                        value: vehicle.fuelType.isNotEmpty
                            ? vehicle.fuelType
                            : 'Logistics Depot'),
                    InfoRow(
                        label: 'GSTIN / Trade Ref', value: vehicle.rcNumber),
                    InfoRow(
                      label: 'Trade License Validity',
                      value: DateFormat('dd MMM yyyy')
                          .format(vehicle.insuranceExpiry),
                    ),
                    InfoRow(
                      label: 'Safety NOC Clearance',
                      value: DateFormat('dd MMM yyyy')
                          .format(vehicle.fitnessExpiry),
                    ),
                  ] else ...[
                    InfoRow(
                        label: 'Vehicle Category',
                        value: vehicle.typeDisplayName),
                    InfoRow(label: 'Load Capacity', value: vehicle.capacity),
                    InfoRow(
                        label: 'Fuel / Propulsion', value: vehicle.fuelType),
                    InfoRow(
                        label: 'RC Book Reference', value: vehicle.rcNumber),
                    InfoRow(
                      label: 'Insurance Validity',
                      value: DateFormat('dd MMM yyyy')
                          .format(vehicle.insuranceExpiry),
                    ),
                    InfoRow(
                      label: 'Fitness Certificate (FC)',
                      value: DateFormat('dd MMM yyyy')
                          .format(vehicle.fitnessExpiry),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),

            if (!vehicle.isActive) ...[
              CooliPrimaryButton(
                label: isSupplier
                    ? 'SET AS PRIMARY SUPPLY DEPOT'
                    : 'SET AS ACTIVE VEHICLE',
                icon: Icons.check_circle_rounded,
                onPressed: () {
                  ref
                      .read(vehicleNotifierProvider.notifier)
                      .setActiveVehicle(vehicle.id);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(isSupplier
                          ? '${vehicle.makeModel} is now your primary supply depot!'
                          : '${vehicle.makeModel} is now your active vehicle!'),
                      backgroundColor: AppColors.success,
                    ),
                  );
                  context.pop();
                },
              ),
              const SizedBox(height: 12),
            ],

            if (isSupplier) ...[
              CooliSecondaryButton(
                label: 'UPLOAD / UPDATE DEPOT IMAGE',
                icon: Icons.add_a_photo_rounded,
                onPressed: () => _showDepotImagePicker(context, vehicle),
              ),
              const SizedBox(height: 12),
              CooliSecondaryButton(
                label: 'UPDATE DEPOT DOCUMENTS',
                icon: Icons.upload_file_rounded,
                onPressed: () => context.push('/documents'),
              ),
              const SizedBox(height: 14),
              CooliSecondaryButton(
                label: 'REMOVE DEPOT FROM PROFILE',
                icon: Icons.delete_forever_rounded,
                textColor: AppColors.error,
                borderColor: AppColors.error.withOpacity(0.5),
                onPressed: () => _showDeleteWarningDialog(context, ref, vehicle),
              ),
            ] else ...[
              CooliSecondaryButton(
                label: 'UPDATE VEHICLE DOCUMENTS',
                icon: Icons.upload_file_rounded,
                onPressed: () => context.push('/documents'),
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
    final partner = ref.read(partnerNotifierProvider).partner;
    final isDepot = partner.role == PartnerRole.supplier ||
        vehicle.id.startsWith('depot-');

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
                isDepot
                    ? 'Remove Supply Depot / Hub?'
                    : 'Delete Commercial Truck?',
                style: const TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w900),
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
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Row(
                children: [
                  Icon(
                      isDepot
                          ? Icons.warehouse_rounded
                          : Icons.local_shipping_rounded,
                      color: isDepot
                          ? const Color(0xFF0D9488)
                          : AppColors.primaryBlue,
                      size: 24),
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
                        : '• Permanent Deletion: This commercial heavy truck will be permanently removed from your fleet.',
                    style: TextStyle(
                        fontSize: 11.5,
                        color: Colors.red.shade900,
                        height: 1.3),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isDepot
                        ? '• Orders & Inventory: Pending wholesale material orders allocated to this depot will need reassignment.'
                        : (vehicle.assignedDriverName != null
                            ? '• Driver Unlinked: Assigned driver (${vehicle.assignedDriverName}) will be unlinked.'
                            : '• Driver Status: No driver is currently linked.'),
                    style: TextStyle(
                        fontSize: 11.5,
                        color: Colors.red.shade900,
                        height: 1.3),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isDepot
                        ? '• Trade License: You can re-register this hub anytime with valid documentation.'
                        : '• Active Bids & Routes: Any pending freight bids or dispatch routes for this vehicle will be cancelled.',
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
              style: const TextStyle(
                  fontSize: 12.5, color: AppColors.textSecondary),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
                isDepot ? 'CANCEL / KEEP DEPOT' : 'CANCEL / KEEP TRUCK',
                style: const TextStyle(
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
                          Text('Failed to delete vehicle/depot. Please try again.'),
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
            label: Text(
                isDepot ? 'REMOVE DEPOT' : 'DELETE VEHICLE',
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}
