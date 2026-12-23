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
import '../../../core/widgets/vehicle_document_upload_card.dart';
import '../../../models/api/api_models.dart';
import '../../../models/models.dart';
import '../../../providers/providers.dart';

class AddVehicleScreen extends ConsumerStatefulWidget {
  final Vehicle? vehicle;

  const AddVehicleScreen({super.key, this.vehicle});

  @override
  ConsumerState<AddVehicleScreen> createState() => _AddVehicleScreenState();
}

class _AddVehicleScreenState extends ConsumerState<AddVehicleScreen> {
  final _formKey = GlobalKey<FormState>();
  final _modelController = TextEditingController();
  final _regNumberController = TextEditingController();
  final _capacityController = TextEditingController();
  final _rcController = TextEditingController();

  VehicleType _selectedType = VehicleType.miniTruck;
  String _fuelType = 'Diesel';
  List<RideVehicleType> _transportVehicleTypes = const [];
  String? _selectedTransportCategory;
  bool _isLoadingTransportTypes = false;

  String? _rcDocFileName;
  List<int>? _rcDocBytes;
  String? _pollutionDocFileName;
  List<int>? _pollutionDocBytes;
  String? _insuranceDocFileName;
  List<int>? _insuranceDocBytes;

  bool get _isUpdating => widget.vehicle != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.vehicle;
    if (existing != null) {
      _selectedType = existing.type;
      _modelController.text = existing.makeModel;
      _regNumberController.text = existing.registrationNumber;
      _capacityController.text = existing.capacity;
      _rcController.text = existing.rcNumber;
      const fuelOptions = ['Diesel', 'EV', 'CNG', 'Petrol'];
      _fuelType = fuelOptions.firstWhere(
        (f) => f.toLowerCase() == existing.fuelType.trim().toLowerCase(),
        orElse: () => 'Diesel',
      );
      _rcDocFileName = existing.rcDocument;
      _rcDocBytes = existing.rcDocumentBytes;
      _pollutionDocFileName = existing.pollutionCertificate;
      _pollutionDocBytes = existing.pollutionCertificateBytes;
      _insuranceDocFileName = existing.insuranceDocument;
      _insuranceDocBytes = existing.insuranceDocumentBytes;
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final partner = ref.read(partnerNotifierProvider).partner;
        if (partner.role == PartnerRole.fleetOwner ||
            partner.role == PartnerRole.truckDriver) {
          setState(() {
            _selectedType = VehicleType.heavyTruck;
          });
        }
        if (partner.role == PartnerRole.fleetOwner &&
            !partner.isRentalPartner) {
          _loadTransportVehicleTypes();
        }
      });
    }
    if (existing != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final partner = ref.read(partnerNotifierProvider).partner;
        if (partner.role == PartnerRole.fleetOwner &&
            !partner.isRentalPartner) {
          _loadTransportVehicleTypes();
        }
      });
    }
  }

  VehicleType _mapTransportCategoryToVehicleType(String categoryName) {
    final lower = categoryName.trim().toLowerCase();
    if (lower.contains('container')) return VehicleType.container;
    if (lower.contains('mini') || lower.contains('small')) {
      return VehicleType.miniTruck;
    }
    if (lower.contains('pickup') || lower.contains('medium')) {
      return VehicleType.pickupTruck;
    }
    return VehicleType.heavyTruck;
  }

  Future<void> _loadTransportVehicleTypes() async {
    if (_isLoadingTransportTypes) return;
    setState(() => _isLoadingTransportTypes = true);
    try {
      final types = await ref
          .read(driverApiRepositoryProvider)
          .getTransportVehicleTypes();
      if (!mounted) return;
      final activeTypes = types
          .where((type) =>
              type.isActive &&
              (type.serviceName.trim().isEmpty ||
                  type.serviceName.trim().toLowerCase() == 'transport'))
          .toList(growable: false);
      setState(() {
        _transportVehicleTypes = activeTypes;
        _isLoadingTransportTypes = false;
        if (activeTypes.isNotEmpty) {
          final currentMatch = activeTypes
              .where((t) =>
                  _mapTransportCategoryToVehicleType(t.name) == _selectedType)
              .firstOrNull;
          _selectedTransportCategory ??=
              currentMatch?.name ?? activeTypes.first.name;
          _selectedType =
              _mapTransportCategoryToVehicleType(_selectedTransportCategory!);
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() => _isLoadingTransportTypes = false);
      }
    }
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
    final isTruckOnly = partner.role == PartnerRole.fleetOwner ||
        partner.role == PartnerRole.truckDriver;

    if (_isUpdating) {
      final base = widget.vehicle!;
      final updatedVeh = base.copyWith(
        fleetOwnerId: base.fleetOwnerId ??
            (partner.role == PartnerRole.fleetOwner ? partner.id : null),
        type: _selectedType,
        makeModel: model.isNotEmpty ? model : base.makeModel,
        registrationNumber:
            reg.isNotEmpty ? reg.toUpperCase() : base.registrationNumber,
        capacity: partner.role == PartnerRole.fleetOwner
            ? base.capacity
            : (cap.isNotEmpty ? cap : base.capacity),
        fuelType:
            partner.role == PartnerRole.fleetOwner ? base.fuelType : _fuelType,
        rcNumber: partner.role == PartnerRole.fleetOwner
            ? base.rcNumber
            : (rcNum.isNotEmpty ? rcNum.toUpperCase() : base.rcNumber),
        rcDocument: _rcDocFileName,
        rcDocumentBytes: _rcDocBytes,
        pollutionCertificate: partner.role == PartnerRole.fleetOwner
            ? null
            : _pollutionDocFileName,
        pollutionCertificateBytes: partner.role == PartnerRole.fleetOwner
            ? null
            : _pollutionDocBytes,
        insuranceDocument: partner.role == PartnerRole.fleetOwner
            ? null
            : _insuranceDocFileName,
        insuranceDocumentBytes: partner.role == PartnerRole.fleetOwner
            ? null
            : _insuranceDocBytes,
      );

      final success = await ref
          .read(vehicleNotifierProvider.notifier)
          .updateVehicle(updatedVeh);
      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Vehicle updated successfully!'),
              backgroundColor: AppColors.success,
            ),
          );
          context.pop(updatedVeh);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to update vehicle. Please try again.'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
      return;
    }

    if (partner.role == PartnerRole.fleetOwner && !partner.isRentalPartner) {
      if (model.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter truck make & model name.'),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }
      if (reg.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter truck registration number.'),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }
      final defaultCapacity = switch (_selectedType) {
        VehicleType.miniTruck => '1.5 Ton',
        VehicleType.pickupTruck => '5.0 Ton',
        VehicleType.container => '20.0 Ton',
        _ => '16.0 Ton',
      };
      final newVeh = Vehicle(
        id: 'veh-${DateTime.now().millisecondsSinceEpoch % 10000}',
        partnerId: partner.id,
        fleetOwnerId: partner.id,
        type: _selectedType,
        makeModel: model,
        registrationNumber: reg.toUpperCase(),
        capacity: defaultCapacity,
        fuelType: 'diesel',
        verificationState: VehicleVerificationState.pending,
        rcNumber: reg.toUpperCase(),
        rcDocument: _rcDocFileName,
        rcDocumentBytes: _rcDocBytes,
      );

      final success =
          await ref.read(vehicleNotifierProvider.notifier).addVehicle(newVeh);
      if (!mounted) return;
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Vehicle & supporting documents submitted successfully for RTO verification!'),
            backgroundColor: AppColors.success,
          ),
        );
        context.pop();
      } else {
        final errorMsg = ref.read(vehicleNotifierProvider).error;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMsg ?? 'Failed to register fleet truck.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
      return;
    }

    if (model.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isTruckOnly
              ? 'Please enter truck make & model name.'
              : 'Please enter vehicle make & model name.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (model.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vehicle model name must be at least 3 characters.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (reg.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isTruckOnly
              ? 'Please enter truck registration number.'
              : 'Please enter vehicle registration number.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (!RegExp(r'^[A-Z]{2}[0-9A-Z\s-]{4,14}$', caseSensitive: false)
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
          content: Text(isTruckOnly
              ? 'Please enter truck payload tonnage (e.g. 28.0 Ton).'
              : 'Please enter payload capacity (e.g. 1.5 Ton).'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (rcNum.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter vehicle RC Book number.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (rcNum.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('RC Book number must be at least 6 characters.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final newVeh = Vehicle(
      id: 'veh-${DateTime.now().millisecondsSinceEpoch % 10000}',
      partnerId: partner.id,
      fleetOwnerId: partner.role == PartnerRole.fleetOwner ? partner.id : null,
      type: _selectedType,
      makeModel: model,
      registrationNumber: reg.toUpperCase(),
      capacity: cap,
      fuelType: _fuelType,
      verificationState: VehicleVerificationState.pending,
      rcNumber: rcNum.toUpperCase(),
      rcDocument: _rcDocFileName,
      rcDocumentBytes: _rcDocBytes,
      pollutionCertificate: _pollutionDocFileName,
      pollutionCertificateBytes: _pollutionDocBytes,
      insuranceDocument: _insuranceDocFileName,
      insuranceDocumentBytes: _insuranceDocBytes,
    );

    final success =
        await ref.read(vehicleNotifierProvider.notifier).addVehicle(newVeh);
    if (!mounted) return;
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(partner.isRentalPartner
              ? 'Rental vehicle added successfully!'
              : 'Vehicle & supporting documents submitted successfully for RTO verification!'),
          backgroundColor: AppColors.success,
        ),
      );
      context.pop();
    } else {
      final errorMsg = ref.read(vehicleNotifierProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMsg ?? 'Failed to add vehicle. Please try again.'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final partner = ref.watch(partnerNotifierProvider).partner;
    final isRental = partner.isRentalPartner;
    final isTruckOnly = !isRental &&
        (partner.role == PartnerRole.fleetOwner ||
            partner.role == PartnerRole.truckDriver);
    final isFleetOwner = !isRental && partner.role == PartnerRole.fleetOwner;

    final availableTypes = isTruckOnly
        ? [VehicleType.heavyTruck, VehicleType.container]
        : (partner.role == PartnerRole.porter
            ? [
                VehicleType.tataAce,
                VehicleType.miniTruck,
                VehicleType.pickupTruck,
              ]
            : (partner.role == PartnerRole.rider
                ? [
                    VehicleType.auto,
                    VehicleType.bike,
                    VehicleType.car,
                    VehicleType.premiumCar,
                  ]
                : VehicleType.values));

    final effectiveSelectedType = availableTypes.contains(_selectedType)
        ? _selectedType
        : availableTypes.first;

    return AppScaffold(
      header: BackHeader(
        title: isRental
            ? 'Add New Rental Vehicle'
            : (isFleetOwner
                ? 'Register Fleet Truck'
                : (isTruckOnly ? 'Add Heavy Freight Truck' : 'Add New Vehicle')),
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
                isTruckOnly ? 'Commercial Truck Category' : 'Vehicle Category',
                style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w700, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 8),
              if (isRental)
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.cardBorder, width: 1.2),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.car_rental_rounded,
                          color: AppColors.primaryBlue, size: 20),
                      const SizedBox(width: 10),
                      Text(
                        'Rental',
                        style: AppTextStyles.body.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                )
              else if (isFleetOwner && _transportVehicleTypes.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.cardBorder, width: 1.2),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: _transportVehicleTypes.any(
                              (t) => t.name == _selectedTransportCategory)
                          ? _selectedTransportCategory
                          : _transportVehicleTypes.first.name,
                      items: _transportVehicleTypes.map((t) {
                        return DropdownMenuItem<String>(
                          value: t.name,
                          child: Text(t.name, style: AppTextStyles.body),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _selectedTransportCategory = val;
                            _selectedType =
                                _mapTransportCategoryToVehicleType(val);
                          });
                        }
                      },
                    ),
                  ),
                )
              else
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
                          case VehicleType.tataAce:
                            label = 'Tata Ace';
                            break;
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
                          case VehicleType.car:
                            label = 'Car';
                            break;
                          case VehicleType.premiumCar:
                            label = 'Premium Car';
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

              CooliTextField(
                controller: _modelController,
                label: isTruckOnly
                    ? 'Truck Make & Model Name'
                    : 'Make & Model Name',
                hintText: isRental
                    ? 'e.g. Toyota Innova'
                    : (isTruckOnly
                        ? 'e.g. BharatBenz 2823R, Ashok Leyland 16T'
                        : 'e.g. Tata Ace Gold, Bolero Maxi Truck'),
                prefixIcon: Icon(isRental
                    ? Icons.directions_car_outlined
                    : Icons.local_shipping_outlined),
              ),
              const SizedBox(height: 16),

              CooliTextField(
                controller: _regNumberController,
                label: isTruckOnly
                    ? 'Truck Registration Number'
                    : 'Registration Number',
                hintText: isRental
                    ? 'e.g. KL01AB1234'
                    : (isTruckOnly ? 'e.g. KL 08 TR 9012' : 'e.g. KL 07 AB 1234'),
                prefixIcon: const Icon(Icons.confirmation_number_outlined),
              ),
              const SizedBox(height: 16),

              if (!isFleetOwner) ...[
                Row(
                  children: [
                    Expanded(
                      child: CooliTextField(
                        controller: _capacityController,
                        label: isTruckOnly
                            ? 'Payload (Tonnage)'
                            : 'Payload Capacity',
                        hintText: isRental
                            ? 'e.g. 7'
                            : (isTruckOnly
                                ? 'e.g. 28.0 Ton, 35.0 Ton'
                                : 'e.g. 1.5 Ton, 750 kg'),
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
                  hintText:
                      isRental ? 'e.g. KL012345' : 'e.g. KL07AB12349012',
                  prefixIcon: const Icon(Icons.badge_outlined),
                ),
                const SizedBox(height: 24),
              ] else
                const SizedBox(height: 8),

              if (!isRental) ...[
                Row(
                  children: [
                    const Icon(Icons.folder_shared_rounded,
                        color: AppColors.primaryBlue, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Supporting Documents',
                      style: AppTextStyles.titleMedium
                          .copyWith(fontWeight: FontWeight.w800, fontSize: 16),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Upload digital copies or scan original vehicle certificates for RTO compliance and instant approval.',
                  style: AppTextStyles.bodySmall
                      .copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 14),

                // 1. RC Book
                VehicleDocumentUploadCard(
                  title: 'RC Book Document',
                  subtitle: 'Registration Certificate (Front & Back Copy)',
                  icon: Icons.badge_outlined,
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

                if (!isFleetOwner) ...[
                  // 2. Pollution Certificate
                  VehicleDocumentUploadCard(
                    title: 'Pollution Certificate (PUC)',
                    subtitle: 'Valid Emission Test / Pollution Under Control',
                    icon: Icons.eco_outlined,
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
                    title: 'Vehicle Insurance Policy',
                    subtitle: 'Commercial Comprehensive / Third-party Policy',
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
                ],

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
                          'Attached documents are automatically verified and linked to your Partner Profile & RTO record.',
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
              ],

              CooliPrimaryButton(
                label: _isUpdating
                    ? 'UPDATE VEHICLE'
                    : (isRental
                        ? 'REGISTER RENTAL VEHICLE'
                        : (isFleetOwner
                            ? 'REGISTER FLEET TRUCK'
                            : (isTruckOnly
                                ? 'REGISTER FREIGHT TRUCK'
                                : 'REGISTER VEHICLE'))),
                icon: Icons.check_circle_rounded,
                isLoading: ref.watch(vehicleNotifierProvider).isLoading,
                onPressed: _onSaveVehicle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
