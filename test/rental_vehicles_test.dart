import 'package:cooli_partner/core/network/api_endpoints.dart';
import 'package:cooli_partner/features/ride/screens/active_ride_screen.dart';
import 'package:cooli_partner/features/vehicles/screens/vehicle_details_screen.dart';
import 'package:cooli_partner/features/vehicles/screens/vehicles_list_screen.dart';
import 'package:cooli_partner/models/api/api_models.dart';
import 'package:cooli_partner/models/models.dart';
import 'package:cooli_partner/providers/providers.dart';
import 'package:cooli_partner/repositories/api/driver_api_repository.dart';
import 'package:cooli_partner/repositories/repositories.dart';
import 'package:cooli_partner/services/location_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _FakeRentalDriverApiRepository extends DriverApiRepositoryImpl {
  int rentalVehiclesCalls = 0;
  int allVehiclesCalls = 0;
  final List<dynamic> rentalVehicleDetailIds = [];
  VehicleApiModel? lastAddedRentalVehicle;

  @override
  Future<DriverProfileModel> getDriverProfile() async => DriverProfileModel(
        id: 21,
        username: 'Rental Partner',
        email: 'rental@cooli.in',
        mobile: '+91 9876543210',
        partnerType: 'rider',
        vehicleType: 'rental',
        verificationStatus: 'approved',
        isOnline: false,
        rating: 4.9,
        totalTrips: 5,
      );

  @override
  Future<List<VehicleApiModel>> getVehicles() async {
    allVehiclesCalls++;
    return [
      VehicleApiModel.fromJson({
        'id': 42,
        'vehicle_category': 'rental',
        'make_model_name': 'Toyota Innova',
        'registration_number': 'KL01AB1234',
        'payload_capacity': '7',
        'fuel_type': 'diesel',
        'rc_book_number': 'KL012345',
        'status': 'available',
      }),
    ];
  }

  @override
  Future<List<BookingApiModel>> getRiderBookings() async => [];

  @override
  Future<List<BookingApiModel>> getParcelBookings() async => [];

  @override
  Future<List<BookingApiModel>> getTruckBookings() async => [];

  @override
  Future<List<BookingApiModel>> getPendingBookings() async => [];

  @override
  Future<List<BookingApiModel>> getBookings() async => [];

  @override
  Future<List<TripApiModel>> getTrips() async => [];

  @override
  Future<BookingApiModel> updateBookingStatus(
    dynamic id,
    String status, {
    bool forceConsoleLog = false,
  }) async =>
      BookingApiModel.fromJson({'id': id, 'status': status});

  @override
  Future<List<VehicleApiModel>> getRentalVehicles() async {
    rentalVehiclesCalls++;
    return [
      VehicleApiModel.fromJson({
        'id': 42,
        'vehicle_category': 'rental',
        'make_model_name': 'Toyota Innova',
        'registration_number': 'KL01AB1234',
        'payload_capacity': '7',
        'fuel_type': 'diesel',
        'rc_book_number': 'KL012345',
        'status': 'available',
        'is_verified': true,
      }),
    ];
  }

  @override
  Future<VehicleApiModel> getRentalVehicleById(dynamic vehicleId) async {
    rentalVehicleDetailIds.add(vehicleId);
    return VehicleApiModel.fromJson({
      'id': vehicleId,
      'vehicle_category': 'rental',
      'make_model_name': 'Toyota Innova',
      'registration_number': 'KL01AB1234',
      'payload_capacity': '7',
      'fuel_type': 'diesel',
      'rc_book_number': 'KL012345',
      'status': 'available',
      'is_verified': true,
    });
  }

  @override
  Future<VehicleApiModel> addRentalVehicle(VehicleApiModel vehicle) async {
    lastAddedRentalVehicle = vehicle;
    return VehicleApiModel.fromJson({
      'id': 99,
      'vehicle_category': 'rental',
      'make_model_name': '${vehicle.brand} ${vehicle.model}'.trim(),
      'registration_number': vehicle.vehicleNumber,
      'payload_capacity': vehicle.capacity,
      'fuel_type': vehicle.fuelType.toLowerCase(),
      'rc_book_number': vehicle.rcBookNumber,
      'status': 'pending',
    });
  }
}

