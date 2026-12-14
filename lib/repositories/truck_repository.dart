import '../models/models.dart';
import '../models/api/api_models.dart';
import 'api/driver_api_repository.dart';

abstract class TruckRepository {
  Future<List<TruckLoad>> getAvailableLoads();
  Future<TruckLoad?> getLoadById(String id);
}

/// Production API Implementation of TruckRepository
/// Directly queries https://cooliedriver.pythonanywhere.com/api/loads/available/
class ApiTruckRepository implements TruckRepository {
  final DriverApiRepository _api;

  ApiTruckRepository(this._api);

  @override
  Future<List<TruckLoad>> getAvailableLoads() async {
    final loads = await _api.getAvailableLoads();
    final List<TruckLoad> results = [];
    final Set<String> seenIds = {};

    for (final load in loads) {
      final truckLoad = load.toTruckLoad();
      if (!seenIds.contains(truckLoad.id)) {
        seenIds.add(truckLoad.id);
        results.add(truckLoad);
      }
    }

    return results;
  }

  @override
  Future<TruckLoad?> getLoadById(String id) async {
    final loads = await getAvailableLoads();
    return loads.where((l) => l.id == id).firstOrNull;
  }
}
