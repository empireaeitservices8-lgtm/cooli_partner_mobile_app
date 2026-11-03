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
  final _capacityController = TextEditingController(text: '1.5 Ton');
  final _rcController = TextEditingController();

  // Supporting documents
  String? _rcDocFileName;
  List<int>? _rcDocBytes;
  String? _pollutionDocFileName;
  List<int>? _pollutionDocBytes;
  String? _insuranceDocFileName;
  List<int>? _insuranceDocBytes;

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

    if (model.isEmpty || reg.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please complete model name and registration number.')),
      );
      return;
    }

    final partner = ref.read(partnerNotifierProvider).partner;
    final rcNum = _rcController.text.trim().isEmpty ? 'KL07TEMP${DateTime.now().millisecond}' : _rcController.text.trim();

    final newVeh = Vehicle(
      id: 'veh-${DateTime.now().millisecondsSinceEpoch % 10000}',
      partnerId: partner.id,
      type: _selectedType,
      makeModel: model,
      registrationNumber: reg.toUpperCase(),
      capacity: cap,
      fuelType: _fuelType,
      verificationState: VehicleVerificationState.pending,
      rcNumber: rcNum,
      insuranceExpiry: DateTime.now().add(const Duration(days: 365)),
      fitnessExpiry: DateTime.now().add(const Duration(days: 730)),
      rcDocument: _rcDocFileName,
      rcDocumentBytes: _rcDocBytes,
      pollutionCertificate: _pollutionDocFileName,
      pollutionCertificateBytes: _pollutionDocBytes,
      insuranceDocument: _insuranceDocFileName,
      insuranceDocumentBytes: _insuranceDocBytes,
    );

    final success = await ref.read(vehicleNotifierProvider.notifier).addVehicle(newVeh);
    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vehicle & supporting documents submitted successfully for RTO verification!'),
          backgroundColor: AppColors.success,
        ),
      );
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      header: BackHeader(
        title: 'Add New Vehicle',
        onBack: () => context.pop(),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Vehicle Category',
                style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700, color: AppColors.textPrimary),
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
                    value: _selectedType,
                    items: VehicleType.values.map((v) {
                      String label;
                      switch (v) {
                        case VehicleType.miniTruck:
                          label = 'Mini Truck (Tata Ace, Dost)';
                          break;
                        case VehicleType.pickupTruck:
                          label = 'Pickup Truck (Mahindra Bolero)';
                          break;
                        case VehicleType.heavyTruck:
                          label = 'Heavy Commercial Truck (10-16 Ton)';
                          break;
                        case VehicleType.auto:
                          label = '3-Wheeler Cargo Auto';
                          break;
                        case VehicleType.bike:
                          label = '2-Wheeler Delivery Bike';
                          break;
                        case VehicleType.container:
                          label = 'Closed Container Truck';
                          break;
                      }
                      return DropdownMenuItem(value: v, child: Text(label, style: AppTextStyles.body));
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedType = val);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),

              CooliTextField(
                controller: _modelController,
                label: 'Make & Model Name',
                hintText: 'e.g. Tata Ace Gold, Bolero Maxi Truck',
                prefixIcon: const Icon(Icons.local_shipping_outlined),
              ),
              const SizedBox(height: 16),

              CooliTextField(
                controller: _regNumberController,
                label: 'Registration Number',
                hintText: 'e.g. KL 07 AB 1234',
                prefixIcon: const Icon(Icons.confirmation_number_outlined),
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: CooliTextField(
                      controller: _capacityController,
                      label: 'Payload Capacity',
                      hintText: 'e.g. 1.5 Ton, 750 kg',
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
                          style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          height: 54,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.cardBorder, width: 1.2),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              isExpanded: true,
                              value: _fuelType,
                              items: ['Diesel', 'EV', 'CNG', 'Petrol'].map((f) {
                                return DropdownMenuItem(value: f, child: Text(f, style: AppTextStyles.body));
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) setState(() => _fuelType = val);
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
              const SizedBox(height: 24),
              Row(
                children: [
                  const Icon(Icons.folder_shared_rounded, color: AppColors.primaryBlue, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Supporting Documents',
                    style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Upload digital copies or scan original vehicle certificates for RTO compliance and instant approval.',
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 14),

              // 1. RC Book
              VehicleDocumentUploadCard(
                title: 'RC Book Document',
                subtitle: 'Registration Certificate (Front & Back Copy)',
                icon: Icons.badge_outlined,
                fileName: _rcDocFileName,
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

              // 2. Pollution Certificate
              VehicleDocumentUploadCard(
                title: 'Pollution Certificate (PUC)',
                subtitle: 'Valid Emission Test / Pollution Under Control',
                icon: Icons.eco_outlined,
                fileName: _pollutionDocFileName,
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
                title: 'Vehicle Insurance Policy',
                subtitle: 'Commercial Comprehensive / Third-party Policy',
                icon: Icons.shield_outlined,
                fileName: _insuranceDocFileName,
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
                    const Icon(Icons.verified_user_rounded, color: AppColors.success, size: 24),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Attached documents are automatically verified and linked to your Partner Profile & RTO record.',
                        style: AppTextStyles.caption.copyWith(color: AppColors.success, height: 1.3, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              CooliPrimaryButton(
                label: 'REGISTER VEHICLE',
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
