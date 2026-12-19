import '../models/models.dart';
import '../models/api/vehicle_api_models.dart';
import '../services/user_preferences_service.dart';
import 'api/driver_api_repository.dart';

abstract class VehicleRepository {
  VehicleApiModel? get lastPorterVehicleDetails;
  Future<List<Vehicle>> getVehicles({Partner? partner});
  Future<Vehicle?> getActiveVehicle({Partner? partner});
  Future<Vehicle> getRentalVehicleDetails(String vehicleId);
  Future<Vehicle> addVehicle(Vehicle vehicle, {bool isRental = false});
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

  Future<({String? vehicleId, VehicleApiModel? fallbackModel})>
      _resolveSinglePartnerVehicleTarget(
    Partner? partner, {
    required bool isRider,
    required bool isBlackbuck,
  }) async {
    final driverIdStr = partner?.id.trim() ?? '';
    final partnerVehId = partner?.activeVehicleId?.trim();
    if (partnerVehId != null && partnerVehId.isNotEmpty) {
      return (vehicleId: partnerVehId, fallbackModel: null);
    }
    if (_activeVehicleId != null && _activeVehicleId!.trim().isNotEmpty) {
      return (vehicleId: _activeVehicleId!.trim(), fallbackModel: null);
    }

    final savedVehId =
        await UserPreferencesService.getActiveVehicleId(driverId: driverIdStr);
    if (savedVehId != null && savedVehId.isNotEmpty) {
      return (vehicleId: savedVehId, fallbackModel: null);
    }

    try {
      final profile = isRider
          ? await _api.getRiderProfileDetails(driverId: partner?.id)
          : (isBlackbuck
              ? await _api.getBlackbuckProfileDetails(
                  blackbuckId: partner?.id,
                )
              : await _api.getDriverProfileDetails(driverId: partner?.id));
      if (profile.primaryVehicleId != null &&
          profile.primaryVehicleId!.trim().isNotEmpty) {
        return (
          vehicleId: profile.primaryVehicleId!.trim(),
          fallbackModel: null,
        );
      }
    } catch (_) {}

    VehicleApiModel? pickMatchingVehicle(
      List<VehicleApiModel> list, {
      bool allowFirstFallback = true,
    }) {
      if (list.isEmpty) return null;
      if (driverIdStr.isNotEmpty) {
        for (final v in list) {
          if (v.driver?.toString().trim() == driverIdStr) {
            return v;
          }
        }
      }
      return allowFirstFallback ? list.first : null;
    }

    try {
      final partnerList = isRider
          ? await _api.getRiderVehicles(driverId: partner?.id)
          : (isBlackbuck
              ? await _api.getVehicles()
              : await _api.getPorterVehicles(driverId: partner?.id));
      final match = pickMatchingVehicle(
        partnerList,
        allowFirstFallback: !isBlackbuck,
      );
      final idStr = match?.id?.toString().trim();
      if (idStr != null && idStr.isNotEmpty) {
        return (vehicleId: idStr, fallbackModel: match);
      }
    } catch (_) {}

    try {
      final apiList = await _api.getVehicles();
      final match = pickMatchingVehicle(
        apiList,
        allowFirstFallback: !isBlackbuck,
      );
      final idStr = match?.id?.toString().trim();
      if (idStr != null && idStr.isNotEmpty) {
        return (vehicleId: idStr, fallbackModel: match);
      }
    } catch (_) {}

    try {
      final docsRes = isRider
          ? await _api.getRiderDocuments(driverId: partner?.id)
          : (isBlackbuck
              ? await _api.getBlackbuckDocuments(blackbuckId: partner?.id)
              : await _api.getDriverDocuments(driverId: partner?.id));
      for (final docMap in docsRes.vehiclesDocuments) {
        final idStr = (docMap['id'] ?? docMap['vehicle_id'])?.toString().trim();
        if (idStr != null && idStr.isNotEmpty) {
          return (vehicleId: idStr, fallbackModel: null);
        }
      }
    } catch (_) {}

    return (vehicleId: null, fallbackModel: null);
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

    final isRental = partner?.isRentalPartner ?? false;
    if (isRental) {
      final apiList = await _api.getRentalVehicles();
      return apiList.asMap().entries.map((entry) {
        final v = entry.value;
        final idStr = v.id?.toString() ?? '';
        final isActive = _activeVehicleId != null
            ? idStr == _activeVehicleId
            : entry.key == 0;
        return v.toVehicle(isActive: isActive);
      }).toList();
    }

    final isPorter = partner?.role == PartnerRole.porter;
    final isRider = partner?.role == PartnerRole.rider;
    final isBlackbuck = partner?.role == PartnerRole.truckDriver;
    if (isPorter || isRider || isBlackbuck) {
      final target = await _resolveSinglePartnerVehicleTarget(
        partner,
        isRider: isRider,
        isBlackbuck: isBlackbuck,
      );
      final vehicleId = target.vehicleId;
      if (vehicleId == null || vehicleId.isEmpty) {
        _lastPorterVehicleDetails = null;
        return [];
      }
      _activeVehicleId = vehicleId;
      try {
        final vehicleDetails = isRider
            ? await _api.getRiderVehicleById(vehicleId)
            : (isBlackbuck
                ? await _api.getVehicleById(vehicleId)
                : await _api.getPorterVehicleById(vehicleId));
        await UserPreferencesService.setActiveVehicleId(
          vehicleId,
          driverId: currentPartnerId,
        );
        _lastPorterVehicleDetails = vehicleDetails;
        return [vehicleDetails.toVehicle(isActive: true)];
      } catch (_) {
        final fallback = target.fallbackModel;
        if (fallback != null) {
          _lastPorterVehicleDetails = fallback;
          return [fallback.toVehicle(isActive: true)];
        }
        _lastPorterVehicleDetails = null;
        rethrow;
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
  Future<Vehicle> getRentalVehicleDetails(String vehicleId) async {
    final details = await _api.getRentalVehicleById(vehicleId);
    final idStr = details.id?.toString() ?? vehicleId;
    return details.toVehicle(isActive: _activeVehicleId == idStr);
  }

  @override
  Future<Vehicle> addVehicle(Vehicle vehicle, {bool isRental = false}) async {
    final driverId = int.tryParse(vehicle.partnerId);
    final apiModel = VehicleApiModel.fromVehicle(vehicle, driverId: driverId);
    final created = isRental
        ? await _api.addRentalVehicle(apiModel)
        : (vehicle.fleetOwnerId != null
            ? await _api.addFleetVehicle(apiModel)
            : await _api.addVehicle(apiModel));
    final createdId = created.id?.toString().trim();
    if (createdId != null && createdId.isNotEmpty) {
      _activeVehicleId = createdId;
      await UserPreferencesService.setActiveVehicleId(
        createdId,
        driverId: vehicle.partnerId,
      );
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
      if (vehicle.fleetOwnerId != null) {
        await _api.updateFleetVehicle(id, {
          'status': 'available',
          'brand': apiModel.brand,
          'model': apiModel.model,
        });
      } else {
        await _api.updateVehicle(id, apiModel.toJson());
      }
      return true;
    } catch (_) {
      return false;
    }
  }
}
