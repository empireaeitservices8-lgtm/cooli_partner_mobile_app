import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../models/api/vehicle_api_models.dart';
import 'app_providers.dart';
import 'partner_provider.dart';

class VehicleState {
  final List<Vehicle> vehicles;
  final Vehicle? activeVehicle;
  final bool isLoading;
  final String? error;

  const VehicleState({
    this.vehicles = const [],
    this.activeVehicle,
    this.isLoading = false,
    this.error,
  });

  VehicleState copyWith({
    List<Vehicle>? vehicles,
    Vehicle? activeVehicle,
    bool? isLoading,
    String? error,
  }) {
    return VehicleState(
      vehicles: vehicles ?? this.vehicles,
      activeVehicle: activeVehicle ?? this.activeVehicle,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class VehicleNotifier extends StateNotifier<VehicleState> {
  final Ref ref;

  VehicleNotifier(this.ref) : super(const VehicleState()) {
    loadVehicles();
  }

  Future<void> loadVehicles([Partner? partnerOverride]) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final partner = partnerOverride ?? ref.read(partnerNotifierProvider).partner;

      // 1. Fetch live vehicles from real backend API (/api/vehicles/)
      bool apiSucceeded = false;
      List<Vehicle> apiVehicles = [];
      try {
        final apiList =
            await ref.read(driverApiRepositoryProvider).getVehicles();
        apiSucceeded = true;
        apiVehicles = apiList.asMap().entries.map((entry) {
          final isFirst = entry.key == 0;
          return entry.value.toVehicle(isActive: isFirst);
        }).toList();
      } catch (_) {}

      final List<Vehicle> vehicles;
      if (apiSucceeded && apiVehicles.isNotEmpty) {
        vehicles = apiVehicles;
      } else {
        final repo = ref.read(vehicleRepositoryProvider);
        vehicles = await repo.getVehicles(partner: partner);
      }

      final active = vehicles.isNotEmpty
          ? vehicles.firstWhere((v) => v.isActive, orElse: () => vehicles.first)
          : null;

      state = state.copyWith(
        vehicles: vehicles,
        activeVehicle: active,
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

  Future<bool> addVehicle(Vehicle vehicle) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final partner = ref.read(partnerNotifierProvider).partner;
      final driverId = int.tryParse(partner.id);
      final apiModel = VehicleApiModel.fromVehicle(vehicle, driverId: driverId);

      try {
        await ref.read(driverApiRepositoryProvider).addVehicle(apiModel);
      } catch (_) {}

      await ref.read(vehicleRepositoryProvider).addVehicle(vehicle);
      await loadVehicles();
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: 'Failed to add vehicle.');
      return false;
    }
  }

  Future<void> setActiveVehicle(String vehicleId) async {
    state = state.copyWith(isLoading: true);
    final numId = int.tryParse(vehicleId);
    if (numId != null) {
      try {
        await ref
            .read(driverApiRepositoryProvider)
            .updateVehicleStatus(numId, 'available');
      } catch (_) {}
    }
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
      final success = await ref.read(vehicleRepositoryProvider).updateVehicle(vehicle);
      final partner = ref.read(partnerNotifierProvider).partner;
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
