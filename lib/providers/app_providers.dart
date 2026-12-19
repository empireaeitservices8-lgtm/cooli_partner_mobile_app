import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/network/dio_client.dart';
import '../repositories/api/driver_api_repository.dart';
import '../repositories/repositories.dart';
import '../services/location_service.dart';

// Dio & API Network Providers
final dioClientProvider = Provider<DioClient>((ref) {
  return DioClient();
});

final driverApiRepositoryProvider = Provider<DriverApiRepository>((ref) {
  final dioClient = ref.watch(dioClientProvider);
  return DriverApiRepositoryImpl(client: dioClient);
});

// Repository Providers (100% Backend API)
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final driverApi = ref.watch(driverApiRepositoryProvider);
  return ApiAuthRepository(driverApi);
});

final jobRepositoryProvider = Provider<JobRepository>((ref) {
  final driverApi = ref.watch(driverApiRepositoryProvider);
  return ApiJobRepository(driverApi);
});

final rideRepositoryProvider = Provider<RideRepository>((ref) {
  final driverApi = ref.watch(driverApiRepositoryProvider);
  return ApiRideRepository(driverApi);
});

final porterRepositoryProvider = Provider<PorterRepository>((ref) {
  final driverApi = ref.watch(driverApiRepositoryProvider);
  return ApiPorterRepository(driverApi);
});

final truckRepositoryProvider = Provider<TruckRepository>((ref) {
  final driverApi = ref.watch(driverApiRepositoryProvider);
  return ApiTruckRepository(driverApi);
});

final bidRepositoryProvider = Provider<BidRepository>((ref) {
  final driverApi = ref.watch(driverApiRepositoryProvider);
  return ApiBidRepository(driverApi);
});

final earningsRepositoryProvider = Provider<EarningsRepository>((ref) {
  final driverApi = ref.watch(driverApiRepositoryProvider);
  return ApiEarningsRepository(driverApi);
});

final vehicleRepositoryProvider = Provider<VehicleRepository>((ref) {
  final driverApi = ref.watch(driverApiRepositoryProvider);
  return ApiVehicleRepository(driverApi);
});

final documentRepositoryProvider = Provider<DocumentRepository>((ref) {
  final driverApi = ref.watch(driverApiRepositoryProvider);
  return ApiDocumentRepository(driverApi);
});

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  final driverApi = ref.watch(driverApiRepositoryProvider);
  return ApiNotificationRepository(driverApi);
});

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final driverApi = ref.watch(driverApiRepositoryProvider);
  return ApiProfileRepository(driverApi);
});

final supportRepositoryProvider = Provider<SupportRepository>((ref) {
  final driverApi = ref.watch(driverApiRepositoryProvider);
  return ApiSupportRepository(driverApi);
});

final locationServiceProvider = Provider<LocationService>((ref) {
  return PartnerLocationService();
});

final bookingsRequestedSubTabProvider = StateProvider<int?>((ref) => null);

final fleetAssignedBookingVehiclesProvider =
    StateProvider<Map<String, String>>((ref) => const {});
