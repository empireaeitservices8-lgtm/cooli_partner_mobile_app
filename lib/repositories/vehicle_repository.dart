import '../models/models.dart';
import '../services/mock_data.dart';

abstract class VehicleRepository {
  Future<List<Vehicle>> getVehicles({Partner? partner});
  Future<Vehicle?> getActiveVehicle({Partner? partner});
  Future<Vehicle> addVehicle(Vehicle vehicle);
  Future<bool> setActiveVehicle(String vehicleId);
  Future<bool> assignDriverToVehicle({
    required String vehicleId,
    required String driverName,
    required String driverPhone,
    String? driverId,
  });
  Future<bool> deleteVehicle(String vehicleId);
  Future<bool> updateVehicle(Vehicle vehicle);
}

class MockVehicleRepository implements VehicleRepository {
  final List<Vehicle> _vehicles = List.from(MockData.vehicles);

  @override
  Future<List<Vehicle>> getVehicles({Partner? partner}) async {
    await Future.delayed(const Duration(milliseconds: 200));
    if (partner == null) return List.from(_vehicles);

    switch (partner.role) {
      case PartnerRole.rider:
        return _vehicles
            .where((v) =>
                v.type == VehicleType.auto ||
                v.type == VehicleType.bike ||
                v.makeModel.toLowerCase().contains('dzire') ||
                v.partnerId == partner.id)
            .toList();
      case PartnerRole.porter:
        return _vehicles
            .where((v) =>
                v.type == VehicleType.miniTruck ||
                v.type == VehicleType.pickupTruck ||
                v.partnerId == partner.id)
            .toList();
      case PartnerRole.truckDriver:
        return _vehicles
            .where((v) =>
                v.assignedDriverId == partner.id ||
                v.partnerId == partner.id ||
                (v.assignedDriverName != null &&
                    v.assignedDriverName!
                        .toLowerCase()
                        .contains(partner.name.toLowerCase())) ||
                v.id == partner.activeVehicleId ||
                v.id == 'veh-003')
            .toList();
      case PartnerRole.fleetOwner:
        return _vehicles
            .where((v) =>
                (v.fleetOwnerId == partner.id ||
                    v.fleetOwnerId == 'CP50901' ||
                    v.partnerId == partner.id) &&
                (v.type == VehicleType.heavyTruck ||
                    v.type == VehicleType.container))
            .toList();
      case PartnerRole.supplier:
        return _vehicles
            .where((v) =>
                v.partnerId == partner.id ||
                v.partnerId == 'CP60120' ||
                v.id.startsWith('depot-'))
            .toList();
    }
  }

  @override
  Future<Vehicle?> getActiveVehicle({Partner? partner}) async {
    final list = await getVehicles(partner: partner);
    try {
      return list.firstWhere((v) => v.isActive);
    } catch (_) {
      return list.isNotEmpty ? list.first : null;
    }
  }

  @override
  Future<Vehicle> addVehicle(Vehicle vehicle) async {
    await Future.delayed(const Duration(milliseconds: 500));
    _vehicles.add(vehicle);
    return vehicle;
  }

  @override
  Future<bool> setActiveVehicle(String vehicleId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    for (int i = 0; i < _vehicles.length; i++) {
      _vehicles[i] =
          _vehicles[i].copyWith(isActive: _vehicles[i].id == vehicleId);
    }
    return true;
  }

  @override
  Future<bool> assignDriverToVehicle({
    required String vehicleId,
    required String driverName,
    required String driverPhone,
    String? driverId,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final index = _vehicles.indexWhere((v) => v.id == vehicleId);
    if (index != -1) {
      _vehicles[index] = _vehicles[index].copyWith(
        assignedDriverName: driverName,
        assignedDriverPhone: driverPhone,
        assignedDriverId: driverId,
        driverStatus: 'Assigned & Active',
      );
      return true;
    }
    return false;
  }

  @override
  Future<bool> deleteVehicle(String vehicleId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final initialLength = _vehicles.length;
    _vehicles.removeWhere((v) => v.id == vehicleId);
    return _vehicles.length < initialLength;
  }

  @override
  Future<bool> updateVehicle(Vehicle vehicle) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final index = _vehicles.indexWhere((v) => v.id == vehicle.id);
    if (index != -1) {
      _vehicles[index] = vehicle;
      return true;
    }
    return false;
  }
}
