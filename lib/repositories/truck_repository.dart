import '../models/models.dart';
import '../models/api/api_models.dart';
import '../services/mock_data.dart';
import 'api/driver_api_repository.dart';

abstract class TruckRepository {
  Future<List<TruckLoad>> getAvailableLoads();
  Future<TruckLoad?> getLoadById(String id);
}

/// Production API Implementation of TruckRepository
/// Directly queries https://cooliedriver.pythonanywhere.com/api/truck-bookings/
class ApiTruckRepository implements TruckRepository {
  final DriverApiRepository _api;

  ApiTruckRepository(this._api);

  @override
  Future<List<TruckLoad>> getAvailableLoads() async {
    final List<TruckLoad> results = [];
    final Set<String> seenIds = {};

    // 1. Fetch live truck bookings from /api/truck-bookings/
    try {
      final List<BookingApiModel> bookings = await _api.getTruckBookings();
      for (final b in bookings) {
        final load = b.toTruckLoad();
        if (!seenIds.contains(load.id)) {
          seenIds.add(load.id);
          results.add(load);
        }
      }
    } catch (_) {}

    // 2. Also fetch from /api/loads/ if available
    try {
      final loads = await _api.getLoads();
      for (final l in loads) {
        final id = '${l.id}';
        if (!seenIds.contains(id)) {
          seenIds.add(id);
          const dist = 100.0;
          final price = l.expectedPrice > 0 ? l.expectedPrice : 20000.0;
          results.add(TruckLoad(
            id: id,
            material: l.loadType,
            weightDescription: l.weight,
            weightTons: double.tryParse(l.weight.replaceAll(RegExp(r'[^\d.]'), '')) ?? 10.0,
            vehicleRequired: '${l.vehicleRequirement} ${l.bodyType}'.trim(),
            pickup: LocationPoint(
              latitude: l.pickupLat ?? 9.9312,
              longitude: l.pickupLng ?? 76.2673,
              title: l.pickupLocation.split(',').first,
              address: l.pickupLocation,
            ),
            destination: LocationPoint(
              latitude: l.deliveryLat ?? 11.2588,
              longitude: l.deliveryLng ?? 75.7804,
              title: l.deliveryLocation.split(',').first,
              address: l.deliveryLocation,
            ),
            distanceKm: dist,
            loadingType: 'Shipper Loading',
            deliveryDeadline: DateTime.tryParse(l.deliveryDate ?? '') ?? DateTime.now().add(const Duration(days: 1)),
            customerOfferedPrice: price,
            suggestedPrice: price * 1.1,
            estimatedDriverEarnings: price * 0.85,
            status: TruckLoadStatus.openForBidding,
            shipperName: 'Verified Shipper',
            shipperPhone: '+91 98765 43210',
            shipperRating: 4.8,
            notes: l.specialRequirements,
            createdAt: DateTime.now(),
          ));
        }
      }
    } catch (_) {}

    return results;
  }

  @override
  Future<TruckLoad?> getLoadById(String id) async {
    final loads = await getAvailableLoads();
    return loads.where((l) => l.id == id).firstOrNull;
  }
}

class MockTruckRepository implements TruckRepository {
  final List<TruckLoad> _loads = List.from(MockData.truckLoads);

  @override
  Future<List<TruckLoad>> getAvailableLoads() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return _loads;
  }

  @override
  Future<TruckLoad?> getLoadById(String id) async {
    await Future.delayed(const Duration(milliseconds: 200));
    try {
      return _loads.firstWhere((l) => l.id == id);
    } catch (_) {
      return null;
    }
  }
}
