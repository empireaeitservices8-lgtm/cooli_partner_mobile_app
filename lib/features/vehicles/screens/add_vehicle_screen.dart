import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/cooli_buttons.dart';
import '../../../core/widgets/cooli_text_fields.dart';
import '../../../core/widgets/cooli_card.dart';
import '../../../core/widgets/vehicle_document_upload_card.dart';
import '../../../models/models.dart';
import '../../../providers/providers.dart';

class AddVehicleScreen extends ConsumerStatefulWidget {
  const AddVehicleScreen({super.key});

  @override
  ConsumerState<AddVehicleScreen> createState() => _AddVehicleScreenState();
}

class _AddVehicleScreenState extends ConsumerState<AddVehicleScreen> {
  final _formKey = GlobalKey<FormState>();

  VehicleType _selectedType = VehicleType.miniTruck;
  String _fuelType = 'Diesel';
  final _modelController = TextEditingController();
  final _regNumberController = TextEditingController();
  final _capacityController = TextEditingController();
  final _rcController = TextEditingController();

  // Supporting documents
  String? _depotImageFileName;
  List<int>? _depotImageBytes;
  String? _rcDocFileName;
  List<int>? _rcDocBytes;
  String? _pollutionDocFileName;
  List<int>? _pollutionDocBytes;
  String? _insuranceDocFileName;
  List<int>? _insuranceDocBytes;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final partner = ref.read(partnerNotifierProvider).partner;
      if (partner.role == PartnerRole.fleetOwner ||
          partner.role == PartnerRole.truckDriver) {
        setState(() {
          _selectedType = VehicleType.heavyTruck;
        });
      } else if (partner.role == PartnerRole.supplier) {
        setState(() {
          _selectedType = VehicleType.container;
          _fuelType = 'Logistics Depot';
        });
      }
    });
  }

  @override
  void dispose() {
    _modelController.dispose();
    _regNumberController.dispose();
    _capacityController.dispose();
    _rcController.dispose();
    super.dispose();
  }

  void _onSaveVehicle() async {
    final model = _modelController.text.trim();
    final reg = _regNumberController.text.trim();
    final cap = _capacityController.text.trim();
    final rcNum = _rcController.text.trim();

    final partner = ref.read(partnerNotifierProvider).partner;
    final isSupplier = partner.role == PartnerRole.supplier;
    final isTruckOnly = partner.role == PartnerRole.fleetOwner ||
        partner.role == PartnerRole.truckDriver;

    if (model.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isSupplier
              ? 'Please enter depot or warehouse name.'
              : (isTruckOnly
                  ? 'Please enter truck make & model name.'
                  : 'Please enter vehicle make & model name.')),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (model.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isSupplier
              ? 'Depot name must be at least 3 characters.'
              : 'Vehicle model name must be at least 3 characters.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (reg.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isSupplier
              ? 'Please enter depot license / ID number.'
              : (isTruckOnly
                  ? 'Please enter truck registration number.'
                  : 'Please enter vehicle registration number.')),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (!isSupplier &&
        !RegExp(r'^[A-Z]{2}[0-9A-Z\s-]{4,14}$', caseSensitive: false)
            .hasMatch(reg)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Please enter a valid registration number (e.g. KL 08 TR 9012).'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (cap.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isSupplier
              ? 'Please enter wholesale supplies category (e.g. Building Materials & Cement).'
              : (isTruckOnly
                  ? 'Please enter truck payload tonnage (e.g. 28.0 Ton).'
                  : 'Please enter payload capacity (e.g. 1.5 Ton).')),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (rcNum.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isSupplier
              ? 'Please enter depot trade license or GSTIN number.'
              : 'Please enter vehicle RC Book number.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (rcNum.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isSupplier
              ? 'Depot trade license / GSTIN must be at least 6 characters.'
              : 'RC Book number must be at least 6 characters.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final newVeh = Vehicle(
      id: isSupplier
          ? 'depot-${DateTime.now().millisecondsSinceEpoch % 10000}'
          : 'veh-${DateTime.now().millisecondsSinceEpoch % 10000}',
      partnerId: partner.id,
      fleetOwnerId: partner.role == PartnerRole.fleetOwner ? partner.id : null,
      type: isSupplier ? VehicleType.container : _selectedType,
      makeModel: model,
      registrationNumber: reg.toUpperCase(),
      capacity: cap,
      fuelType: isSupplier ? 'Logistics Depot' : _fuelType,
      verificationState: VehicleVerificationState.pending,
      rcNumber: rcNum.toUpperCase(),
      insuranceExpiry: DateTime.now().add(const Duration(days: 365)),
      fitnessExpiry: DateTime.now().add(const Duration(days: 730)),
      depotImageBytes: _depotImageBytes,
      depotImageUrl: isSupplier
          ? (_depotImageBytes != null
              ? null
              : 'https://images.unsplash.com/photo-1586528116311-ad8dd3c8310d?w=800&q=80')
          : null,
      rcDocument: _rcDocFileName,
      rcDocumentBytes: _rcDocBytes,
      pollutionCertificate: _pollutionDocFileName,
      pollutionCertificateBytes: _pollutionDocBytes,
      insuranceDocument: _insuranceDocFileName,
      insuranceDocumentBytes: _insuranceDocBytes,
    );

    final success =
        await ref.read(vehicleNotifierProvider.notifier).addVehicle(newVeh);
    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isSupplier
              ? '✓ Depot & Logistics Hub registered successfully!'
              : 'Vehicle & supporting documents submitted successfully for RTO verification!'),
          backgroundColor: AppColors.success,
        ),
      );
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final partner = ref.watch(partnerNotifierProvider).partner;
    final isSupplier = partner.role == PartnerRole.supplier;
    final isTruckOnly = partner.role == PartnerRole.fleetOwner ||
        partner.role == PartnerRole.truckDriver;
    final isFleetOwner = partner.role == PartnerRole.fleetOwner;

    final availableTypes = isTruckOnly
        ? [VehicleType.heavyTruck, VehicleType.container]
        : (partner.role == PartnerRole.porter
            ? [VehicleType.miniTruck, VehicleType.pickupTruck]
            : (partner.role == PartnerRole.rider
                ? [VehicleType.auto, VehicleType.bike]
                : VehicleType.values));

    final effectiveSelectedType = availableTypes.contains(_selectedType)
        ? _selectedType
        : availableTypes.first;

    return AppScaffold(
      header: BackHeader(
        title: isSupplier
            ? 'Register Depot / Logistics Hub'
            : (isFleetOwner
                ? 'Register Fleet Truck'
                : (isTruckOnly
                    ? 'Add Heavy Freight Truck'
                    : 'Add New Vehicle')),
        onBack: () => context.pop(),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isSupplier) ...[
                Text(
                  isTruckOnly ? 'Commercial Truck Category' : 'Vehicle Category',
                  style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.cardBorder, width: 1.2),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<VehicleType>(
                      isExpanded: true,
                      value: effectiveSelectedType,
                      items: availableTypes.map((v) {
                        String label;
                        switch (v) {
                          case VehicleType.miniTruck:
                            label = 'Mini Truck (Tata Ace, Dost)';
                            break;
                          case VehicleType.pickupTruck:
                            label = 'Pickup Truck (Mahindra Bolero)';
                            break;
                          case VehicleType.heavyTruck:
                            label =
                                'Heavy Commercial Truck (16T - 28T Multi-Axle)';
                            break;
                          case VehicleType.auto:
                            label = '3-Wheeler Cargo Auto';
                            break;
                          case VehicleType.bike:
                            label = '2-Wheeler Delivery Bike';
                            break;
                          case VehicleType.container:
                            label = 'Closed Container Carrier (19T - 35T)';
                            break;
                        }
                        return DropdownMenuItem(
                            value: v,
                            child: Text(label, style: AppTextStyles.body));
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedType = val);
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              CooliTextField(
                controller: _modelController,
                label: isSupplier
                    ? 'Depot / Hub / Warehouse Name'
                    : (isTruckOnly
                        ? 'Truck Make & Model Name'
                        : 'Make & Model Name'),
                hintText: isSupplier
                    ? 'e.g. K.V. Central Industrial Logistics Hub'
                    : (isTruckOnly
                        ? 'e.g. BharatBenz 2823R, Ashok Leyland 16T'
                        : 'e.g. Tata Ace Gold, Bolero Maxi Truck'),
                prefixIcon: Icon(isSupplier
                    ? Icons.storefront_outlined
                    : Icons.local_shipping_outlined),
              ),
              const SizedBox(height: 16),

              CooliTextField(
                controller: _regNumberController,
                label: isSupplier
                    ? 'Depot License / ID'
                    : (isTruckOnly
                        ? 'Truck Registration Number'
                        : 'Registration Number'),
                hintText: isSupplier
                    ? 'e.g. DEPOT-KER-ERN-9021'
                    : (isTruckOnly
                        ? 'e.g. KL 08 TR 9012'
                        : 'e.g. KL 07 AB 1234'),
                prefixIcon: const Icon(Icons.confirmation_number_outlined),
              ),
              const SizedBox(height: 16),

              if (isSupplier) ...[
                CooliTextField(
                  controller: _capacityController,
                  label: 'Wholesale Material / Inventory Category',
                  hintText:
                      'e.g. Building Materials & Hardware, Cement, FMCG Wholesale',
                  prefixIcon: const Icon(Icons.category_outlined,
                      color: Color(0xFF0D9488)),
                ),
                const SizedBox(height: 16),
                CooliTextField(
                  controller: _rcController,
                  label: 'Depot GSTIN / Trade License Number',
                  hintText: 'e.g. GSTIN-32AABCK1234F1Z8',
                  prefixIcon: const Icon(Icons.badge_outlined),
                ),
              ] else ...[
                Row(
                  children: [
                    Expanded(
                      child: CooliTextField(
                        controller: _capacityController,
                        label: isTruckOnly
                            ? 'Payload (Tonnage)'
                            : 'Payload Capacity',
                        hintText: isTruckOnly
                            ? 'e.g. 28.0 Ton, 35.0 Ton'
                            : 'e.g. 1.5 Ton, 750 kg',
                        prefixIcon: const Icon(Icons.scale_rounded),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Fuel Type',
                            style: AppTextStyles.bodyMedium.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            height: 54,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                  color: AppColors.cardBorder, width: 1.2),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                isExpanded: true,
                                value: _fuelType,
                                items:
                                    ['Diesel', 'EV', 'CNG', 'Petrol'].map((f) {
                                  return DropdownMenuItem(
                                      value: f,
                                      child:
                                          Text(f, style: AppTextStyles.body));
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() => _fuelType = val);
                                  }
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                CooliTextField(
                  controller: _rcController,
                  label: 'RC Book Number',
                  hintText: 'e.g. KL07AB12349012',
                  prefixIcon: const Icon(Icons.badge_outlined),
                ),
              ],
              const SizedBox(height: 24),

              Row(
                children: [
                  Icon(
                      isSupplier
                          ? Icons.warehouse_rounded
                          : Icons.folder_shared_rounded,
                      color: isSupplier
                          ? const Color(0xFF0D9488)
                          : AppColors.primaryBlue,
                      size: 20),
                  const SizedBox(width: 8),
                  Text(
                    isSupplier
                        ? 'Depot Image & Verification Documents'
                        : 'Supporting Documents',
                    style: AppTextStyles.titleMedium
                        .copyWith(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                isSupplier
                    ? 'Upload depot exterior/interior photo, Trade License, and Safety clearance for fast approval.'
                    : 'Upload digital copies or scan original vehicle certificates for RTO compliance and instant approval.',
                style: AppTextStyles.bodySmall
                    .copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 14),

              // Depot Photo Upload (for Supplier)
              if (isSupplier) ...[
                VehicleDocumentUploadCard(
                  title: 'Depot / Hub Photograph',
                  subtitle:
                      'Capture or upload warehouse exterior, entrance, or storage layout',
                  icon: Icons.add_a_photo_rounded,
                  fileName: _depotImageFileName,
                  documentBytes: _depotImageBytes,
                  isUploaded: _depotImageFileName != null,
                  isRequired: false,
                  onDocumentPicked: (name, bytes) {
                    setState(() {
                      _depotImageFileName = name;
                      _depotImageBytes = bytes;
                    });
                  },
                  onRemove: () {
                    setState(() {
                      _depotImageFileName = null;
                      _depotImageBytes = null;
                    });
                  },
                ),
                const SizedBox(height: 12),
              ],

              // 1. RC Book / Trade License
              VehicleDocumentUploadCard(
                title: isSupplier
                    ? 'Depot Trade License / GST Proof'
                    : 'RC Book Document',
                subtitle: isSupplier
                    ? 'Valid Trade License certificate or GST Registration'
                    : 'Registration Certificate (Front & Back Copy)',
                icon: isSupplier
                    ? Icons.verified_user_outlined
                    : Icons.badge_outlined,
                fileName: _rcDocFileName,
                documentBytes: _rcDocBytes,
                isUploaded: _rcDocFileName != null,
                onDocumentPicked: (name, bytes) {
                  setState(() {
                    _rcDocFileName = name;
                    _rcDocBytes = bytes;
                  });
                },
                onRemove: () {
                  setState(() {
                    _rcDocFileName = null;
                    _rcDocBytes = null;
                  });
                },
              ),

              // 2. Pollution Certificate / Safety NOC
              VehicleDocumentUploadCard(
                title: isSupplier
                    ? 'Depot Safety & NOC Certificate'
                    : 'Pollution Certificate (PUC)',
                subtitle: isSupplier
                    ? 'Fire Safety NOC or Warehouse Lease agreement'
                    : 'Valid Emission Test / Pollution Under Control',
                icon: isSupplier
                    ? Icons.verified_outlined
                    : Icons.eco_outlined,
                fileName: _pollutionDocFileName,
                documentBytes: _pollutionDocBytes,
                isUploaded: _pollutionDocFileName != null,
                onDocumentPicked: (name, bytes) {
                  setState(() {
                    _pollutionDocFileName = name;
                    _pollutionDocBytes = bytes;
                  });
                },
                onRemove: () {
                  setState(() {
                    _pollutionDocFileName = null;
                    _pollutionDocBytes = null;
                  });
                },
              ),

              // 3. Insurance Document
              VehicleDocumentUploadCard(
                title: isSupplier
                    ? 'Commercial Inventory Insurance'
                    : 'Vehicle Insurance Policy',
                subtitle: isSupplier
                    ? 'Warehouse Stock & Goods In Transit Cover'
                    : 'Commercial Comprehensive / Third-party Policy',
                icon: Icons.shield_outlined,
                fileName: _insuranceDocFileName,
                documentBytes: _insuranceDocBytes,
                isUploaded: _insuranceDocFileName != null,
                onDocumentPicked: (name, bytes) {
                  setState(() {
                    _insuranceDocFileName = name;
                    _insuranceDocBytes = bytes;
                  });
                },
                onRemove: () {
                  setState(() {
                    _insuranceDocFileName = null;
                    _insuranceDocBytes = null;
                  });
                },
              ),

              const SizedBox(height: 16),

              CooliCard(
                backgroundColor: const Color(0xFFF0FDF4),
                border: Border.all(color: AppColors.success.withOpacity(0.3)),
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    const Icon(Icons.verified_user_rounded,
                        color: AppColors.success, size: 24),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        isSupplier
                            ? 'Attached depot images & documents are securely verified for verified wholesale supplier credentials.'
                            : 'Attached documents are automatically verified and linked to your Partner Profile & RTO record.',
                        style: AppTextStyles.caption.copyWith(
                            color: AppColors.success,
                            height: 1.3,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              CooliPrimaryButton(
                label: isSupplier
                    ? 'REGISTER DEPOT / HUB'
                    : (isFleetOwner
                        ? 'REGISTER FLEET TRUCK'
                        : (isTruckOnly
                            ? 'REGISTER FREIGHT TRUCK'
                            : 'REGISTER VEHICLE')),
                icon: Icons.check_circle_rounded,
                onPressed: _onSaveVehicle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
