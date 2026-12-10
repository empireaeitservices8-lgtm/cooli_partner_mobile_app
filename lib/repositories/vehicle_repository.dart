import '../models/models.dart';
import '../models/api/vehicle_api_models.dart';
import 'api/driver_api_repository.dart';

abstract class VehicleRepository {
  VehicleApiModel? get lastPorterVehicleDetails;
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
  String? _lastPartnerId;
  VehicleApiModel? _lastPorterVehicleDetails;

  ApiVehicleRepository(this._api);

  @override
  VehicleApiModel? get lastPorterVehicleDetails => _lastPorterVehicleDetails;

  Future<String?> _resolvePorterVehicleId(Partner? partner) async {
    final partnerVehId = partner?.activeVehicleId?.trim();
    if (partnerVehId != null && partnerVehId.isNotEmpty) {
      return partnerVehId;
    }
    if (_activeVehicleId != null && _activeVehicleId!.trim().isNotEmpty) {
      return _activeVehicleId!.trim();
    }

    try {
      final profile = await _api.getDriverProfileDetails(driverId: partner?.id);
      if (profile.primaryVehicleId != null &&
          profile.primaryVehicleId!.trim().isNotEmpty) {
        return profile.primaryVehicleId!.trim();
      }
    } catch (_) {}

    try {
      final apiList = await _api.getVehicles();
      if (apiList.isNotEmpty) {
        final driverIdStr = partner?.id.trim() ?? '';
        final match = driverIdStr.isNotEmpty
            ? apiList.firstWhere(
                (v) => v.driver?.toString().trim() == driverIdStr,
                orElse: () => apiList.first,
              )
            : apiList.first;
        final idStr = match.id?.toString().trim();
        if (idStr != null && idStr.isNotEmpty) {
          return idStr;
        }
      }
    } catch (_) {}

    try {
      final docsRes = await _api.getDriverDocuments(driverId: partner?.id);
      for (final docMap in docsRes.vehiclesDocuments) {
        final idStr = (docMap['id'] ?? docMap['vehicle_id'])?.toString().trim();
        if (idStr != null && idStr.isNotEmpty) {
          return idStr;
        }
      }
    } catch (_) {}

    return null;
  }

  @override
  Future<List<Vehicle>> getVehicles({Partner? partner}) async {
    final currentPartnerId = partner?.id.trim();
    if (currentPartnerId != null &&
        currentPartnerId.isNotEmpty &&
        _lastPartnerId != currentPartnerId) {
      _activeVehicleId = null;
      _lastPorterVehicleDetails = null;
      _lastPartnerId = currentPartnerId;
    }

    if (partner?.role == PartnerRole.porter) {
      try {
        final vehicleId = await _resolvePorterVehicleId(partner);
        if (vehicleId == null || vehicleId.isEmpty) {
          _lastPorterVehicleDetails = null;
          return [];
        }
        _activeVehicleId = vehicleId;
        final porterVehicle = await _api.getPorterVehicleById(vehicleId);
        _lastPorterVehicleDetails = porterVehicle;
        return [porterVehicle.toVehicle(isActive: true)];
      } catch (_) {
        _lastPorterVehicleDetails = null;
        return [];
      }
    }
    _lastPorterVehicleDetails = null;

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
    final createdId = created.id?.toString().trim();
    if (createdId != null && createdId.isNotEmpty) {
      _activeVehicleId = createdId;
    }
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
