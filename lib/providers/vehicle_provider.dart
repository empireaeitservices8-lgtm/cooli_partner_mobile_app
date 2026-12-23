import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/network/api_exceptions.dart';
import '../models/models.dart';
import '../models/api/vehicle_api_models.dart';
import 'app_providers.dart';
import 'partner_provider.dart';

class VehicleState {
  final List<Vehicle> vehicles;
  final Vehicle? activeVehicle;
  final VehicleApiModel? porterVehicleDetails;
  final bool isLoading;
  final String? error;

  const VehicleState({
    this.vehicles = const [],
    this.activeVehicle,
    this.porterVehicleDetails,
    this.isLoading = false,
    this.error,
  });

  VehicleState copyWith({
    List<Vehicle>? vehicles,
    Vehicle? activeVehicle,
    VehicleApiModel? porterVehicleDetails,
    bool clearPorterDetails = false,
    bool? isLoading,
    String? error,
  }) {
    return VehicleState(
      vehicles: vehicles ?? this.vehicles,
      activeVehicle: activeVehicle ?? this.activeVehicle,
      porterVehicleDetails: clearPorterDetails
          ? null
          : (porterVehicleDetails ?? this.porterVehicleDetails),
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class VehicleNotifier extends StateNotifier<VehicleState> {
  final Ref ref;

  VehicleNotifier(this.ref) : super(const VehicleState()) {
    ref.listen<PartnerState>(partnerNotifierProvider, (prev, next) {
      if (prev?.partner.id != next.partner.id ||
          prev?.partner.role != next.partner.role) {
        loadVehicles(next.partner);
      }
    });
    loadVehicles();
  }

  Future<void> loadVehicles([Partner? partnerOverride]) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final partner = partnerOverride ?? ref.read(partnerNotifierProvider).partner;
      final repo = ref.read(vehicleRepositoryProvider);
      final vehicles = await repo.getVehicles(partner: partner);

      final active = vehicles.isNotEmpty
          ? vehicles.firstWhere((v) => v.isActive, orElse: () => vehicles.first)
          : null;

      final isSingleVehiclePartner = !partner.isRentalPartner &&
          (partner.role == PartnerRole.porter ||
              partner.role == PartnerRole.rider ||
              partner.role == PartnerRole.truckDriver);
      state = state.copyWith(
        vehicles: vehicles,
        activeVehicle: active,
        porterVehicleDetails:
            isSingleVehiclePartner ? repo.lastPorterVehicleDetails : null,
        clearPorterDetails: !isSingleVehiclePartner,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: 'Could not load vehicles.');
    }
  }

  Future<bool> assignDriver({
    required String vehicleId,
    required String driverName,
    required String driverPhone,
    String? driverId,
  }) async {
    state = state.copyWith(isLoading: true);
    try {
      final success = await ref.read(vehicleRepositoryProvider).assignDriverToVehicle(
            vehicleId: vehicleId,
            driverName: driverName,
            driverPhone: driverPhone,
            driverId: driverId,
          );
      final partner = ref.read(partnerNotifierProvider).partner;
      await loadVehicles(partner);
      return success;
    } catch (_) {
      state = state.copyWith(isLoading: false);
      return false;
    }
  }

  Future<Vehicle?> getRentalVehicleDetails(String vehicleId) async {
    try {
      return await ref
          .read(vehicleRepositoryProvider)
          .getRentalVehicleDetails(vehicleId);
    } catch (_) {
      return null;
    }
  }

  Future<bool> addVehicle(Vehicle vehicle) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final partner = ref.read(partnerNotifierProvider).partner;
      await ref
          .read(vehicleRepositoryProvider)
          .addVehicle(vehicle, isRental: partner.isRentalPartner);
      await loadVehicles(partner);
      return true;
    } catch (e) {
      final msg =
          e is ApiException ? e.message : 'Failed to add vehicle.';
      state = state.copyWith(isLoading: false, error: msg);
      return false;
    }
  }

  Future<void> setActiveVehicle(String vehicleId) async {
    state = state.copyWith(isLoading: true);
    await ref.read(vehicleRepositoryProvider).setActiveVehicle(vehicleId);
    await loadVehicles();
  }

  Future<bool> deleteVehicle(String vehicleId) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final success = await ref.read(vehicleRepositoryProvider).deleteVehicle(vehicleId);
      final partner = ref.read(partnerNotifierProvider).partner;
      await loadVehicles(partner);
      return success;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: 'Failed to delete vehicle.');
      return false;
    }
  }

  Future<bool> updateVehicle(Vehicle vehicle) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final partner = ref.read(partnerNotifierProvider).partner;
      final effectiveVehicle =
          partner.role == PartnerRole.fleetOwner && vehicle.fleetOwnerId == null
              ? vehicle.copyWith(fleetOwnerId: partner.id)
              : vehicle;
      final success = await ref
          .read(vehicleRepositoryProvider)
          .updateVehicle(effectiveVehicle);
      await loadVehicles(partner);
      return success;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: 'Failed to update vehicle/depot.');
      return false;
    }
  }
}

final vehicleNotifierProvider = StateNotifierProvider<VehicleNotifier, VehicleState>((ref) {
  return VehicleNotifier(ref);
});
