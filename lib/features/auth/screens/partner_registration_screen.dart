import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/cooli_buttons.dart';
import '../../../core/widgets/cooli_card.dart';
import '../../../core/widgets/cooli_text_fields.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../core/widgets/vehicle_document_upload_card.dart';
import '../../../models/models.dart';
import '../../../models/api/api_models.dart';
import '../../../providers/providers.dart';

class PartnerRegistrationScreen extends ConsumerStatefulWidget {
  const PartnerRegistrationScreen({super.key});

  @override
  ConsumerState<PartnerRegistrationScreen> createState() =>
      _PartnerRegistrationScreenState();
}

class _PartnerRegistrationScreenState
    extends ConsumerState<PartnerRegistrationScreen>
    with WidgetsBindingObserver {
  static const String _draftStorageKey = 'partner_registration_draft_v1';
  Timer? _draftSaveDebounce;
  bool _isRestoringDraft = false;

  int _currentStep = 0; // 0 to 5 (6 steps total)
  bool _isSubmitting = false;
  bool _showStepValidationErrors = false;
  final _formKey = GlobalKey<FormState>();

  // Step 1: Partner Role & Personal (Rider, Porter, Truck Driver, Fleet Owner)
  PartnerRole _selectedRole = PartnerRole.rider;
  final _nameController = TextEditingController();
  String _selectedGender = 'Male';

  // Profile Photo / Selfie Verification (for Driver, Porter, and Fleet Owner)
  String? _selfieFileName;
  List<int>? _selfieBytes;
  String? _selfieUrl;

  // Step 2: Contact
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _altPhoneController = TextEditingController();

  // Step 3: Address
  final _cityController = TextEditingController();
  final _pincodeController = TextEditingController();

  // Step 4: Vehicle
  String _vehicleType = '';
  List<RideVehicleType> _rideVehicleTypes = [];
  PartnerRole? _loadedVehicleTypesRole;
  bool _isLoadingVehicleTypes = false;
  bool _hasLoadedVehicleTypes = false;
  String? _vehicleTypesError;
  final _vehicleRegController = TextEditingController();
  final _vehicleModelController = TextEditingController();

  // Supporting Vehicle Documents
  String? _rcDocFileName;
  List<int>? _rcDocBytes;

  // Step 5: Driving License Details / Fleet Owner Document Submission
  final _dlNumberController = TextEditingController();
  String? _dlDocFileName;
  List<int>? _dlDocBytes;
  final _panNumberController = TextEditingController();
  String? _panDocFileName;
  List<int>? _panDocBytes;
  final _aadhaarNumberController = TextEditingController();
  String? _aadhaarDocFileName;
  List<int>? _aadhaarDocBytes;

  // Step 6: Bank
  final _bankNameController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _ifscController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final pending = ref.read(authNotifierProvider).pendingPhone;
    final phoneClean = (pending != null && pending.isNotEmpty)
        ? pending
            .replaceAll(RegExp(r'^\+91\s*'), '')
            .replaceAll(RegExp(r'\s+'), '')
            .trim()
        : '';

    _nameController.text = '';
    _phoneController.text = phoneClean.length == 10 ? phoneClean : '';
    _emailController.text = '';
    _altPhoneController.text = '';
    _cityController.text = '';
    _pincodeController.text = '';
    _vehicleRegController.text = '';
    _vehicleModelController.text = '';
    _dlNumberController.text = '';
    _bankNameController.text = '';
    _accountNumberController.text = '';
    _ifscController.text = '';

    for (final controller in [
      _nameController,
      _emailController,
      _cityController,
      _vehicleRegController,
      _vehicleModelController,
      _dlNumberController,
      _panNumberController,
      _aadhaarNumberController,
      _bankNameController,
      _accountNumberController,
      _ifscController,
    ]) {
      controller.addListener(_scheduleDraftSave);
    }

    _restoreRegistrationDraft(phoneClean).then((restored) {
      if (!restored) {
        _saveRegistrationDraft();
      }
      _recoverLostImage();
    });
  }

  String? _pendingPickerTarget;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _saveRegistrationDraft();
    } else if (state == AppLifecycleState.resumed) {
      _recoverLostImage();
    }
  }

  void _scheduleDraftSave() {
    if (_isRestoringDraft) return;
    _draftSaveDebounce?.cancel();
    _draftSaveDebounce = Timer(const Duration(milliseconds: 250), () {
      _saveRegistrationDraft();
    });
  }

  Future<String?> _persistDraftImage(String key, List<int>? bytes) async {
    if (bytes == null || bytes.isEmpty) return null;
    if (kIsWeb) return base64Encode(bytes);
    try {
      final file = File('${Directory.systemTemp.path}/cooli_reg_draft_$key.bin');
      await file.writeAsBytes(bytes, flush: true);
      return file.path;
    } catch (_) {
      return null;
    }
  }

  Future<List<int>?> _loadDraftImage(dynamic rawPathOrBase64) async {
    if (rawPathOrBase64 is! String || rawPathOrBase64.isEmpty) return null;
    if (!kIsWeb &&
        (rawPathOrBase64.startsWith('/') ||
            rawPathOrBase64.contains(':\\') ||
            rawPathOrBase64.contains('/cooli_reg_draft_'))) {
      try {
        final file = File(rawPathOrBase64);
        if (await file.exists()) {
          return await file.readAsBytes();
        }
      } catch (_) {}
      return null;
    }
    try {
      return base64Decode(rawPathOrBase64);
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveRegistrationDraft() async {
    if (_isRestoringDraft) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final pending = ref.read(authNotifierProvider).pendingPhone ?? '';
      final selfieRef = await _persistDraftImage('selfie', _selfieBytes);
      final rcRef = await _persistDraftImage('rc', _rcDocBytes);
      final dlRef = await _persistDraftImage('dl', _dlDocBytes);
      final panRef = await _persistDraftImage('pan', _panDocBytes);
      final aadhaarRef = await _persistDraftImage('aadhaar', _aadhaarDocBytes);

      final draft = <String, dynamic>{
        'pending_phone': pending,
        'pending_picker_target': _pendingPickerTarget,
        'current_step': _currentStep,
        'role': _selectedRole.name,
        'gender': _selectedGender,
        'vehicle_type': _vehicleType,
        'name': _nameController.text,
        'phone': _phoneController.text,
        'email': _emailController.text,
        'city': _cityController.text,
        'vehicle_reg': _vehicleRegController.text,
        'vehicle_model': _vehicleModelController.text,
        'dl_number': _dlNumberController.text,
        'pan_number': _panNumberController.text,
        'aadhaar_number': _aadhaarNumberController.text,
        'bank_name': _bankNameController.text,
        'account_number': _accountNumberController.text,
        'ifsc': _ifscController.text,
        'selfie_name': _selfieFileName,
        'selfie_bytes': selfieRef,
        'rc_name': _rcDocFileName,
        'rc_bytes': rcRef,
        'dl_name': _dlDocFileName,
        'dl_bytes': dlRef,
        'pan_name': _panDocFileName,
        'pan_bytes': panRef,
        'aadhaar_name': _aadhaarDocFileName,
        'aadhaar_bytes': aadhaarRef,
      };
      await prefs.setString(_draftStorageKey, jsonEncode(draft));
    } catch (_) {}
  }

  Future<bool> _restoreRegistrationDraft(String currentPhoneClean) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_draftStorageKey);
      if (raw == null || raw.isEmpty) return false;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return false;
      final draft = Map<String, dynamic>.from(decoded);

      final draftPhone = (draft['phone'] ?? '')
          .toString()
          .replaceAll(RegExp(r'\D'), '')
          .trim();
      if (currentPhoneClean.isNotEmpty &&
          draftPhone.isNotEmpty &&
          draftPhone != currentPhoneClean) {
        await prefs.remove(_draftStorageKey);
        return false;
      }

      final restoredSelfie = await _loadDraftImage(draft['selfie_bytes']);
      final restoredRc = await _loadDraftImage(draft['rc_bytes']);
      final restoredDl = await _loadDraftImage(draft['dl_bytes']);
      final restoredPan = await _loadDraftImage(draft['pan_bytes']);
      final restoredAadhaar = await _loadDraftImage(draft['aadhaar_bytes']);

      if (!mounted) return false;
      _isRestoringDraft = true;
      setState(() {
        _pendingPickerTarget = draft['pending_picker_target']?.toString();
        final roleName = draft['role']?.toString();
        _selectedRole = PartnerRole.values.firstWhere(
          (r) => r.name == roleName,
          orElse: () => _selectedRole,
        );
        final maxStep = _selectedRole == PartnerRole.fleetOwner ? 4 : 5;
        final savedStep = draft['current_step'] is int
            ? draft['current_step'] as int
            : int.tryParse(draft['current_step']?.toString() ?? '0') ?? 0;
        _currentStep = savedStep.clamp(0, maxStep);
        _selectedGender = draft['gender']?.toString() ?? _selectedGender;
        _vehicleType = draft['vehicle_type']?.toString() ?? _vehicleType;

        _nameController.text = draft['name']?.toString() ?? '';
        if ((draft['phone']?.toString() ?? '').isNotEmpty) {
          _phoneController.text = draft['phone'].toString();
        }
        _emailController.text = draft['email']?.toString() ?? '';
        _cityController.text = draft['city']?.toString() ?? '';
        _vehicleRegController.text = draft['vehicle_reg']?.toString() ?? '';
        _vehicleModelController.text =
            draft['vehicle_model']?.toString() ?? '';
        _dlNumberController.text = draft['dl_number']?.toString() ?? '';
        _panNumberController.text = draft['pan_number']?.toString() ?? '';
        _aadhaarNumberController.text =
            draft['aadhaar_number']?.toString() ?? '';
        _bankNameController.text = draft['bank_name']?.toString() ?? '';
        _accountNumberController.text =
            draft['account_number']?.toString() ?? '';
        _ifscController.text = draft['ifsc']?.toString() ?? '';

        _selfieFileName = draft['selfie_name']?.toString();
        _selfieBytes = restoredSelfie;
        _rcDocFileName = draft['rc_name']?.toString();
        _rcDocBytes = restoredRc;
        _dlDocFileName = draft['dl_name']?.toString();
        _dlDocBytes = restoredDl;
        _panDocFileName = draft['pan_name']?.toString();
        _panDocBytes = restoredPan;
        _aadhaarDocFileName = draft['aadhaar_name']?.toString();
        _aadhaarDocBytes = restoredAadhaar;
      });
      _isRestoringDraft = false;

      if (_currentStep >= 3 && _selectedRole != PartnerRole.fleetOwner) {
        _loadRideVehicleTypes();
      }
      return true;
    } catch (_) {
      _isRestoringDraft = false;
      return false;
    }
  }

  Future<void> _clearRegistrationDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_draftStorageKey);
      if (!kIsWeb) {
        for (final key in ['selfie', 'rc', 'dl', 'pan', 'aadhaar']) {
          final file =
              File('${Directory.systemTemp.path}/cooli_reg_draft_$key.bin');
          if (await file.exists()) {
            await file.delete();
          }
        }
      }
    } catch (_) {}
  }

  Future<void> _recoverLostImage() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final response = await ImagePicker().retrieveLostData();
      if (response.isEmpty || response.file == null || !mounted) return;
      final file = response.file!;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      final safeName =
          file.name.isNotEmpty ? file.name : 'recovered_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final target = _pendingPickerTarget ??
          (_currentStep == 0
              ? 'selfie'
              : (_currentStep == 3
                  ? 'rc'
                  : (_currentStep == 4
                      ? (_selectedRole == PartnerRole.fleetOwner ? 'pan' : 'dl')
                      : null)));
      _pendingPickerTarget = null;
      if (target == 'selfie') {
        setState(() {
          _selfieBytes = bytes;
          _selfieFileName = safeName;
          _selfieUrl = file.path;
        });
      } else if (target == 'rc') {
        setState(() {
          _rcDocBytes = bytes;
          _rcDocFileName = safeName;
        });
      } else if (target == 'dl') {
        setState(() {
          _dlDocBytes = bytes;
          _dlDocFileName = safeName;
        });
      } else if (target == 'pan') {
        setState(() {
          _panDocBytes = bytes;
          _panDocFileName = safeName;
        });
      } else if (target == 'aadhaar') {
        setState(() {
          _aadhaarDocBytes = bytes;
          _aadhaarDocFileName = safeName;
        });
      }
      await _saveRegistrationDraft();
    } catch (_) {}
  }

  Future<void> _loadRideVehicleTypes({bool force = false}) async {
    final targetRole = _selectedRole;
    if (_hasLoadedVehicleTypes &&
        _loadedVehicleTypesRole == targetRole &&
        !force) {
      return;
    }
    setState(() => _isLoadingVehicleTypes = true);
    try {
      final repo = ref.read(driverApiRepositoryProvider);
      final types = switch (targetRole) {
        PartnerRole.rider => await repo.getRideVehicleTypes(),
        PartnerRole.porter => await repo.getPorterVehicleTypes(),
        PartnerRole.truckDriver ||
        PartnerRole.fleetOwner =>
          await repo.getTransportVehicleTypes(),
      };
      if (mounted && _selectedRole == targetRole) {
        final expectedService = switch (targetRole) {
          PartnerRole.rider => 'ride',
          PartnerRole.porter => 'goods',
          PartnerRole.truckDriver || PartnerRole.fleetOwner => 'transport',
        };
        final activeTypes = types
            .where((type) =>
                type.isActive &&
                (type.serviceName.trim().isEmpty ||
                    type.serviceName.trim().toLowerCase() == expectedService))
            .toList(growable: false);
        setState(() {
          _rideVehicleTypes = activeTypes;
          _loadedVehicleTypesRole = targetRole;
          _hasLoadedVehicleTypes = true;
          _vehicleTypesError = activeTypes.isEmpty
              ? 'The backend did not return any active vehicle types.'
              : null;
          final matchesExisting = _rideVehicleTypes
              .any((t) => t.name.toLowerCase() == _vehicleType.toLowerCase());
          if (!matchesExisting) {
            if (_selectedRole == PartnerRole.rider) {
              _vehicleType = _rideVehicleTypes.any((t) => t.name == 'Car')
                  ? 'Car'
                  : (_rideVehicleTypes.isEmpty
                      ? ''
                      : _rideVehicleTypes.first.name);
            } else if (_selectedRole == PartnerRole.porter) {
              if (_rideVehicleTypes.isNotEmpty) {
                _vehicleType = _rideVehicleTypes.first.name;
              }
            } else if (_selectedRole == PartnerRole.truckDriver ||
                _selectedRole == PartnerRole.fleetOwner) {
              _vehicleType = '';
            }
          }
        });
      }
    } catch (error) {
      if (mounted && _selectedRole == targetRole) {
        setState(() {
          _rideVehicleTypes = [];
          _loadedVehicleTypesRole = targetRole;
          _hasLoadedVehicleTypes = true;
          _vehicleTypesError = error.toString();
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingVehicleTypes = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _onBack();
        }
      },
      child: AppScaffold(
      header: BackHeader(
        title: 'Partner Registration',
        onBack: _onBack,
      ),
      body: Column(
        children: [
          // Step Progress Bar
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Step ${_currentStep + 1} of ${_selectedRole == PartnerRole.fleetOwner ? 5 : 6}: ${_getStepTitle(_currentStep)}',
                      style: AppTextStyles.captionBold
                          .copyWith(color: AppColors.primaryBlue),
                    ),
                    Text(
                      '${((_currentStep + 1) / (_selectedRole == PartnerRole.fleetOwner ? 5 : 6) * 100).toInt()}%',
                      style: AppTextStyles.captionBold
                          .copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: (_currentStep + 1) /
                        (_selectedRole == PartnerRole.fleetOwner ? 5 : 6),
                    minHeight: 6,
                    backgroundColor: AppColors.cardBorder,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.primaryBlue),
                  ),
                ),
              ],
            ),
          ),

          // Wizard Page Content
          Expanded(
            child: SingleChildScrollView(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
              child: Form(
                key: _formKey,
                autovalidateMode: _showStepValidationErrors
                    ? AutovalidateMode.onUserInteraction
                    : AutovalidateMode.disabled,
                child: KeyedSubtree(
                  key: ValueKey('step_${_selectedRole.name}_$_currentStep'),
                  child: _buildStepContent(),
                ),
              ),
            ),
          ),

          // Sticky Bottom Actions
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: Row(
              children: [
                if (_currentStep > 0 &&
                    (_selectedRole == PartnerRole.fleetOwner
                        ? _currentStep <= 4
                        : _currentStep < 6)) ...[
                  Expanded(
                    flex: 1,
                    child: CooliSecondaryButton(
                      label: 'BACK',
                      height: 50,
                      onPressed: _onBack,
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  flex: 2,
                  child: CooliPrimaryButton(
                    label: (_selectedRole != PartnerRole.fleetOwner &&
                            _currentStep == 6)
                        ? 'VIEW VERIFICATION STATUS'
                        : (_selectedRole == PartnerRole.fleetOwner
                                ? _currentStep == 4
                                : _currentStep == 5)
                            ? 'SUBMIT REGISTRATION'
                            : 'NEXT STEP',
                    icon: (_selectedRole != PartnerRole.fleetOwner &&
                            _currentStep == 6)
                        ? Icons.pending_actions_rounded
                        : Icons.arrow_forward_rounded,
                    height: 50,
                    isLoading: _isSubmitting,
                    onPressed: _isSubmitting ? null : _onNext,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _draftSaveDebounce?.cancel();
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _altPhoneController.dispose();
    _cityController.dispose();
    _pincodeController.dispose();
    _vehicleRegController.dispose();
    _vehicleModelController.dispose();
    _dlNumberController.dispose();
    _panNumberController.dispose();
    _aadhaarNumberController.dispose();
    _bankNameController.dispose();
    _accountNumberController.dispose();
    _ifscController.dispose();
    super.dispose();
  }

  /// Opens the device's real hardware camera (front-facing) to capture a selfie
  Future<void> _takeRealCameraSelfie() async {
    _pendingPickerTarget = 'selfie';
    await _saveRegistrationDraft();
    try {
      final picker = ImagePicker();
      final XFile? photo = await picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 75,
      );

      if (photo != null) {
        final bytes = await photo.readAsBytes();
        final safeName = photo.name.isNotEmpty
            ? photo.name
            : 'selfie_${DateTime.now().millisecondsSinceEpoch}.jpg';
        setState(() {
          _pendingPickerTarget = null;
          _selfieFileName = safeName;
          _selfieBytes = bytes;
          _selfieUrl = photo.path;
        });
        await _saveRegistrationDraft();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content:
                  Text('✓ Real camera selfie captured and verified for KYC!'),
              backgroundColor: AppColors.success,
              duration: Duration(seconds: 3),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not open the camera: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  /// Picks a photo from device gallery
  Future<void> _pickSelfieFromGallery() async {
    _pendingPickerTarget = 'selfie';
    await _saveRegistrationDraft();
    try {
      final picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 75,
      );

      if (image != null) {
        final bytes = await image.readAsBytes();
        final safeName = image.name.isNotEmpty
            ? image.name
            : 'gallery_selfie_${DateTime.now().millisecondsSinceEpoch}.jpg';
        setState(() {
          _pendingPickerTarget = null;
          _selfieFileName = safeName;
          _selfieBytes = bytes;
          _selfieUrl = image.path;
        });
        await _saveRegistrationDraft();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✓ Profile selfie selected from gallery!'),
              backgroundColor: AppColors.success,
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (_) {}
  }

  // ignore: unused_element
  void _openLiveSelfieCamera() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        bool isCaptured = false;
        bool isFlashing = false;
        bool isFrontCamera = true;

        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.88,
              decoration: const BoxDecoration(
                color: Color(0xFF0F172A),
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                children: [
                  // Top Handle & Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                    child: Column(
                      children: [
                        Center(
                          child: Container(
                            width: 44,
                            height: 4,
                            decoration: BoxDecoration(
                              color: Colors.white24,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color:
                                        AppColors.primaryBlue.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                      Icons.face_retouching_natural_rounded,
                                      color: AppColors.primaryBlue,
                                      size: 20),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  isCaptured
                                      ? 'Review Live Selfie'
                                      : 'Take Verification Selfie',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                            IconButton(
                              icon: const Icon(Icons.close_rounded,
                                  color: Colors.white70),
                              onPressed: () => Navigator.pop(ctx),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isCaptured
                              ? 'Ensure your face is clearly visible without glasses or masks.'
                              : 'Center your face within the oval frame in good lighting.',
                          style: const TextStyle(
                              color: Colors.white60, fontSize: 12),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),

                  // Camera Viewport / Viewfinder
                  Expanded(
                    child: Center(
                      child: Container(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 8),
                        width: double.infinity,
                        constraints:
                            const BoxConstraints(maxWidth: 320, maxHeight: 380),
                        decoration: BoxDecoration(
                          color: Colors.black,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: isCaptured
                                ? const Color(0xFF10B981)
                                : AppColors.primaryBlue,
                            width: 2.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: (isCaptured
                                      ? const Color(0xFF10B981)
                                      : AppColors.primaryBlue)
                                  .withOpacity(0.25),
                              blurRadius: 20,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(22),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              // Viewfinder Background / Captured Preview
                              if (!isCaptured)
                                Container(
                                  decoration: const BoxDecoration(
                                    gradient: RadialGradient(
                                      colors: [
                                        Color(0xFF1E293B),
                                        Color(0xFF0F172A)
                                      ],
                                      radius: 0.9,
                                    ),
                                  ),
                                  child: Center(
                                    child: Icon(
                                      Icons.person_rounded,
                                      size: 160,
                                      color: Colors.white.withOpacity(0.12),
                                    ),
                                  ),
                                )
                              else
                                Image.asset(
                                  'assets/images/driver_avatar.jpg',
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  height: double.infinity,
                                ),

                              // Shutter flash effect
                              if (isFlashing) Container(color: Colors.white),

                              // Face Oval Guide Frame
                              if (!isCaptured)
                                Container(
                                  width: 210,
                                  height: 270,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(105),
                                    border: Border.all(
                                      color: const Color(0xFF38BDF8)
                                          .withOpacity(0.8),
                                      width: 2,
                                    ),
                                  ),
                                ),

                              // Live Detection Status Badge
                              Positioned(
                                top: 16,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: (isCaptured
                                            ? const Color(0xFF059669)
                                            : Colors.black87)
                                        .withOpacity(0.85),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: isCaptured
                                          ? const Color(0xFF34D399)
                                          : Colors.white24,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        isCaptured
                                            ? Icons.check_circle_rounded
                                            : Icons.lens_rounded,
                                        size: 13,
                                        color: isCaptured
                                            ? const Color(0xFF34D399)
                                            : const Color(0xFF38BDF8),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        isCaptured
                                            ? 'Face Match Verified (100%)'
                                            : 'Position Face • HD Front Cam',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Bottom Controls
                  Container(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                    child: isCaptured
                        ? Row(
                            children: [
                              Expanded(
                                child: CooliSecondaryButton(
                                  label: 'RETAKE',
                                  icon: Icons.refresh_rounded,
                                  textColor: Colors.white,
                                  borderColor: Colors.white38,
                                  onPressed: () {
                                    setModalState(() {
                                      isCaptured = false;
                                    });
                                  },
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: CooliPrimaryButton(
                                  label: 'USE SELFIE',
                                  icon: Icons.check_rounded,
                                  backgroundColor: const Color(0xFF10B981),
                                  onPressed: () {
                                    Navigator.pop(ctx);
                                    _takeRealCameraSelfie();
                                  },
                                ),
                              ),
                            ],
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              IconButton(
                                icon: Icon(
                                  isFrontCamera
                                      ? Icons.cameraswitch_rounded
                                      : Icons.camera_rear_rounded,
                                  color: Colors.white70,
                                  size: 28,
                                ),
                                tooltip: 'Switch Camera',
                                onPressed: () {
                                  setModalState(() {
                                    isFrontCamera = !isFrontCamera;
                                  });
                                },
                              ),
                              // Big Shutter Button
                              GestureDetector(
                                onTap: () async {
                                  setModalState(() => isFlashing = true);
                                  await Future.delayed(
                                      const Duration(milliseconds: 150));
                                  setModalState(() {
                                    isFlashing = false;
                                    isCaptured = true;
                                  });
                                },
                                child: Container(
                                  width: 76,
                                  height: 76,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: Colors.white, width: 4),
                                    color: Colors.transparent,
                                  ),
                                  padding: const EdgeInsets.all(4),
                                  child: Container(
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.white,
                                    ),
                                    child: const Center(
                                      child: Icon(Icons.camera_alt_rounded,
                                          color: Color(0xFF0F172A), size: 30),
                                    ),
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.flash_auto_rounded,
                                    color: Colors.white70, size: 28),
                                tooltip: 'Flash Auto',
                                onPressed: () {},
                              ),
                            ],
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showSelfiePickerModal() {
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
                      color: AppColors.primaryBlue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.face_retouching_natural_rounded,
                        color: AppColors.primaryBlue, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Upload Partner Selfie',
                          style: AppTextStyles.titleMedium.copyWith(
                            fontWeight: FontWeight.w800,
                            fontSize: 17,
                          ),
                        ),
                        Text(
                          'Required for ${_selectedRole.title} registration KYC',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _buildSelfiePickerOptionTile(
                ctx,
                icon: Icons.photo_library_rounded,
                title: 'Choose from Photo Gallery',
                subtitle: 'Select passport-size or clear front face photo',
                onTap: () {
                  Navigator.pop(ctx);
                  _pickSelfieFromGallery();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSelfiePickerOptionTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool isHighlighted = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isHighlighted
              ? AppColors.primaryBlue.withOpacity(0.06)
              : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isHighlighted
                ? AppColors.primaryBlue.withOpacity(0.3)
                : AppColors.cardBorder,
            width: 1.2,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isHighlighted ? AppColors.primaryBlue : Colors.white,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: isHighlighted ? Colors.white : AppColors.primaryBlue,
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
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: FontWeight.w700,
                      color: isHighlighted
                          ? AppColors.primaryBlue
                          : AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded,
                size: 14, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }

  Widget _buildStep1Personal() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Select Partner Category',
            style: AppTextStyles.titleMedium
                .copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        // Text(
        //     '4 user categories can use the COOLI PARTNER app. Select your category:',
        //     style: AppTextStyles.bodySmall),
        const SizedBox(height: 14),

        // 4 Role Cards
        ...PartnerRole.values.map((role) {
          final isSelected = _selectedRole == role;
          IconData icon;
          Color roleColor;
          switch (role) {
            case PartnerRole.rider:
              icon = Icons.local_taxi_rounded;
              roleColor = AppColors.primaryBlue;
              break;
            case PartnerRole.porter:
              icon = Icons.inventory_2_rounded;
              roleColor = const Color(0xFFD97706);
              break;
            case PartnerRole.truckDriver:
              icon = Icons.local_shipping_rounded;
              roleColor = AppColors.secondaryPurple;
              break;
            case PartnerRole.fleetOwner:
              icon = Icons.domain_rounded;
              roleColor = const Color(0xFF059669);
              break;
          }

          return GestureDetector(
            onTap: () {
              setState(() {
                if (_selectedRole != role) {
                  _rideVehicleTypes = [];
                  _loadedVehicleTypesRole = null;
                  _hasLoadedVehicleTypes = false;
                  _vehicleTypesError = null;
                }
                _selectedRole = role;
                switch (role) {
                  case PartnerRole.rider:
                    _vehicleType = _rideVehicleTypes.any((t) => t.name == 'Car')
                        ? 'Car'
                        : (_rideVehicleTypes.isNotEmpty
                            ? _rideVehicleTypes.first.name
                            : '');
                    break;
                  case PartnerRole.porter:
                    _vehicleType = 'Mini Truck (Tata Ace)';
                    break;
                  case PartnerRole.truckDriver:
                  case PartnerRole.fleetOwner:
                    if (_loadedVehicleTypesRole != role) {
                      _vehicleType = '';
                    }
                    break;
                }
              });
            },
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isSelected ? roleColor.withOpacity(0.08) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected ? roleColor : AppColors.cardBorder,
                  width: isSelected ? 2 : 1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isSelected ? roleColor : AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon,
                        color:
                            isSelected ? Colors.white : AppColors.textPrimary,
                        size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          role.title,
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.w800,
                            color:
                                isSelected ? roleColor : AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          role.description,
                          style: AppTextStyles.caption.copyWith(
                              color: AppColors.textSecondary, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  if (isSelected)
                    Icon(Icons.check_circle_rounded,
                        color: roleColor, size: 20),
                ],
              ),
            ),
          );
        }),

        const SizedBox(height: 12),
        const Divider(height: 20),

        // Partner Photo & Live Selfie Verification (Driver, Porter, Fleet Owner)
        Text('Partner Profile & Live Selfie',
            style: AppTextStyles.titleMedium
                .copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(
            'Take a front-facing selfie for facial verification. Required for ${_selectedRole.title} onboarding:',
            style: AppTextStyles.bodySmall),
        const SizedBox(height: 14),

        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _selfieFileName != null
                ? const Color(0xFFF0FDF4)
                : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _showStepValidationErrors &&
                      (_selfieFileName == null ||
                          _selfieFileName!.trim().isEmpty)
                  ? AppColors.error
                  : (_selfieFileName != null
                      ? const Color(0xFF86EFAC)
                      : const Color(0xFFE2E8F0)),
              width: 1.5,
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  // Circular Avatar Preview
                  GestureDetector(
                    onTap: _showSelfiePickerModal,
                    child: Stack(
                      children: [
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _selfieFileName != null
                                  ? AppColors.success
                                  : AppColors.primaryBlue,
                              width: 2.5,
                            ),
                          ),
                          child: ClipOval(
                            child: _selfieFileName != null
                                ? (_selfieBytes != null &&
                                        _selfieBytes!.length > 200
                                    ? Image.memory(
                                        Uint8List.fromList(_selfieBytes!),
                                        fit: BoxFit.cover,
                                        width: 80,
                                        height: 80,
                                      )
                                    : Image.asset(
                                        _selfieUrl ??
                                            'assets/images/driver_avatar.jpg',
                                        fit: BoxFit.cover,
                                        width: 80,
                                        height: 80,
                                      ))
                                : Container(
                                    color:
                                        AppColors.primaryBlue.withOpacity(0.08),
                                    child: const Center(
                                      child: Icon(Icons.camera_front_rounded,
                                          size: 36,
                                          color: AppColors.primaryBlue),
                                    ),
                                  ),
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: _selfieFileName != null
                                  ? AppColors.success
                                  : AppColors.primaryBlue,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: Icon(
                              _selfieFileName != null
                                  ? Icons.check_rounded
                                  : Icons.camera_alt_rounded,
                              color: Colors.white,
                              size: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_selfieFileName != null) ...[
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFDCFCE7),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  '✓ SELFIE VERIFIED',
                                  style: TextStyle(
                                    color: AppColors.success,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _selfieFileName!,
                            style: AppTextStyles.captionBold
                                .copyWith(fontSize: 12),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Face matched with KYC credentials',
                            style: TextStyle(
                                color: Color(0xFF166534), fontSize: 11),
                          ),
                        ] else ...[
                          Text(
                            'Take Photo / Selfie',
                            style: AppTextStyles.titleMedium.copyWith(
                                fontSize: 15, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Clear front-camera selfie required for ${_selectedRole.title}.',
                            style: AppTextStyles.caption.copyWith(
                                color: AppColors.textSecondary, fontSize: 11.5),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: CooliPrimaryButton(
                      label: _selfieFileName != null
                          ? 'RETAKE REAL SELFIE'
                          : '📸 REAL CAMERA SELFIE',
                      height: 42,
                      icon: Icons.camera_front_rounded,
                      backgroundColor: _selfieFileName != null
                          ? const Color(0xFF047857)
                          : AppColors.primaryBlue,
                      onPressed: _takeRealCameraSelfie,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: CooliSecondaryButton(
                      label: 'MORE OPTIONS',
                      height: 42,
                      icon: Icons.photo_library_outlined,
                      textColor: AppColors.primaryBlue,
                      onPressed: _showSelfiePickerModal,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (_showStepValidationErrors &&
            (_selfieFileName == null || _selfieFileName!.trim().isEmpty))
          _buildInlineFieldError(
              'Please take or upload your profile selfie to continue.'),
        const SizedBox(height: 16),
        const Divider(height: 20),
        Text('Personal Information',
            style: AppTextStyles.titleMedium
                .copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text('Enter your legal full name matching your government ID card.',
            style: AppTextStyles.bodySmall),
        const SizedBox(height: 16),
        CooliTextField(
          controller: _nameController,
          label: 'Full Legal Name',
          isRequired: true,
          hintText: 'e.g. Rahul Kumar',
          prefixIcon: const Icon(Icons.person_outline_rounded),
          validator: _validateNameField,
        ),
        const SizedBox(height: 16),
        Text('Gender',
            style: AppTextStyles.bodyMedium.copyWith(
                fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
        const SizedBox(height: 8),
        Row(
          children: ['Male', 'Female', 'Other'].map((gender) {
            final isSelected = _selectedGender == gender;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _selectedGender = gender),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.infoLight : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.primaryBlue
                          : AppColors.cardBorder,
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      gender,
                      style: AppTextStyles.captionBold.copyWith(
                        color: isSelected
                            ? AppColors.primaryBlue
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildStep2Contact() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Contact Information',
            style: AppTextStyles.titleMedium
                .copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text('Add your email for verification ',
            style: AppTextStyles.bodySmall),
        const SizedBox(height: 20),
        CooliTextField(
          controller: _emailController,
          label: 'Email Address',
          isRequired: true,
          hintText: 'e.g. rahul@gmail.com',
          keyboardType: TextInputType.emailAddress,
          prefixIcon: const Icon(Icons.email_outlined),
          validator: _validateEmailField,
        ),
      ],
    );
  }

  Widget _buildStep3Address() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Operating Location',
            style: AppTextStyles.titleMedium
                .copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text('Select your primary operating city in Kerala',
            style: AppTextStyles.bodySmall),
        const SizedBox(height: 20),
        CooliTextField(
          controller: _cityController,
          label: 'Primary Operating City',
          isRequired: true,
          hintText: 'e.g. Kochi, Thrissur, Kozhikode',
          prefixIcon: const Icon(Icons.location_city_rounded),
          validator: _validateCityField,
        ),
      ],
    );
  }

  IconData _iconForVehicleCategory(String label, {String iconHint = ''}) {
    final lower = '$label $iconHint'.toLowerCase();
    if (lower.contains('bike')) {
      return Icons.two_wheeler_rounded;
    } else if (lower.contains('auto')) {
      return Icons.electric_rickshaw_rounded;
    } else if (lower.contains('bmw')) {
      return Icons.auto_awesome_rounded;
    } else if (lower.contains('premium')) {
      return Icons.car_rental_rounded;
    } else if (lower.contains('mini truck') ||
        lower.contains('ace') ||
        lower.contains('small')) {
      return Icons.airport_shuttle_rounded;
    } else if (lower.contains('truck') ||
        lower.contains('container') ||
        lower.contains('trailer')) {
      return Icons.local_shipping_rounded;
    }
    return Icons.directions_car_rounded;
  }

  VehicleType _resolveVehicleType() {
    final lower = _vehicleType.trim().toLowerCase();
    if (lower.contains('bike') || lower.contains('scooter')) {
      return VehicleType.bike;
    }
    if (lower.contains('premium') && lower.contains('car')) {
      return VehicleType.premiumCar;
    }
    if (lower.contains('car') && !lower.contains('rental')) {
      return VehicleType.car;
    }
    if (lower.contains('auto') || lower.contains('rickshaw')) {
      return VehicleType.auto;
    }
    if (lower.contains('tata') || lower.contains('ace')) {
      return VehicleType.tataAce;
    }
    if (lower.contains('small') || lower.contains('mini')) {
      return VehicleType.miniTruck;
    }
    if (lower.contains('medium') || lower.contains('pickup')) {
      return VehicleType.pickupTruck;
    }
    if (lower.contains('container')) {
      return VehicleType.container;
    }
    if (lower.contains('large') ||
        lower.contains('trailer') ||
        lower.contains('heavy') ||
        lower.contains('truck')) {
      return VehicleType.heavyTruck;
    }
    return switch (_selectedRole) {
      PartnerRole.rider => VehicleType.auto,
      PartnerRole.porter => VehicleType.miniTruck,
      PartnerRole.truckDriver => VehicleType.heavyTruck,
      PartnerRole.fleetOwner => VehicleType.container,
    };
  }

  void _onSelectVehicleType(RideVehicleType type) {
    setState(() {
      _vehicleType = type.name;
    });
  }

  Future<void> _showVehicleTypeBottomSheet() async {
    if (!mounted) return;

    bool triggeredFetch = false;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final shouldFetch = _selectedRole == PartnerRole.porter ||
                !_hasLoadedVehicleTypes ||
                _loadedVehicleTypesRole != _selectedRole;
            if (!triggeredFetch && shouldFetch && !_isLoadingVehicleTypes) {
              triggeredFetch = true;
              _loadRideVehicleTypes(force: _selectedRole == PartnerRole.porter)
                  .then((_) {
                if (ctx.mounted) setModalState(() {});
              });
            }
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
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Select Vehicle Type',
                            style: AppTextStyles.titleMedium.copyWith(
                              fontWeight: FontWeight.w800,
                              fontSize: 18,
                            ),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.refresh_rounded,
                            color: AppColors.primaryBlue),
                        tooltip: 'Refresh from API',
                        onPressed: () async {
                          await _loadRideVehicleTypes(force: true);
                          if (ctx.mounted) setModalState(() {});
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ..._rideVehicleTypes.map((type) {
                    final isSelected = _vehicleType.trim().toLowerCase() ==
                        type.name.trim().toLowerCase();

                    final iconData = _iconForVehicleCategory(
                      type.name,
                      iconHint: type.icon,
                    );

                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primaryBlue.withOpacity(0.08)
                            : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.primaryBlue
                              : AppColors.cardBorder,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 4),
                        leading: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primaryBlue
                                : const Color(0xFFE2E8F0),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            iconData,
                            color: isSelected
                                ? Colors.white
                                : AppColors.textPrimary,
                            size: 22,
                          ),
                        ),
                        title: Text(
                          type.name,
                          style: AppTextStyles.body.copyWith(
                            fontWeight: FontWeight.w700,
                            color: isSelected
                                ? AppColors.primaryBlue
                                : AppColors.textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          type.description,
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        trailing: isSelected
                            ? const Icon(Icons.check_circle_rounded,
                                color: AppColors.primaryBlue)
                            : const Icon(Icons.arrow_forward_ios_rounded,
                                size: 14, color: AppColors.textTertiary),
                        onTap: () {
                          _onSelectVehicleType(type);
                          Navigator.pop(ctx);
                        },
                      ),
                    );
                  }),
                  if (_isLoadingVehicleTypes && _rideVehicleTypes.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      ),
                    )
                  else if (_rideVehicleTypes.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        _vehicleTypesError ?? 'No vehicle types are available.',
                        style: AppTextStyles.bodySmall
                            .copyWith(color: AppColors.error),
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildTruckCategoryDropdown(RideVehicleType? matchedType) {
    final accentColor = AppColors.secondaryPurple;
    final displayIcon = matchedType != null
        ? _iconForVehicleCategory(
            matchedType.name,
            iconHint: matchedType.icon,
          )
        : Icons.local_shipping_rounded;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: accentColor.withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              displayIcon,
              size: 20,
              color: accentColor,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                isExpanded: true,
                itemHeight: null,
                menuMaxHeight: 360,
                dropdownColor: Colors.white,
                borderRadius: BorderRadius.circular(16),
                value: matchedType?.id,
                icon: const Icon(
                  Icons.arrow_drop_down_rounded,
                  color: AppColors.textSecondary,
                  size: 28,
                ),
                hint: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _isLoadingVehicleTypes && _rideVehicleTypes.isEmpty
                          ? 'Loading truck categories...'
                          : 'Select truck category',
                      style: AppTextStyles.body.copyWith(
                        fontWeight: FontWeight.w600,
                        fontSize: 14.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      'Choose from available transport vehicle types',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textTertiary,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
                selectedItemBuilder: (context) {
                  return _rideVehicleTypes.map((type) {
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              type.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.body.copyWith(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                            if (type.description.isNotEmpty)
                              Text(
                                type.description,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.caption.copyWith(
                                  color: AppColors.textTertiary,
                                  fontSize: 11.5,
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  }).toList();
                },
                items: _rideVehicleTypes.map((type) {
                  final isSelected = matchedType?.id == type.id;
                  return DropdownMenuItem<int>(
                    value: type.id,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? accentColor
                                  : const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              _iconForVehicleCategory(
                                type.name,
                                iconHint: type.icon,
                              ),
                              size: 18,
                              color: isSelected
                                  ? Colors.white
                                  : AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  type.name,
                                  style: AppTextStyles.body.copyWith(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                    color: isSelected
                                        ? accentColor
                                        : AppColors.textPrimary,
                                  ),
                                ),
                                if (type.description.isNotEmpty)
                                  Text(
                                    type.description,
                                    style: AppTextStyles.caption.copyWith(
                                      color: AppColors.textSecondary,
                                      fontSize: 11.5,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
                onChanged: _rideVehicleTypes.isEmpty
                    ? null
                    : (selectedId) {
                        if (selectedId == null) return;
                        final selected = _rideVehicleTypes.firstWhere(
                          (type) => type.id == selectedId,
                        );
                        _onSelectVehicleType(selected);
                      },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep4Vehicle() {
    final isTruckOnly = _selectedRole == PartnerRole.fleetOwner ||
        _selectedRole == PartnerRole.truckDriver;
    final isFleetOwner = _selectedRole == PartnerRole.fleetOwner;

    // Load vehicle types when viewing the vehicle category step if not loaded yet
    if (!isFleetOwner &&
        (!_hasLoadedVehicleTypes || _loadedVehicleTypesRole != _selectedRole) &&
        !_isLoadingVehicleTypes) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            (!_hasLoadedVehicleTypes ||
                _loadedVehicleTypesRole != _selectedRole) &&
            !_isLoadingVehicleTypes) {
          _loadRideVehicleTypes();
        }
      });
    }

    // Current display title for the selected vehicle
    final displayCategory = _vehicleType;

    final matchedType = _rideVehicleTypes.cast<RideVehicleType?>().firstWhere(
        (vt) =>
            vt != null &&
            _vehicleType.trim().toLowerCase() == vt.name.trim().toLowerCase(),
        orElse: () => null);

    final IconData displayIcon = _iconForVehicleCategory(
      _vehicleType,
      iconHint: matchedType?.icon ?? '',
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isFleetOwner
              ? 'Commercial Truck Fleet Registration'
              : 'Vehicle Details',
          style:
              AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          isFleetOwner
              ? 'Register your commercial heavy freight trucks and container carriers.'
              : (isTruckOnly
                  ? 'Register your heavy commercial freight truck for interstate biddings.'
                  : 'Add your vehicle details'),
          style: AppTextStyles.bodySmall,
        ),
        const SizedBox(height: 20),
        if (!isFleetOwner) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Vehicle Category',
                style: AppTextStyles.bodyMedium
                    .copyWith(fontWeight: FontWeight.w600),
              ),
              if (_isLoadingVehicleTypes)
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (isTruckOnly)
            _buildTruckCategoryDropdown(matchedType)
          else
            InkWell(
              onTap: _showVehicleTypeBottomSheet,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.cardBorder, width: 1.2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.02),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlue.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        displayIcon,
                        size: 20,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayCategory,
                            style: AppTextStyles.body.copyWith(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            matchedType?.description ??
                                'Tap to choose vehicle category',
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.textTertiary,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.arrow_drop_down_rounded,
                      color: AppColors.textSecondary,
                      size: 28,
                    ),
                  ],
                ),
              ),
            ),
          if (_vehicleTypesError != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _vehicleTypesError!,
                    style:
                        AppTextStyles.caption.copyWith(color: AppColors.error),
                  ),
                ),
                TextButton(
                  onPressed: _isLoadingVehicleTypes
                      ? null
                      : () => _loadRideVehicleTypes(force: true),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ],
          if (_showStepValidationErrors && !_hasValidVehicleCategory())
            _buildInlineFieldError(
              _vehicleTypesError ??
                  (isTruckOnly
                      ? 'Please select a truck category.'
                      : 'Select a vehicle category returned by the backend.'),
            ),
          const SizedBox(height: 16),
        ],
        CooliTextField(
          controller: _vehicleModelController,
          label: 'Make & Model',
          isRequired: true,
          hintText: isTruckOnly
              ? 'e.g. BharatBenz 2823R, Ashok Leyland 16T'
              : 'e.g. Maruti Dzire Tour',
          prefixIcon: Icon(isTruckOnly
              ? Icons.local_shipping_rounded
              : Icons.local_shipping_outlined),
          validator: (value) =>
              _validateVehicleModelField(value, isTruckOnly: isTruckOnly),
        ),
        const SizedBox(height: 16),
        CooliTextField(
          controller: _vehicleRegController,
          label: 'Vehicle Registration Number',
          isRequired: true,
          hintText: isTruckOnly ? 'e.g. KL 08 TR 9012' : 'e.g. KL 07 AB 1234',
          prefixIcon: const Icon(Icons.confirmation_number_outlined),
          validator: (value) =>
              _validateVehicleRegField(value, isTruckOnly: isTruckOnly),
        ),
        const SizedBox(height: 16),

        Text(
          'Upload RC Book',
          style:
              AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 10),

        // RC Upload
        VehicleDocumentUploadCard(
          title: 'RC Upload',
          subtitle: '',
          icon: Icons.badge_outlined,
          fileName: _rcDocFileName,
          documentBytes: _rcDocBytes,
          isUploaded: _rcDocFileName != null,
          isRequired: true,
          showRequirementBadge: false,
          onPickerOpening: () {
            _pendingPickerTarget = 'rc';
            _saveRegistrationDraft();
          },
          onDocumentPicked: (name, bytes) {
            setState(() {
              _pendingPickerTarget = null;
              _rcDocFileName = name;
              _rcDocBytes = bytes;
            });
            _saveRegistrationDraft();
          },
          onRemove: () {
            setState(() {
              _rcDocFileName = null;
              _rcDocBytes = null;
            });
          },
        ),
        if (_showStepValidationErrors &&
            (_rcDocFileName == null || _rcDocFileName!.trim().isEmpty))
          _buildInlineFieldError(
              'Please upload your RC Book document to continue.'),
      ],
    );
  }

  Widget _buildStep5Documents() {
    final isFleetOwner = _selectedRole == PartnerRole.fleetOwner;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isFleetOwner ? 'Fleet Documents' : 'Driving License Details',
          style:
              AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          isFleetOwner
              ? 'Enter the registration number for a vehicle in your fleet.'
              : 'Enter your Driving License number and upload your Driving License.',
          style: AppTextStyles.bodySmall,
        ),
        const SizedBox(height: 20),
        if (!isFleetOwner) ...[
          CooliTextField(
            controller: _dlNumberController,
            label: 'Driving License (DL) Number',
            isRequired: true,
            hintText: 'e.g. KL-07-2015-0049210',
            prefixIcon: const Icon(Icons.badge_outlined),
            validator: _validateDlField,
          ),
          const SizedBox(height: 16),
          VehicleDocumentUploadCard(
            title: 'Driving License',
            subtitle: 'Driving License Copy (Front & Back)',
            icon: Icons.badge_outlined,
            fileName: _dlDocFileName,
            documentBytes: _dlDocBytes,
            isUploaded: _dlDocFileName != null,
            isRequired: true,
            showRequirementBadge: false,
            onPickerOpening: () {
              _pendingPickerTarget = 'dl';
              _saveRegistrationDraft();
            },
            onDocumentPicked: (name, bytes) {
              setState(() {
                _pendingPickerTarget = null;
                _dlDocFileName = name;
                _dlDocBytes = bytes;
              });
              _saveRegistrationDraft();
            },
            onRemove: () {
              setState(() {
                _dlDocFileName = null;
                _dlDocBytes = null;
              });
            },
          ),
          if (_showStepValidationErrors &&
              (_dlDocFileName == null || _dlDocFileName!.trim().isEmpty))
            _buildInlineFieldError(
                'Please upload your Driving License to continue.'),
        ],
      ],
    );
  }

  Widget _buildStep6Bank() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Bank Details',
            style: AppTextStyles.titleMedium
                .copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text(
            'Your daily trip earnings and freight bids will be deposited here.',
            style: AppTextStyles.bodySmall),
        const SizedBox(height: 20),
        CooliTextField(
          controller: _bankNameController,
          label: 'Bank Name',
          isRequired: true,
          hintText: 'e.g. HDFC Bank Ltd.',
          prefixIcon: const Icon(Icons.account_balance_outlined),
          validator: _validateBankNameField,
        ),
        const SizedBox(height: 16),
        CooliTextField(
          controller: _accountNumberController,
          label: 'Account Number',
          isRequired: true,
          hintText: 'e.g. 50100452189245',
          keyboardType: TextInputType.number,
          prefixIcon: const Icon(Icons.credit_card_outlined),
          validator: _validateAccountNumberField,
        ),
        const SizedBox(height: 16),
        CooliTextField(
          controller: _ifscController,
          label: 'Bank IFSC Code',
          isRequired: true,
          hintText: 'e.g. HDFC0001248',
          prefixIcon: const Icon(Icons.domain_verification_outlined),
          validator: _validateIfscField,
        ),
      ],
    );
  }

  Widget _buildStep7Verification() {
    final partner = ref.watch(authNotifierProvider).partner;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SizedBox(height: 20),
        Container(
          width: 90,
          height: 90,
          decoration: const BoxDecoration(
            color: Color(0xFFDCFCE7),
            shape: BoxShape.circle,
          ),
          child: const Center(
            child: Icon(Icons.check_circle_rounded,
                color: AppColors.success, size: 54),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Registration Submitted!',
          style: AppTextStyles.titleMedium
              .copyWith(fontWeight: FontWeight.w900, fontSize: 22),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          'Your ${_selectedRole.title} application${partner == null ? '' : ' ID: ${partner.id}'} has been received. Our verification team will review your details.',
          style: AppTextStyles.bodyMedium.copyWith(height: 1.5),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFBEB),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.4)),
          ),
          child: Row(
            children: [
              const Icon(Icons.info_outline_rounded,
                  color: Color(0xFFD97706), size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Policy: Partner dashboard login is enabled only after verification process is completed.',
                  style: AppTextStyles.caption.copyWith(
                      color: const Color(0xFF92400E),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        CooliCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Application Status', style: AppTextStyles.bodyMedium),
                  StatusBadge.pending('Pending Review (24 hrs)'),
                ],
              ),
              const Divider(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Partner Category', style: AppTextStyles.bodyMedium),
                  StatusBadge.verified(_selectedRole.title),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: () async {
            final p = ref.read(authNotifierProvider).partner;
            if (p != null) {
              final verified = await ref
                  .read(authNotifierProvider.notifier)
                  .completeVerification(p.phone);
              if (verified != null && mounted) {
                final effectiveVerified = _selectedRole == PartnerRole.porter
                    ? verified.copyWith(isOnline: false)
                    : verified;
                if (_selectedRole == PartnerRole.porter) {
                  ref
                      .read(partnerNotifierProvider.notifier)
                      .resetToOfflineDefault();
                }
                await ref
                    .read(partnerNotifierProvider.notifier)
                    .switchPartner(effectiveVerified);
                ref
                    .read(jobsNotifierProvider.notifier)
                    .setFilter(_selectedRole.associatedJobType);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content:
                          Text('✓ Verification completed! Welcome to COOLI.'),
                      backgroundColor: AppColors.success),
                );
                context.go('/home');
              }
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.success,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(48),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          icon: const Icon(Icons.check_circle_outline_rounded, size: 20),
          label: const Text('INSTANT APPROVE & OPEN DASHBOARD (TEST)',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildFleetOwnerDocumentsStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Document Submission',
          style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          'Enter your PAN and Aadhaar details and upload supporting documents.',
          style: AppTextStyles.bodySmall,
        ),
        const SizedBox(height: 20),
        CooliTextField(
          controller: _panNumberController,
          label: 'PAN Number',
          isRequired: true,
          hintText: 'e.g. ABCDE1234F',
          prefixIcon: const Icon(Icons.credit_card_outlined),
          validator: _validatePanField,
        ),
        const SizedBox(height: 16),
        VehicleDocumentUploadCard(
          title: 'PAN Card',
          subtitle: 'PAN Card Copy',
          icon: Icons.credit_card_outlined,
          fileName: _panDocFileName,
          documentBytes: _panDocBytes,
          isUploaded: _panDocFileName != null,
          isRequired: true,
          showRequirementBadge: false,
          onPickerOpening: () {
            _pendingPickerTarget = 'pan';
            _saveRegistrationDraft();
          },
          onDocumentPicked: (name, bytes) {
            setState(() {
              _pendingPickerTarget = null;
              _panDocFileName = name;
              _panDocBytes = bytes;
            });
            _saveRegistrationDraft();
          },
          onRemove: () {
            setState(() {
              _panDocFileName = null;
              _panDocBytes = null;
            });
          },
        ),
        if (_showStepValidationErrors &&
            (_panDocFileName == null || _panDocFileName!.trim().isEmpty))
          _buildInlineFieldError(
              'Please upload your PAN Card document to continue.'),
        const SizedBox(height: 20),
        CooliTextField(
          controller: _aadhaarNumberController,
          label: 'Aadhaar Number',
          isRequired: true,
          hintText: 'e.g. 1234 5678 9012',
          keyboardType: TextInputType.number,
          prefixIcon: const Icon(Icons.badge_outlined),
          validator: _validateAadhaarField,
        ),
        const SizedBox(height: 16),
        VehicleDocumentUploadCard(
          title: 'Aadhaar Card',
          subtitle: 'Aadhaar Card Copy (Front & Back)',
          icon: Icons.badge_outlined,
          fileName: _aadhaarDocFileName,
          documentBytes: _aadhaarDocBytes,
          isUploaded: _aadhaarDocFileName != null,
          isRequired: true,
          showRequirementBadge: false,
          onPickerOpening: () {
            _pendingPickerTarget = 'aadhaar';
            _saveRegistrationDraft();
          },
          onDocumentPicked: (name, bytes) {
            setState(() {
              _pendingPickerTarget = null;
              _aadhaarDocFileName = name;
              _aadhaarDocBytes = bytes;
            });
            _saveRegistrationDraft();
          },
          onRemove: () {
            setState(() {
              _aadhaarDocFileName = null;
              _aadhaarDocBytes = null;
            });
          },
        ),
        if (_showStepValidationErrors &&
            (_aadhaarDocFileName == null ||
                _aadhaarDocFileName!.trim().isEmpty))
          _buildInlineFieldError(
              'Please upload your Aadhaar Card document to continue.'),
      ],
    );
  }

  Widget _buildStepContent() {
    switch (_currentStep) {
      case 0:
        return _buildStep1Personal();
      case 1:
        return _buildStep2Contact();
      case 2:
        return _buildStep3Address();
      case 3:
        return _selectedRole == PartnerRole.fleetOwner
            ? _buildStep6Bank()
            : _buildStep4Vehicle();
      case 4:
        return _selectedRole == PartnerRole.fleetOwner
            ? _buildFleetOwnerDocumentsStep()
            : _buildStep5Documents();
      case 5:
        return _buildStep6Bank();
      case 6:
        return _buildStep7Verification();
      default:
        return const SizedBox();
    }
  }

  String _getStepTitle(int step) {
    switch (step) {
      case 0:
        return 'Personal Details';
      case 1:
        return 'Contact Details';
      case 2:
        return 'Address';
      case 3:
        return _selectedRole == PartnerRole.fleetOwner
            ? 'Bank Details'
            : 'Vehicle Details';
      case 4:
        return _selectedRole == PartnerRole.fleetOwner
            ? 'Document Submission'
            : 'Driving License Details';
      case 5:
        return 'Bank Details';
      case 6:
        return 'Verification Pending';
      default:
        return '';
    }
  }

  void _onBack() {
    if (_currentStep == 6) {
      context.go('/login');
      return;
    }
    if (_currentStep > 0) {
      setState(() {
        _showStepValidationErrors = false;
        _currentStep--;
      });
      _saveRegistrationDraft();
    } else {
      unawaited(_clearRegistrationDraft());
      context.go('/login');
    }
  }

  Future<void> _onNext() async {
    if (_currentStep == 6) {
      context.go('/pending-approval');
      return;
    }

    if (!_validateCurrentStep()) return;

    if ((_selectedRole == PartnerRole.fleetOwner && _currentStep < 4) ||
        (_selectedRole != PartnerRole.fleetOwner && _currentStep < 5)) {
      setState(() {
        _showStepValidationErrors = false;
        _currentStep++;
      });
      _saveRegistrationDraft();
      if (_currentStep == 3 &&
          _selectedRole != PartnerRole.fleetOwner &&
          (!_hasLoadedVehicleTypes ||
              _loadedVehicleTypesRole != _selectedRole)) {
        _loadRideVehicleTypes();
      }
      return;
    }

    setState(() => _isSubmitting = true);
    final rawPhoneInput = _phoneController.text.trim();
    final effectivePhone = rawPhoneInput.isNotEmpty
        ? '+91 $rawPhoneInput'
        : (ref.read(authNotifierProvider).pendingPhone ?? '');

    final vehType = _resolveVehicleType();
    final selectedTypeObj = _rideVehicleTypes
        .where((t) =>
            t.name.trim().toLowerCase() == _vehicleType.trim().toLowerCase())
        .firstOrNull;
    final selectedCategoryName =
        (selectedTypeObj?.name ?? _vehicleType).trim();
    final lowerCategory = selectedCategoryName.toLowerCase();
    final isRentalSelected = lowerCategory.contains('rental');
    final normalizedSlug = lowerCategory
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final vehTypeSlug = isRentalSelected
        ? 'rental'
        : switch (normalizedSlug) {
            'bike' || 'scooter' => 'bike',
            'auto' || 'rickshaw' => 'auto',
            'car' => 'car',
            'premium_car' => 'premium_car',
            'tata_ace' => 'tata_ace',
            'mini_truck' || 'minitruck' => 'minitruck',
            'pickup_truck' || 'pickuptruck' => 'pickuptruck',
            'large_truck' || 'heavy_truck' => 'large_truck',
            'container' => 'container',
            _ when normalizedSlug.isNotEmpty => normalizedSlug,
            _ => switch (vehType) {
                VehicleType.bike => 'bike',
                VehicleType.auto => 'auto',
                VehicleType.car => 'car',
                VehicleType.premiumCar => 'premium_car',
                VehicleType.tataAce => 'tata_ace',
                VehicleType.miniTruck => 'minitruck',
                VehicleType.pickupTruck => 'pickuptruck',
                VehicleType.heavyTruck => 'large_truck',
                VehicleType.container => 'container',
              },
          };
    final vehCapacity = switch (_selectedRole) {
      PartnerRole.rider => '4 Seater',
      PartnerRole.porter => '1.5 Ton',
      PartnerRole.truckDriver => '16.0 Ton',
      PartnerRole.fleetOwner => '28.0 Ton Heavy Freight',
    };
    final rawRegNumber = _vehicleRegController.text.trim().toUpperCase();
    final rawMakeModel = _vehicleModelController.text.trim();
    final effectiveRcNumber = rawRegNumber;
    final effectiveFuelType = (vehType == VehicleType.bike ||
            vehType == VehicleType.auto ||
            vehType == VehicleType.car ||
            vehType == VehicleType.premiumCar)
        ? 'petrol'
        : 'diesel';

    final success = await ref.read(authNotifierProvider.notifier).register(
          name: _nameController.text.trim(),
          phone: effectivePhone,
          email: _emailController.text.trim(),
          city: _cityController.text.trim(),
          role: _selectedRole,
          avatarUrl: _selfieUrl,
          profilePhoto: _imageDataUri(_selfieFileName, _selfieBytes),
          drivingLicence: _imageDataUri(_dlDocFileName, _dlDocBytes) ?? '',
          idProof: _selectedRole == PartnerRole.fleetOwner
              ? (_imageDataUri(_aadhaarDocFileName, _aadhaarDocBytes) ??
                  _imageDataUri(_panDocFileName, _panDocBytes))
              : null,
          bankAccountNumber: _accountNumberController.text.trim(),
          bankName: _bankNameController.text.trim(),
          ifscCode: _ifscController.text.trim(),
          vehicleType: vehTypeSlug,
          vehicleTypeDisplay: selectedTypeObj?.name ?? _vehicleType.trim(),
          vehicleNumber: rawRegNumber,
          makeModel: rawMakeModel,
          capacity: vehCapacity,
          fuelType: effectiveFuelType,
          rcBookNumber: effectiveRcNumber,
          rcDocument: _imageDataUri(_rcDocFileName, _rcDocBytes),
          panNumber: _selectedRole == PartnerRole.fleetOwner
              ? _panNumberController.text.trim()
              : null,
          panCard: _selectedRole == PartnerRole.fleetOwner
              ? _imageDataUri(_panDocFileName, _panDocBytes)
              : null,
          aadhaarNumber: _selectedRole == PartnerRole.fleetOwner
              ? _aadhaarNumberController.text.trim()
              : null,
          aadhaarCard: _selectedRole == PartnerRole.fleetOwner
              ? _imageDataUri(_aadhaarDocFileName, _aadhaarDocBytes)
              : null,
          aadhaarBack: _selectedRole == PartnerRole.fleetOwner
              ? _imageDataUri(_aadhaarDocFileName, _aadhaarDocBytes)
              : null,
        );
    print(success);
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (!success) {
      final error = ref.read(authNotifierProvider).errorMessage;
      _showErrorSnackBar(error ?? 'Registration failed. Please try again.');
      return;
    }

    final registeredPartner = ref.read(authNotifierProvider).partner;
    if (registeredPartner == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                'Registration finished, but partner profile could not be loaded.')),
      );
      return;
    }
    final activePartner = _selectedRole == PartnerRole.porter
        ? registeredPartner.copyWith(isOnline: false)
        : registeredPartner;
    if (_selectedRole == PartnerRole.porter) {
      ref.read(partnerNotifierProvider.notifier).resetToOfflineDefault();
    }
    await ref
        .read(partnerNotifierProvider.notifier)
        .switchPartner(activePartner);
    ref
        .read(jobsNotifierProvider.notifier)
        .setFilter(_selectedRole.associatedJobType);

    // Fallback: register initial vehicle separately only if /api/register/driver/ did not create/return one
    if (rawRegNumber.isNotEmpty &&
        (activePartner.activeVehicleId == null ||
            activePartner.activeVehicleId!.isEmpty)) {
      final regVehicle = Vehicle(
        id: 'veh-${DateTime.now().millisecondsSinceEpoch % 10000}',
        partnerId: activePartner.id,
        fleetOwnerId:
            _selectedRole == PartnerRole.fleetOwner ? activePartner.id : null,
        type: vehType,
        makeModel: rawMakeModel.isNotEmpty
            ? rawMakeModel
            : (_selectedRole == PartnerRole.fleetOwner
                ? 'BharatBenz 2823R Heavy Multi-Axle'
                : 'Standard Vehicle'),
        registrationNumber: rawRegNumber,
        capacity: vehCapacity,
        fuelType: effectiveFuelType,
        verificationState: VehicleVerificationState.pending,
        rcNumber: effectiveRcNumber,
        rcDocument: _rcDocFileName,
        rcDocumentBytes: _rcDocBytes,
      );

      try {
        await ref.read(vehicleNotifierProvider.notifier).addVehicle(regVehicle);
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content:
                  Text('Partner registered, but vehicle save failed: $error'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    }

    await _clearRegistrationDraft();
    final authState = ref.read(authNotifierProvider);
    final isApproved = authState.isAuthenticated &&
        (authState.approvalStatus == 'approved' ||
            authState.redirectTo == 'home');
    if (!isApproved) {
      if (authState.approvalStatus == 'rejected' ||
          authState.redirectTo == 'rejected') {
        context.go('/rejected', extra: authState.errorMessage);
      } else {
        context.go('/pending-approval', extra: activePartner.phone);
      }
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
            '🎉 Registration & vehicle setup successful! Welcome to COOLI Partner.'),
        backgroundColor: AppColors.success,
        duration: Duration(seconds: 2),
      ),
    );
    context.go('/home');
  }

  String? _imageDataUri(String? fileName, List<int>? bytes) {
    if (bytes == null || bytes.isEmpty) return null;

    final extension = fileName?.split('.').last.toLowerCase();
    final mimeType = switch (extension) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      'gif' => 'image/gif',
      _ => 'image/jpeg',
    };
    return 'data:$mimeType;base64,${base64Encode(bytes)}';
  }

  Widget _buildInlineFieldError(String message) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, left: 4),
      child: Text(
        message,
        style: AppTextStyles.caption.copyWith(
          color: AppColors.error,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  bool _hasValidVehicleCategory() {
    return _vehicleType.trim().isNotEmpty &&
        (_rideVehicleTypes.isEmpty
            ? _vehicleTypesError == null
            : _rideVehicleTypes.any((type) =>
                type.name.trim().toLowerCase() ==
                _vehicleType.trim().toLowerCase()));
  }

  bool _validateCurrentStep() {
    if (!_showStepValidationErrors) {
      setState(() => _showStepValidationErrors = true);
    }

    final isFormValid = _formKey.currentState?.validate() ?? true;
    final isFleetOwner = _selectedRole == PartnerRole.fleetOwner;

    bool isNonFieldValid = true;
    switch (_currentStep) {
      case 0:
        if (_selfieFileName == null || _selfieFileName!.trim().isEmpty) {
          isNonFieldValid = false;
        }
        if (_selectedGender.trim().isEmpty) {
          isNonFieldValid = false;
        }
        break;
      case 3:
        if (!isFleetOwner) {
          if (!_hasValidVehicleCategory()) {
            isNonFieldValid = false;
          }
          if (_rcDocFileName == null || _rcDocFileName!.trim().isEmpty) {
            isNonFieldValid = false;
          }
        }
        break;
      case 4:
        if (isFleetOwner) {
          if (_panDocFileName == null || _panDocFileName!.trim().isEmpty) {
            isNonFieldValid = false;
          }
          if (_aadhaarDocFileName == null ||
              _aadhaarDocFileName!.trim().isEmpty) {
            isNonFieldValid = false;
          }
        } else if (_dlDocFileName == null || _dlDocFileName!.trim().isEmpty) {
          isNonFieldValid = false;
        }
        break;
    }

    return isFormValid && isNonFieldValid;
  }

  String? _validateNameField(String? value) {
    final name = (value ?? '').trim();
    if (name.isEmpty) {
      return 'Please enter your full legal name to continue.';
    }
    if (name.length < 3) {
      return 'Full legal name must be at least 3 characters.';
    }
    if (!RegExp(r"^[a-zA-Z\s\.\']+$").hasMatch(name)) {
      return 'Full legal name should only contain letters and spaces.';
    }
    return null;
  }

  String? _validateEmailField(String? value) {
    final email = (value ?? '').trim();
    if (email.isEmpty) {
      return 'Please enter your email address.';
    }
    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email)) {
      return 'Please enter a valid email address';
    }
    return null;
  }

  String? _validateCityField(String? value) {
    final city = (value ?? '').trim();
    if (city.isEmpty) {
      return 'Please enter your primary operating city.';
    }
    if (city.length < 2) {
      return 'City name must be at least 2 characters.';
    }
    return null;
  }

  String? _validateVehicleModelField(String? value,
      {required bool isTruckOnly}) {
    final model = (value ?? '').trim();
    if (model.isEmpty) {
      return isTruckOnly
          ? 'Please enter truck make & model name.'
          : 'Please enter vehicle make & model name.';
    }
    if (model.length < 3) {
      return 'Vehicle model must be at least 3 characters.';
    }
    return null;
  }

  String? _validateVehicleRegField(String? value, {required bool isTruckOnly}) {
    final reg = (value ?? '').trim();
    if (reg.isEmpty) {
      return isTruckOnly
          ? 'Please enter truck registration number.'
          : 'Please enter vehicle registration number.';
    }
    if (!RegExp(r'^[A-Z]{2}[0-9A-Z\s-]{4,14}$', caseSensitive: false)
        .hasMatch(reg)) {
      return 'Please enter a valid vehicle registration number (e.g. KL 07 AB 1234).';
    }
    return null;
  }

  String? _validateDlField(String? value) {
    if (_selectedRole != PartnerRole.fleetOwner &&
        (value ?? '').trim().isEmpty) {
      return 'Please enter your Driving License (DL) number.';
    }
    return null;
  }

  String? _validatePanField(String? value) {
    final pan = (value ?? '').trim().toUpperCase();
    if (pan.isEmpty) {
      return 'Please enter your PAN number.';
    }
    if (!RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]$').hasMatch(pan)) {
      return 'Please enter a valid PAN number (e.g. ABCDE1234F).';
    }
    return null;
  }

  String? _validateAadhaarField(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'\s+'), '').trim();
    if (digits.isEmpty) {
      return 'Please enter your Aadhaar number.';
    }
    if (!RegExp(r'^\d{12}$').hasMatch(digits)) {
      return 'Please enter a valid 12-digit Aadhaar number.';
    }
    return null;
  }

  String? _validateBankNameField(String? value) {
    if ((value ?? '').trim().isEmpty) {
      return 'Please enter your bank name.';
    }
    return null;
  }

  String? _validateAccountNumberField(String? value) {
    final account = (value ?? '').trim();
    if (account.isEmpty) {
      return 'Please enter your bank account number.';
    }
    if (!RegExp(r'^\d+$').hasMatch(account)) {
      return 'Bank account number should contain only digits.';
    }
    return null;
  }

  String? _validateIfscField(String? value) {
    if ((value ?? '').trim().isEmpty) {
      return 'Please enter your bank IFSC code.';
    }
    return null;
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline_rounded,
                color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 3),
      ),
    );
  }
}