void main() {
  test('ApiEndpoints defines rental vehicle endpoints and /api/vehicles/add/', () {
    expect(ApiEndpoints.rentalVehicles, '/api/rental/vehicles/');
    expect(ApiEndpoints.rentalVehicleById(42), '/api/rental/vehicles/42/');
    expect(ApiEndpoints.addRentalVehicle, '/api/vehicles/add/');
  });

  test('VehicleApiModel parses rental vehicle payload fields', () {
    final model = VehicleApiModel.fromJson({
      'id': 42,
      'vehicle_category': 'rental',
      'make_model_name': 'Toyota Innova',
      'registration_number': 'KL01AB1234',
      'payload_capacity': '7',
      'fuel_type': 'diesel',
      'rc_book_number': 'KL012345',
    });

    expect(model.id, 42);
    expect(model.vehicleType, 'rental');
    expect(model.brand, 'Toyota');
    expect(model.model, 'Innova');
    expect(model.displayName, 'Toyota Innova');
    expect(model.vehicleNumber, 'KL01AB1234');
    expect(model.capacity, '7');
    expect(model.fuelType, 'diesel');
    expect(model.rcBookNumber, 'KL012345');
  });

  test('ApiVehicleRepository routes rental fetch, details, and add calls', () async {
    final fakeApi = _FakeRentalDriverApiRepository();
    final repo = ApiVehicleRepository(fakeApi);
    final rentalPartner = Partner(
      id: '21',
      name: 'Rental Partner',
      phone: '+91 9876543210',
      email: 'rental@cooli.in',
      avatarUrl: '',
      rating: 4.9,
      totalRatings: 5,
      completedJobs: 5,
      isOnline: false,
      status: PartnerStatus.active,
      role: PartnerRole.rider,
      vehicleType: 'rental',
      city: 'Kochi',
      joinedAt: DateTime(2026),
    );

    final list = await repo.getVehicles(partner: rentalPartner);
    expect(fakeApi.rentalVehiclesCalls, 1);
    expect(list.length, 1);
    expect(list.first.makeModel, 'Toyota Innova');

    final details = await repo.getRentalVehicleDetails('42');
    expect(fakeApi.rentalVehicleDetailIds, ['42']);
    expect(details.registrationNumber, 'KL01AB1234');

    final added = await repo.addVehicle(
      const Vehicle(
        id: 'temp',
        partnerId: '21',
        type: VehicleType.auto,
        makeModel: 'Toyota Innova',
        registrationNumber: 'KL01AB1234',
        capacity: '7',
        fuelType: 'Diesel',
        verificationState: VehicleVerificationState.pending,
        rcNumber: 'KL012345',
      ),
      isRental: true,
    );
    expect(fakeApi.lastAddedRentalVehicle, isNotNull);
    expect(added.makeModel, 'Toyota Innova');
  });

  testWidgets(
    'Rental Vehicles tab shows View My Vehicles & Add New Vehicle, lists vehicle name first, and opens detail screen',
    (WidgetTester tester) async {
      final fakeApi = _FakeRentalDriverApiRepository();
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, __) => const VehiclesListScreen(),
          ),
          GoRoute(
            path: '/vehicles/details',
            builder: (_, state) =>
                VehicleDetailsScreen(vehicle: state.extra as Vehicle),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            driverApiRepositoryProvider.overrideWithValue(fakeApi),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('View My Vehicles'), findsOneWidget);
      expect(find.text('Add New Vehicle'), findsOneWidget);

      await tester.tap(find.text('View My Vehicles'));
      await tester.pumpAndSettle();

      expect(fakeApi.rentalVehiclesCalls, greaterThanOrEqualTo(1));
      expect(find.text('Toyota Innova'), findsOneWidget);
      expect(find.text('KL01AB1234'), findsNothing);

      await tester.tap(find.text('Toyota Innova'));
      await tester.pumpAndSettle();

      expect(fakeApi.rentalVehicleDetailIds, contains('42'));
      expect(find.text('Vehicle Information'), findsOneWidget);
      expect(find.text('KL01AB1234'), findsOneWidget);
      expect(find.text('KL012345'), findsOneWidget);
    },
  );

  testWidgets(
    'Rental ActiveRideScreen shows /api/vehicles/ popup before starting navigation',
    (WidgetTester tester) async {
      final fakeApi = _FakeRentalDriverApiRepository();
      final job = Job(
        id: '101',
        type: JobType.ride,
        status: JobStatus.accepted,
        pickup: const LocationPoint(
          latitude: 10.0,
          longitude: 76.3,
          title: 'Kakkanad',
          address: 'Kakkanad, Kochi',
        ),
        destination: const LocationPoint(
          latitude: 10.1,
          longitude: 76.4,
          title: 'Airport',
          address: 'Nedumbassery',
        ),
        distanceKm: 18.0,
        estimatedMinutes: 35,
        grossFare: 900.0,
        netEarnings: 765.0,
        customerName: 'Rahul',
        customerPhone: '+919876543210',
        customerRating: 4.8,
        vehicleRequired: 'Rental',
        createdAt: DateTime(2026),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            driverApiRepositoryProvider.overrideWithValue(fakeApi),
            locationServiceProvider.overrideWithValue(_FakeLocationService()),
          ],
          child: MaterialApp(
            home: ActiveRideScreen(initialJob: job),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('START NAVIGATION TO PICKUP'), findsOneWidget);
      await tester.tap(find.text('START NAVIGATION TO PICKUP'));
      await tester.pumpAndSettle();

      expect(fakeApi.allVehiclesCalls, 1);
      expect(find.text('Select Vehicle'), findsOneWidget);
      expect(find.text('Toyota Innova'), findsOneWidget);

      await tester.tap(find.text('Toyota Innova'));
      await tester.pumpAndSettle();

      expect(find.text('Going to Pickup'), findsOneWidget);
      expect(find.textContaining('Selected Vehicle: Toyota Innova'), findsOneWidget);
    },
  );
}

class _FakeLocationService extends PartnerLocationService {
  @override
  Future<LocationPoint?> getCurrentLocation() async => const LocationPoint(
        latitude: 10.0,
        longitude: 76.3,
        title: 'Kakkanad',
        address: 'Kakkanad, Kochi',
      );
}
