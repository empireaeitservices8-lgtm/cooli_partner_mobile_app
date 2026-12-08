import '../models/models.dart';
import '../models/api/vehicle_api_models.dart';
import 'api/driver_api_repository.dart';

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

class ApiVehicleRepository implements VehicleRepository {
  final DriverApiRepository _api;
  String? _activeVehicleId;

  ApiVehicleRepository(this._api);

  @override
  Future<List<Vehicle>> getVehicles({Partner? partner}) async {
    try {
      final apiList = await _api.getVehicles();
      return apiList.asMap().entries.map((entry) {
        final v = entry.value;
        final idStr = v.id?.toString() ?? '';
        final isActive = _activeVehicleId != null
            ? idStr == _activeVehicleId
            : entry.key == 0;
        return v.toVehicle(isActive: isActive);
      }).toList();
    } catch (_) {
      return [];
    }
  }

  @override
  Future<Vehicle?> getActiveVehicle({Partner? partner}) async {
    final list = await getVehicles(partner: partner);
    if (list.isEmpty) return null;
    return list.firstWhere((v) => v.isActive, orElse: () => list.first);
  }

  @override
  Future<Vehicle> addVehicle(Vehicle vehicle) async {
    final driverId = int.tryParse(vehicle.partnerId);
    final apiModel = VehicleApiModel.fromVehicle(vehicle, driverId: driverId);
    final created = await _api.addVehicle(apiModel);
    return created.toVehicle(isActive: vehicle.isActive);
  }

  @override
  Future<bool> setActiveVehicle(String vehicleId) async {
    _activeVehicleId = vehicleId;
    final numId = int.tryParse(vehicleId);
    if (numId != null) {
      try {
        return await _api.updateVehicleStatus(numId, 'available');
      } catch (_) {
        return false;
      }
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
    final id = int.tryParse(vehicleId) ?? vehicleId;
    try {
      return await _api.assignDriverToVehicle(id, {
        'driver_name': driverName,
        'driver_phone': driverPhone,
        if (driverId != null) 'driver_id': int.tryParse(driverId) ?? driverId,
      });
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> deleteVehicle(String vehicleId) async {
    final id = int.tryParse(vehicleId) ?? vehicleId;
    try {
      return await _api.deleteVehicle(id);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> updateVehicle(Vehicle vehicle) async {
    final id = int.tryParse(vehicle.id) ?? vehicle.id;
    try {
      final apiModel = VehicleApiModel.fromVehicle(
        vehicle,
        driverId: int.tryParse(vehicle.partnerId),
      );
      await _api.updateVehicle(id, apiModel.toJson());
      return true;
    } catch (_) {
      return false;
    }
  }
}
