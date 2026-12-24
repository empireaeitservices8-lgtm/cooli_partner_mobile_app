import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cooli_partner/core/network/api_endpoints.dart';
import 'package:cooli_partner/core/network/dio_client.dart';
import 'package:cooli_partner/core/widgets/selection_widgets.dart';
import 'package:cooli_partner/features/documents/screens/documents_dashboard_screen.dart';
import 'package:cooli_partner/features/earnings/screens/earnings_dashboard_screen.dart';
import 'package:cooli_partner/features/home/screens/main_shell_screen.dart';
import 'package:cooli_partner/features/jobs/screens/jobs_dashboard_screen.dart';
import 'package:cooli_partner/features/porter/screens/porter_dashboard_screen.dart';
import 'package:cooli_partner/features/profile/screens/profile_screen.dart';
import 'package:cooli_partner/features/truck/screens/bid_submitted_success_screen.dart';
import 'package:cooli_partner/features/truck/screens/truck_bid_screen.dart';
import 'package:cooli_partner/features/truck/screens/truck_bids_history_screen.dart';
import 'package:cooli_partner/features/truck/screens/truck_dashboard_screen.dart';
import 'package:cooli_partner/models/api/api_models.dart';
import 'package:cooli_partner/models/models.dart';
import 'package:cooli_partner/providers/providers.dart';
import 'package:cooli_partner/repositories/api/driver_api_repository.dart';
import 'package:cooli_partner/repositories/repositories.dart';

class _StubAvailableLoadsAdapter implements HttpClientAdapter {
  RequestOptions? lastOptions;
  final List<RequestOptions> recordedRequests = [];
  Map<String, dynamic>? bidDetails72Override;
  List<Map<String, dynamic>>? vehiclesOverride;

  static const List<Map<String, dynamic>> sampleResponse = [
    {
      'id': 45,
      'user': {
        'id': 59,
        'username': 'suku',
        'email': '',
        'mobile': '+918585858585',
        'user_type': 'customer',
      },
      'user_mobile': '+918585858585',
      'load_id': 'LOAD-2026-074',
      'status': 'bidding',
      'status_display': 'Bidding',
      'pickup_location':
          'Trans Asia Cyber Park, Trans Asia Cyber Park, Infopark Rd, Infopark Phase 2, Phase II, SEZ, Kochi, Keralam, SEZ, Kochi, Keralam',
      'pickup_city': 'Kochi',
      'pickup_state': 'Keralam',
      'pickup_city_state': 'Kochi, Keralam',
      'pickup_latitude': '10.003900',
      'pickup_longitude': '76.375700',
      'drop_location': 'Bengaluru, Karnataka',
      'drop_city': 'Bengaluru',
      'drop_state': 'Karnataka',
      'drop_city_state': 'Bengaluru, Karnataka',
      'drop_latitude': '12.971600',
      'drop_longitude': '77.594600',
      'material_type': 'other',
      'material_type_display': 'Other',
      'load_weight': '10.00',
      'truck_type': 'open_body_10_20t',
      'truck_type_display': 'Open Body 10-20T',
      'pickup_date': '2026-12-18',
      'pickup_time': '10:00:00',
      'expected_fare_min': '18500.00',
      'expected_fare_max': '22000.00',
      'special_requirements': '',
      'created_at': '2026-12-17T12:48:47.648342Z',
      'updated_at': '2026-12-18T04:41:30.122746Z',
    },
    {
      'id': 44,
      'user': {'id': 59, 'username': 'suku', 'mobile': '+918585858585'},
      'user_mobile': '+918585858585',
      'load_id': 'LOAD-2026-073',
      'status': 'bidding',
      'status_display': 'Bidding',
      'pickup_location':
          'Trans Asia Cyber Park, Trans Asia Cyber Park, Infopark Rd, Infopark Phase 2, Phase II, SEZ, Kochi, Keralam',
      'pickup_city_state': 'Kochi, Keralam',
      'pickup_latitude': '10.003900',
      'pickup_longitude': '76.375700',
      'drop_location':
          'JGPP+328, Gurumandiram Rd, Ammanchery, Perumbaikad, Keralam, Kottayam',
      'drop_city_state': 'Keralam, Kottayam',
      'drop_latitude': '9.635600',
      'drop_longitude': '76.533900',
      'material_type': 'other',
      'material_type_display': 'Other',
      'load_weight': '19.00',
      'truck_type': 'open_body_10_20t',
      'truck_type_display': 'Open Body 10-20T',
      'pickup_date': '2026-12-18',
      'pickup_time': '10:00:00',
      'expected_fare_min': '18500.00',
      'expected_fare_max': '22000.00',
      'special_requirements': '',
      'created_at': '2026-12-17T12:08:11.145458Z',
      'updated_at': '2026-12-18T04:41:30.164137Z',
    },
    {
      'id': 43,
      'user': {'id': 59, 'username': 'suku', 'mobile': '+918585858585'},
      'user_mobile': '+918585858585',
      'load_id': 'LOAD-2026-072',
      'status': 'bidding',
      'status_display': 'Bidding',
      'pickup_location': 'Kakkanad, Keralam',
      'pickup_city_state': 'Kakkanad, Keralam',
      'pickup_latitude': '10.003900',
      'pickup_longitude': '76.375700',
      'drop_location': 'Bengaluru, Karnataka',
      'drop_city_state': 'Bengaluru, Karnataka',
      'drop_latitude': '12.971600',
      'drop_longitude': '77.594600',
      'material_type': 'construction_material',
      'material_type_display': 'Construction Material',
      'load_weight': '1020.00',
      'truck_type': 'open_body_10_20t',
      'truck_type_display': 'Open Body 10-20T',
      'pickup_date': '2026-12-18',
      'pickup_time': '10:00:00',
      'expected_fare_min': '18500.00',
      'expected_fare_max': '22000.00',
      'special_requirements': '',
      'created_at': '2026-12-17T07:02:31.016753Z',
      'updated_at': '2026-12-18T04:41:30.200021Z',
    },
    {
      'id': 42,
      'user': {'id': 59, 'username': 'suku', 'mobile': '+918585858585'},
      'user_mobile': '+918585858585',
      'load_id': 'LOAD-2026-071',
      'status': 'bidding',
      'status_display': 'Bidding',
      'pickup_location':
          'MANGALASSERY, MANGALASSERY, Puliyanam - Mambra - Pongam Road, Pongam, Kizhakkummuri, Angamaly, Keralam',
      'pickup_city_state': 'Kizhakkummuri, Keralam',
      'pickup_latitude': '10.242400',
      'pickup_longitude': '76.369900',
      'drop_location':
          '4C5V+2VG, Cheruvelikunnu - Vanchinadu Rd, Marampally, Mudickal, Keralam, Kunnattunad',
      'drop_city_state': 'Keralam, Kunnattunad',
      'drop_latitude': '10.107600',
      'drop_longitude': '76.445300',
      'material_type': 'other',
      'material_type_display': 'Other',
      'load_weight': '1020.00',
      'truck_type': 'open_body_10_20t',
      'truck_type_display': 'Open Body 10-20T',
      'pickup_date': '2026-12-18',
      'pickup_time': '10:00:00',
      'expected_fare_min': '18500.00',
      'expected_fare_max': '22000.00',
      'special_requirements': '',
      'created_at': '2026-12-17T06:49:48.723140Z',
      'updated_at': '2026-12-18T04:41:30.230565Z',
    },
    {
      'id': 41,
      'user': {'id': 59, 'username': 'suku', 'mobile': '+918585858585'},
      'user_mobile': '+918585858585',
      'load_id': 'LOAD-2026-070',
      'status': 'bidding',
      'status_display': 'Bidding',
      'pickup_location':
          'Naluvazhy Kapela, Naluvazhy Kapela, Poyya, Keralam, Kodungallur, Poyya, Keralam',
      'pickup_city_state': 'Poyya, Keralam',
      'pickup_latitude': '10.206400',
      'pickup_longitude': '76.239500',
      'drop_location':
          'Tony Villa, Tony Villa, Sub Jail Rd, Periyar Nagar, Aluva, Kochi, Keralam',
      'drop_city_state': 'Kochi, Keralam',
      'drop_latitude': '10.105000',
      'drop_longitude': '76.358900',
      'material_type': 'other',
      'material_type_display': 'Other',
      'load_weight': '1020.00',
      'truck_type': 'open_body_10_20t',
      'truck_type_display': 'Open Body 10-20T',
      'pickup_date': '2026-12-18',
      'pickup_time': '10:00:00',
      'expected_fare_min': '18500.00',
      'expected_fare_max': '22000.00',
      'special_requirements': '',
      'created_at': '2026-12-17T06:46:39.776303Z',
      'updated_at': '2026-12-18T04:41:30.263449Z',
    },
  ];

  static const List<Map<String, dynamic>> sampleMyBidsResponse = [
    {
      'id': 50,
      'load': 77,
      'load_code': 'LOAD-2026-077',
      'load_status': 'driver_assigned',
      'transporter': 112,
      'transporter_name': 'flow',
      'bidder_type': 'fleet_owner',
      'transporter_rating': '0.00',
      'transporter_rating_count': 0,
      'bid_amount': '22000.00',
      'truck_type': 'container',
      'truck_number': 'REG-154-389BBB',
      'driver_name': 'flow',
      'driver_mobile_number': '+916396396390',
      'eta_hours': 1,
      'status': 'accepted',
      'created_at': '2026-12-18T09:08:07.039867Z',
      'updated_at': '2026-12-18T09:08:41.431458Z',
    },
    {
      'id': 48,
      'load': 75,
      'load_code': 'LOAD-2026-075',
      'load_status': 'bidding',
      'transporter': 112,
      'transporter_name': 'flow',
      'bidder_type': 'fleet_owner',
      'transporter_rating': '0.00',
      'transporter_rating_count': 0,
      'bid_amount': '22000.00',
      'truck_type': 'container',
      'truck_number': 'REG-154-389BBB',
      'driver_name': 'flow',
      'driver_mobile_number': '+916396396390',
      'eta_hours': 2,
      'status': 'pending',
      'created_at': '2026-12-18T07:07:08.797199Z',
      'updated_at': '2026-12-18T07:07:08.797235Z',
    },
    {
      'id': 47,
      'load': 70,
      'load_code': 'LOAD-2026-070',
      'load_status': 'bidding',
      'transporter': 112,
      'transporter_name': 'flow',
      'bidder_type': 'fleet_owner',
      'transporter_rating': '0.00',
      'transporter_rating_count': 3,
      'bid_amount': '22000.00',
      'truck_type': 'large_truck',
      'truck_number': 'KL 08 5678',
      'driver_name': 'flow',
      'driver_mobile_number': '+916396396390',
      'eta_hours': 1,
      'status': 'rejected',
      'created_at': '2026-12-17T06:49:31.478338Z',
      'updated_at': '2026-12-17T11:25:21.065088Z',
    },
  ];

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastOptions = options;
    recordedRequests.add(options);
    if (options.method == 'POST' &&
        options.uri.path == ApiEndpoints.acceptFleetBid(72)) {
      return ResponseBody.fromString(
        jsonEncode({'message': 'Bid accepted successfully'}),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    if (options.uri.path == ApiEndpoints.availableLoads) {
      return ResponseBody.fromString(
        jsonEncode(sampleResponse),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    if (options.uri.path == ApiEndpoints.myLoadBids) {
      return ResponseBody.fromString(
        jsonEncode(sampleMyBidsResponse),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    if (options.uri.path == ApiEndpoints.fleetBidDetails(40)) {
      return ResponseBody.fromString(
        jsonEncode({
          'bid_id': 40,
          'status': 'rejected',
          'load_code': 'LOAD-2026-066',
          'pickup_location': 'Kakkanad, Keralam',
          'drop_location': 'Bengaluru, Karnataka',
          'material_type': 'Construction Material',
          'load_weight': '1020 Tons',
          'truck_type': 'Open Body 10-20T',
          'pickup_datetime': '2026-12-17T10:00:00',
          'amount': '22000.00',
          'payment_method': 'Cash',
        }),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    if (options.uri.path == ApiEndpoints.fleetBidDetails(72)) {
      return ResponseBody.fromString(
        jsonEncode(
          bidDetails72Override ??
              {
                'bid_id': 72,
                'status': 'pending',
                'load_code': 'LOAD-2026-079',
                'pickup_location':
                    'Trans Asia Cyber Park, Infopark Phase 2, Kochi',
                'drop_location': 'Infopark Rd, Brahmapuram, Kochi',
                'material_type': 'Construction Material',
                'load_weight': '20 Tons',
                'truck_type': 'Open Body 10-20T',
                'pickup_datetime': '2026-12-19T10:00:00',
                'amount': '22000.00',
                'payment_method': null,
              },
        ),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    if (options.uri.path == ApiEndpoints.fleetCargoWorkflow(66)) {
      return ResponseBody.fromString(
        jsonEncode({
          'id': 66,
          'local_id': 366,
          'status': 'accepted',
          'service_type': 'transport',
          'partner_type': 'fleet_owner',
          'pickup_location': 'Kakkanad, Keralam',
          'pickup_lat': 10.0039,
          'pickup_lng': 76.3757,
          'drop_location': 'Bengaluru, Karnataka',
          'drop_lat': 12.9716,
          'drop_lng': 77.5946,
          'goods_category': 'construction_material',
          'goods_weight': '1020.00',
          'estimated_fare': '18500.00',
          'final_fare': '18500.00',
          'parcel_stage': 'booking_accepted',
          'load_id': 'LOAD-2026-066',
        }),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    if (options.uri.path == ApiEndpoints.fleetCargoGoingToPickup(66)) {
      return ResponseBody.fromString(
        jsonEncode({
          'message': 'Booking status updated successfully',
          'booking_id': 66,
          'status': 'driver_arriving',
          'pickup_location': 'Kakkanad, Keralam',
          'pickup_lat': 10.0039,
          'pickup_lng': 76.3757,
          'drop_location': 'Bengaluru, Karnataka',
          'drop_lat': 12.9716,
          'drop_lng': 77.5946,
          'parcel_stage': 'going_to_pickup',
          'load_id': 'LOAD-2026-066',
        }),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    if (options.uri.path == ApiEndpoints.vehicles) {
      return ResponseBody.fromString(
        jsonEncode(vehiclesOverride ?? const []),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    if (options.uri.path == '${ApiEndpoints.loads}77/') {
      return ResponseBody.fromString(
        jsonEncode({
          'id': 77,
          'load_id': 'LOAD-2026-077',
          'pickup_location': 'Trans Asia Cyber Park, Infopark Rd, Kochi',
          'drop_location': '292G+7Q3, Infopark Rd, Brahmapuram',
          'material_type_display': 'Construction Material',
          'load_weight': '20.00',
          'truck_type_display': 'Small truck',
          'pickup_date': '2026-12-19',
          'pickup_time': '10:00:00',
          'expected_fare_min': '18500.00',
          'expected_fare_max': '22000.00',
          'payment_method_display': 'Cash on Delivery',
        }),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    if (options.uri.path == '/api/rider/earnings/') {
      return ResponseBody.fromString(
        jsonEncode({
          'driver_id': 182,
          'service_type': 'all',
          'currency': 'INR',
          'filter': {
            'year': 2026,
            'month': 12,
            'month_name': 'December',
            'month_key': '2026-12',
            'selected_date': '2026-12-19',
            'day_label': 'Saturday, December 19',
            'short_day': 'Sat',
            'previous_date': '2026-12-18',
            'next_date': '2026-12-20',
            'show_all_month': false,
          },
          'available_months': [
            {
              'year': 2026,
              'month': 12,
              'month_name': 'December',
              'month_key': '2026-12',
            },
          ],
          'monthly_summary': {
            'total_earnings': 0,
            'total_earnings_display': '₹0.00',
            'trips_taken': 0,
            'time_spent_minutes': 0,
            'time_spent_display': '0h 00m',
          },
          'daily_summary': {
            'date': '2026-12-19',
            'day_label': 'Saturday, December 19',
            'short_day': 'Sat',
            'earnings': 0,
            'earnings_display': '₹0',
            'time_spent_minutes': 0,
            'time_spent_display': '0h 00m',
            'trips_taken': 0,
          },
          'trips_count': 0,
          'trips': [],
          'note': 'Only completed trips are shown.',
        }),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    if (options.uri.path == '/api/rider/profile/') {
      return ResponseBody.fromString(
        jsonEncode({
          'id': 182,
          'username': 'flow',
          'full_name': 'Flow Partner',
          'email': 'f@outlook.com',
          'mobile': '6396396390',
          'address': 'Kakkanad, Kochi',
          'bank_account_number': '1234567890',
          'bank_name': 'HDFC Bank',
          'ifsc_code': 'HDFC0001234',
          'verification_status': 'approved',
          'partner_type': 'rider',
          'partner_label': 'Rider',
          'total_trips': 5,
        }),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    return ResponseBody.fromString(
      '[]',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

class _FakeFleetProfileRepository extends Fake implements ProfileRepository {
  final PartnerRole role;
  final String id;
  bool? lastSetOnlineValue;

  _FakeFleetProfileRepository({
    this.role = PartnerRole.fleetOwner,
    this.id = '112',
  });

  Partner get _partner => Partner(
        id: id,
        name: 'flow',
        phone: '6396396390',
        email: 'f@outlook.com',
        avatarUrl: '',
        role: role,
        status: PartnerStatus.active,
        isOnline: false,
        rating: 0.0,
        totalRatings: 0,
        completedJobs: 0,
        city: 'Kochi',
        joinedAt: DateTime(2026, 12, 15),
      );

  @override
  Future<Partner> getProfile() async => _partner;

  @override
  Future<bool> setOnlineStatus(bool isOnline) async {
    lastSetOnlineValue = isOnline;
    return isOnline;
  }
}

class _EmptyJobRepository implements JobRepository {
  @override
  Future<bool> acceptJob(String jobId) async => true;

  @override
  Future<AcceptBookingResponse?> acceptJobWithResponse(
    String jobId, {
    JobType? jobType,
  }) async =>
      null;

  @override
  Future<bool> declineJob(String jobId) async => true;

  @override
  Future<List<Job>> getAcceptedJobs({bool isFleetOwner = false}) async => [];

  @override
  Future<List<Job>> getAvailableJobs({JobType? filterType}) async => [];

  @override
  Future<Job?> getJobById(String id) async => null;

  @override
  Future<List<Job>> getJobHistory({JobType? filterType}) async => [];
}

class _EmptyBidRepository implements BidRepository {
  @override
  Future<bool> acceptCounterOffer(String bidId) async => true;

  @override
  Future<bool> approveBid(String bidId) async => true;

  @override
  Future<bool> counterAgain(String bidId, double newBidAmount) async => true;

  @override
  Future<List<Bid>> getBids({
    BidStatus? statusFilter,
    bool isFleetOwner = false,
  }) async =>
      [];

  @override
  Future<bool> rejectBid(String bidId, {String? reason}) async => true;

  @override
  Future<bool> rejectCounterOffer(String bidId) async => true;

  @override
  Future<Bid> submitBid({
    required String loadId,
    required String loadTitle,
    required String routeSummary,
    required double customerOfferedPrice,
    required double yourBidAmount,
    String? driverName,
    String? driverPhone,
    String? vehicleNumber,
    String? truckType,
    int? etaHours,
    String? vehicleId,
    String? transporterName,
    bool useLoadBidEndpoint = false,
    bool useFleetLoadBidEndpoint = false,
    String? fleetOwnerId,
    String? fleetName,
    BidStatus? status,
    String? fleetApprovalNote,
  }) async {
    return Bid(
      id: '1',
      loadId: loadId,
      partnerId: '',
      loadTitle: loadTitle,
      routeSummary: routeSummary,
      customerOfferedPrice: customerOfferedPrice,
      yourBidAmount: yourBidAmount,
      status: BidStatus.active,
      submittedAt: DateTime(2026, 12, 18),
    );
  }
}

void main() {
  late DioClient client;
  late HttpClientAdapter originalAdapter;
  late _StubAvailableLoadsAdapter stubAdapter;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    client = DioClient();
    originalAdapter = client.dio.httpClientAdapter;
    stubAdapter = _StubAvailableLoadsAdapter();
    client.dio.httpClientAdapter = stubAdapter;
  });

  tearDown(() {
    client.dio.httpClientAdapter = originalAdapter;
  });

  test(
    'Fleet available loads calls /api/loads/available/ and parses all 5 loads',
    () async {
      final apiRepo = DriverApiRepositoryImpl(client: client);
      final truckRepo = ApiTruckRepository(apiRepo);

      final loads = await truckRepo.getAvailableLoads();

      expect(stubAdapter.lastOptions?.method, equals('GET'));
      expect(
        stubAdapter.lastOptions?.uri.toString(),
        equals('${ApiEndpoints.baseUrl}${ApiEndpoints.availableLoads}'),
      );
      expect(loads, hasLength(5));
      expect(loads.first.id, equals('45'));
      expect(loads.first.loadCode, equals('LOAD-2026-074'));
      expect(loads.first.material, equals('Other'));
      expect(loads.first.vehicleRequired, equals('Open Body 10-20T'));
      expect(loads.first.weightDescription, equals('10 Ton'));
      expect(loads.first.customerOfferedPrice, equals(18500.0));
      expect(loads.first.expectedFareMax, equals(22000.0));
      expect(loads[2].loadCode, equals('LOAD-2026-072'));
      expect(loads[2].material, equals('Construction Material'));
      expect(loads[4].id, equals('41'));
      expect(loads[4].loadCode, equals('LOAD-2026-070'));
    },
  );

  testWidgets(
    'Fleet Bookings -> Available renders loads returned by /api/loads/available/',
    (tester) async {
      final apiRepo = DriverApiRepositoryImpl(client: client);
      final fakeProfileRepo = _FakeFleetProfileRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dioClientProvider.overrideWithValue(client),
            driverApiRepositoryProvider.overrideWithValue(apiRepo),
            truckRepositoryProvider.overrideWithValue(
              ApiTruckRepository(apiRepo),
            ),
            profileRepositoryProvider.overrideWithValue(fakeProfileRepo),
            jobRepositoryProvider.overrideWithValue(_EmptyJobRepository()),
            bidRepositoryProvider.overrideWithValue(_EmptyBidRepository()),
          ],
          child: const MaterialApp(home: JobsDashboardScreen()),
        ),
      );

      await tester.pumpAndSettle();

      final element = tester.element(find.byType(JobsDashboardScreen));
      final container = ProviderScope.containerOf(element);
      expect(container.read(partnerNotifierProvider).partner.isOnline, isTrue);
      expect(fakeProfileRepo.lastSetOnlineValue, isTrue);

      expect(find.text('Role: Fleet Owner (Fleet)'), findsOneWidget);
      expect(find.text('No Available Loads Found'), findsNothing);
      expect(find.text('Kochi, Keralam'), findsWidgets);
      expect(find.text('Bengaluru, Karnataka'), findsWidgets);
      expect(find.text('Truck Type'), findsWidgets);
      expect(find.text('Material Type'), findsWidgets);
      expect(find.text('Pickup Date & Time'), findsWidgets);
      expect(find.text('Payment Method'), findsWidgets);
      expect(find.text('Bidding'), findsNothing);
      expect(find.text('Load ID'), findsWidgets);
      expect(find.text('Expected Fare'), findsWidgets);
      expect(find.text('LOAD-2026-074'), findsOneWidget);
      expect(find.text('Open Body 10-20T'), findsWidgets);
      expect(find.text('₹18500'), findsWidgets);
      expect(find.text('CALL'), findsWidgets);
      expect(find.text('BID'), findsWidgets);
      expect(find.text('ACCEPT'), findsNothing);
      expect(find.byIcon(Icons.chevron_right_rounded), findsNothing);
    },
  );

  testWidgets(
    'BlackBuck Bookings -> Available renders loads with updated layout',
    (tester) async {
      final apiRepo = DriverApiRepositoryImpl(client: client);
      final fakeProfileRepo = _FakeFleetProfileRepository(
        role: PartnerRole.truckDriver,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dioClientProvider.overrideWithValue(client),
            driverApiRepositoryProvider.overrideWithValue(apiRepo),
            truckRepositoryProvider.overrideWithValue(
              ApiTruckRepository(apiRepo),
            ),
            profileRepositoryProvider.overrideWithValue(fakeProfileRepo),
            jobRepositoryProvider.overrideWithValue(_EmptyJobRepository()),
            bidRepositoryProvider.overrideWithValue(_EmptyBidRepository()),
          ],
          child: const MaterialApp(home: JobsDashboardScreen()),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Role: Truck Driver (Truck)'), findsOneWidget);
      expect(find.text('Kochi, Keralam'), findsWidgets);
      expect(find.text('Bengaluru, Karnataka'), findsWidgets);
      expect(find.text('Truck Type'), findsWidgets);
      expect(find.text('Open Body 10-20T'), findsWidgets);
      expect(find.text('Material Type'), findsWidgets);
      expect(find.text('Pickup Date & Time'), findsWidgets);
      expect(find.text('Payment Method'), findsWidgets);
      expect(find.text('Bidding'), findsNothing);
      expect(find.text('LOAD-2026-074'), findsOneWidget);
      expect(find.text('₹18500'), findsWidgets);
      expect(find.text('CALL'), findsWidgets);
      expect(find.text('BID'), findsWidgets);
      expect(find.text('ACCEPT'), findsNothing);
      expect(find.byIcon(Icons.chevron_right_rounded), findsNothing);
    },
  );

  test(
    'Fleet Bids calls /api/loads/my-bids/ and maps all bid fields',
    () async {
      final apiRepo = DriverApiRepositoryImpl(client: client);
      final bidRepo = ApiBidRepository(apiRepo);

      final bids = await bidRepo.getBids(isFleetOwner: true);

      expect(stubAdapter.lastOptions?.method, equals('GET'));
      expect(
        stubAdapter.lastOptions?.uri.toString(),
        equals('${ApiEndpoints.baseUrl}${ApiEndpoints.myLoadBids}'),
      );
      expect(bids, hasLength(3));
      expect(bids[0].id, equals('50'));
      expect(bids[0].loadTitle, equals('LOAD-2026-077'));
      expect(bids[0].vehicleNumber, equals('REG-154-389BBB'));
      expect(bids[0].status, equals(BidStatus.accepted));
      expect(bids[0].yourBidAmount, equals(22000.0));
      expect(bids[1].status, equals(BidStatus.active));
      expect(bids[2].status, equals(BidStatus.rejected));
    },
  );

  testWidgets(
    'Fleet Bids & Approvals loads /api/loads/my-bids/ and shows All Bids, Accepted, Rejected filters',
    (tester) async {
      final apiRepo = DriverApiRepositoryImpl(client: client);
      final fakeProfileRepo = _FakeFleetProfileRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dioClientProvider.overrideWithValue(client),
            driverApiRepositoryProvider.overrideWithValue(apiRepo),
            truckRepositoryProvider.overrideWithValue(
              ApiTruckRepository(apiRepo),
            ),
            bidRepositoryProvider.overrideWithValue(ApiBidRepository(apiRepo)),
            profileRepositoryProvider.overrideWithValue(fakeProfileRepo),
            jobRepositoryProvider.overrideWithValue(_EmptyJobRepository()),
          ],
          child: const MaterialApp(home: TruckBidsHistoryScreen()),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Fleet Bids & Approvals'), findsOneWidget);
      expect(find.widgetWithText(FilterChipWidget, 'All Bids'), findsOneWidget);
      expect(find.widgetWithText(FilterChipWidget, 'Accepted'), findsOneWidget);
      expect(find.widgetWithText(FilterChipWidget, 'Rejected'), findsOneWidget);
      expect(find.widgetWithText(FilterChipWidget, 'Awaiting Approval'),
          findsNothing);
      expect(find.widgetWithText(FilterChipWidget, 'Counter Received'),
          findsNothing);
      expect(find.widgetWithText(FilterChipWidget, 'Active with Shipper'),
          findsNothing);
      expect(find.text('LOAD-2026-077'), findsOneWidget);
      expect(find.text('LOAD-2026-075'), findsOneWidget);
      expect(find.text('VIEW BID STATUS'), findsWidgets);

      await tester.tap(find.text('VIEW BID STATUS').first);
      await tester.pumpAndSettle();
      expect(find.text('Bid Status Details'), findsOneWidget);
      expect(find.text('Pickup Location'), findsOneWidget);
      expect(find.text('Trans Asia Cyber Park, Infopark Rd, Kochi'),
          findsOneWidget);
      expect(find.text('Drop Location'), findsOneWidget);
      expect(find.text('292G+7Q3, Infopark Rd, Brahmapuram'), findsOneWidget);
      expect(find.text('Material Type'), findsOneWidget);
      expect(find.text('Construction Material'), findsOneWidget);
      expect(find.text('Load Weight / Quantity'), findsOneWidget);
      expect(find.text('20 Ton'), findsOneWidget);
      expect(find.text('Truck Type'), findsOneWidget);
      expect(find.text('Small truck'), findsOneWidget);
      expect(find.text('Pickup Date & Time'), findsOneWidget);
      expect(find.text('19 Dec 2026, 10:00 AM'), findsOneWidget);
      expect(find.text('Amount'), findsOneWidget);
      expect(find.text('₹ 18,500 – 22,000'), findsOneWidget);
      expect(find.text('Payment Method'), findsOneWidget);
      expect(find.text('Cash on Delivery'), findsOneWidget);
      expect(find.text('Bid Amount'), findsNothing);
      expect(find.text('Truck Number'), findsNothing);
      expect(find.text('Driver Mobile'), findsNothing);

      await tester.ensureVisible(find.text('CLOSE'));
      await tester.tap(find.text('CLOSE'));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilterChipWidget, 'Rejected'));
      await tester.pumpAndSettle();
      expect(find.text('LOAD-2026-070'), findsOneWidget);
      expect(find.text('LOAD-2026-077'), findsNothing);
      expect(find.text('VIEW BID STATUS'), findsNothing);
    },
  );

  testWidgets(
    'BlackBuck Bookings includes scrollable All Bids and Pending tabs while Rider keeps 3 tabs',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final apiRepo = DriverApiRepositoryImpl(client: client);
      final driverBidRepo = _MultiBidRepository([
        Bid(
          id: '72',
          loadId: '79',
          partnerId: '24',
          loadTitle: 'LOAD-2026-079',
          routeSummary: 'Open Body 10-20T',
          customerOfferedPrice: 22000,
          yourBidAmount: 22000,
          status: BidStatus.active,
          submittedAt: DateTime(2026, 12, 18, 10),
          rawStatus: 'pending',
        ),
        Bid(
          id: '12',
          loadId: '82',
          partnerId: '24',
          loadTitle: 'Load #82',
          routeSummary: 'Kochi -> Chennai',
          customerOfferedPrice: 21000,
          yourBidAmount: 21000,
          status: BidStatus.accepted,
          submittedAt: DateTime(2026, 12, 18, 9),
          rawStatus: 'accepted',
        ),
      ]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dioClientProvider.overrideWithValue(client),
            driverApiRepositoryProvider.overrideWithValue(apiRepo),
            truckRepositoryProvider.overrideWithValue(
              ApiTruckRepository(apiRepo),
            ),
            profileRepositoryProvider.overrideWithValue(
              _FakeFleetProfileRepository(role: PartnerRole.rider),
            ),
            jobRepositoryProvider.overrideWithValue(_EmptyJobRepository()),
            bidRepositoryProvider.overrideWithValue(driverBidRepo),
          ],
          child: const MaterialApp(home: JobsDashboardScreen()),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Available'), findsOneWidget);
      expect(find.text('Accepted'), findsOneWidget);
      expect(find.text('Completed'), findsOneWidget);
      expect(find.text('All Bids'), findsNothing);
      expect(find.text('Pending'), findsNothing);

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            dioClientProvider.overrideWithValue(client),
            driverApiRepositoryProvider.overrideWithValue(apiRepo),
            truckRepositoryProvider.overrideWithValue(
              ApiTruckRepository(apiRepo),
            ),
            profileRepositoryProvider.overrideWithValue(
              _FakeFleetProfileRepository(role: PartnerRole.truckDriver),
            ),
            jobRepositoryProvider.overrideWithValue(_EmptyJobRepository()),
            bidRepositoryProvider.overrideWithValue(driverBidRepo),
          ],
          child: const MaterialApp(home: JobsDashboardScreen()),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(SingleChildScrollView), findsWidgets);
      expect(find.text('Available'), findsOneWidget);
      expect(find.text('Accepted'), findsOneWidget);
      expect(find.text('Completed'), findsOneWidget);
      expect(find.text('All Bids'), findsOneWidget);
      expect(find.text('Pending'), findsOneWidget);

      await tester.ensureVisible(find.text('All Bids'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('All Bids'));
      await tester.pumpAndSettle();

      expect(find.text('LOAD-2026-079'), findsOneWidget);
      expect(find.text('Load #82'), findsOneWidget);
      expect(find.text('VIEW BID STATUS'), findsWidgets);

      await tester.tap(find.text('VIEW BID STATUS').first);
      await tester.pumpAndSettle();
      expect(
        (client.dio.httpClientAdapter as _StubAvailableLoadsAdapter)
            .lastOptions
            ?.uri
            .path,
        ApiEndpoints.fleetBidDetails(72),
      );
      expect(find.text('Bid Status Details'), findsOneWidget);
      expect(
        find.text('Trans Asia Cyber Park, Infopark Phase 2, Kochi'),
        findsOneWidget,
      );
      expect(find.text('Infopark Rd, Brahmapuram, Kochi'), findsOneWidget);
      expect(find.text('Construction Material'), findsOneWidget);
      expect(find.text('20 Tons'), findsOneWidget);
      expect(find.text('₹ 22,000'), findsOneWidget);
      expect(find.text('—'), findsOneWidget);

      await tester.ensureVisible(find.text('CLOSE'));
      await tester.tap(find.text('CLOSE'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Pending'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pending'));
      await tester.pumpAndSettle();

      expect(find.text('LOAD-2026-079'), findsOneWidget);
      expect(find.text('Load #82'), findsNothing);
      expect(find.text('VIEW BID STATUS'), findsNothing);

      // BlackBuck Bids & Approvals screen under All Bids also shows VIEW BID STATUS
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            dioClientProvider.overrideWithValue(client),
            driverApiRepositoryProvider.overrideWithValue(apiRepo),
            truckRepositoryProvider.overrideWithValue(
              ApiTruckRepository(apiRepo),
            ),
            profileRepositoryProvider.overrideWithValue(
              _FakeFleetProfileRepository(role: PartnerRole.truckDriver),
            ),
            jobRepositoryProvider.overrideWithValue(_EmptyJobRepository()),
            bidRepositoryProvider.overrideWithValue(driverBidRepo),
          ],
          child: const MaterialApp(home: TruckBidsHistoryScreen()),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('VIEW BID STATUS'), findsWidgets);
      await tester.tap(find.text('VIEW BID STATUS').first);
      await tester.pumpAndSettle();
      expect(find.text('Bid Status Details'), findsOneWidget);
      await tester.ensureVisible(find.text('CLOSE'));
      await tester.tap(find.text('CLOSE'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.widgetWithText(FilterChipWidget, 'Rejected'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilterChipWidget, 'Rejected'));
      await tester.pumpAndSettle();
      expect(find.text('VIEW BID STATUS'), findsNothing);
    },
  );

  testWidgets(
    'Fleet Bookings includes All Bids and Pending tabs and scrolls neatly on narrow screens',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final apiRepo = DriverApiRepositoryImpl(client: client);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dioClientProvider.overrideWithValue(client),
            driverApiRepositoryProvider.overrideWithValue(apiRepo),
            truckRepositoryProvider.overrideWithValue(
              ApiTruckRepository(apiRepo),
            ),
            profileRepositoryProvider.overrideWithValue(
              _FakeFleetProfileRepository(role: PartnerRole.fleetOwner),
            ),
            jobRepositoryProvider.overrideWithValue(_EmptyJobRepository()),
            bidRepositoryProvider.overrideWithValue(ApiBidRepository(apiRepo)),
          ],
          child: const MaterialApp(home: JobsDashboardScreen()),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(SingleChildScrollView), findsWidgets);
      expect(find.text('Available'), findsOneWidget);
      expect(find.text('Accepted'), findsOneWidget);
      expect(find.text('Completed'), findsOneWidget);
      expect(find.text('All Bids'), findsOneWidget);
      expect(find.text('Pending'), findsOneWidget);

      await tester.ensureVisible(find.text('All Bids'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('All Bids'));
      await tester.pumpAndSettle();

      expect(find.text('LOAD-2026-077'), findsOneWidget);
      expect(find.text('LOAD-2026-075'), findsOneWidget);
      expect(find.text('VIEW BID STATUS'), findsWidgets);

      await tester.ensureVisible(find.text('Pending'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pending'));
      await tester.pumpAndSettle();

      expect(find.text('LOAD-2026-075'), findsOneWidget);
      expect(find.text('LOAD-2026-077'), findsNothing);
      expect(find.text('LOAD-2026-070'), findsNothing);
    },
  );

  testWidgets(
    'Fleet Bookings -> All Bids -> VIEW BID STATUS calls GET /api/fleet/bids/72/ and displays details',
    (tester) async {
      final apiRepo = DriverApiRepositoryImpl(client: client);
      final bid72Repo = _SingleBidRepository(
        Bid(
          id: '72',
          loadId: '79',
          partnerId: '112',
          loadTitle: 'LOAD-2026-079',
          routeSummary: 'Open Body 10-20T',
          customerOfferedPrice: 22000,
          yourBidAmount: 22000,
          status: BidStatus.active,
          submittedAt: DateTime(2026, 12, 18, 12),
          rawStatus: 'pending',
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dioClientProvider.overrideWithValue(client),
            driverApiRepositoryProvider.overrideWithValue(apiRepo),
            truckRepositoryProvider.overrideWithValue(
              ApiTruckRepository(apiRepo),
            ),
            profileRepositoryProvider.overrideWithValue(
              _FakeFleetProfileRepository(role: PartnerRole.fleetOwner),
            ),
            jobRepositoryProvider.overrideWithValue(_EmptyJobRepository()),
            bidRepositoryProvider.overrideWithValue(bid72Repo),
          ],
          child: const MaterialApp(home: JobsDashboardScreen()),
        ),
      );

      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('All Bids'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('All Bids'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('VIEW BID STATUS').first);
      await tester.pumpAndSettle();

      expect(
        (client.dio.httpClientAdapter as _StubAvailableLoadsAdapter)
            .lastOptions
            ?.uri
            .path,
        ApiEndpoints.fleetBidDetails(72),
      );
      expect(find.text('Bid Status Details'), findsOneWidget);
      expect(
        find.text('Trans Asia Cyber Park, Infopark Phase 2, Kochi'),
        findsOneWidget,
      );
      expect(find.text('Infopark Rd, Brahmapuram, Kochi'), findsOneWidget);
      expect(find.text('Construction Material'), findsOneWidget);
      expect(find.text('20 Tons'), findsOneWidget);
      expect(find.text('Open Body 10-20T'), findsWidgets);
      expect(find.text('19 Dec 2026, 10:00 AM'), findsOneWidget);
      expect(find.text('₹ 22,000'), findsOneWidget);
      expect(find.text('—'), findsOneWidget);
    },
  );

  testWidgets(
    'BlackBuck and Fleet Bookings -> Accepted includes DETAILS button that calls GET /api/fleet/bids/72/',
    (tester) async {
      final apiRepo = DriverApiRepositoryImpl(client: client);
      (client.dio.httpClientAdapter as _StubAvailableLoadsAdapter)
          .bidDetails72Override = {
        'bid_id': 72,
        'status': 'accepted',
        'load_code': 'LOAD-2026-079',
        'pickup_location': 'Trans Asia Cyber Park, Infopark Phase 2, Kochi',
        'drop_location': 'Infopark Rd, Brahmapuram, Kochi',
        'material_type': 'Construction Material',
        'load_weight': '20 Tons',
        'truck_type': 'Open Body 10-20T',
        'pickup_datetime': '2026-12-19T10:00:00',
        'amount': '22000.00',
        'payment_method': 'Cash',
      };
      final acceptedJob = BookingApiModel.fromJson({
        'id': 66,
        'bid_id': 72,
        'status': 'driver_assigned',
        'partner_type': 'fleet_owner',
        'service_type': 'transport',
        'load_code': 'LOAD-2026-079',
        'pickup_location': 'Trans Asia Cyber Park, Infopark Phase 2, Kochi',
        'drop_location': 'Infopark Rd, Brahmapuram, Kochi',
        'estimated_fare': '22000.00',
        'vehicle_type': 'Open Body 10-20T',
        'goods_category': 'Construction Material',
        'goods_weight': '20.00',
      }).toJob(overrideStatus: JobStatus.accepted);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dioClientProvider.overrideWithValue(client),
            driverApiRepositoryProvider.overrideWithValue(apiRepo),
            truckRepositoryProvider.overrideWithValue(
              ApiTruckRepository(apiRepo),
            ),
            profileRepositoryProvider.overrideWithValue(
              _FakeFleetProfileRepository(role: PartnerRole.truckDriver),
            ),
            jobRepositoryProvider.overrideWithValue(
              _SingleAcceptedJobRepository(acceptedJob),
            ),
            bidRepositoryProvider.overrideWithValue(_EmptyBidRepository()),
          ],
          child: const MaterialApp(home: JobsDashboardScreen()),
        ),
      );

      await tester.pumpAndSettle();
      await tester.tap(find.text('Accepted'));
      await tester.pumpAndSettle();
      expect(find.text('START'), findsOneWidget);
      expect(find.text('DETAILS'), findsOneWidget);

      await tester.tap(find.text('DETAILS'));
      await tester.pumpAndSettle();

      expect(
        (client.dio.httpClientAdapter as _StubAvailableLoadsAdapter)
            .lastOptions
            ?.uri
            .path,
        ApiEndpoints.fleetBidDetails(72),
      );
      expect(find.text('Bid Status Details'), findsOneWidget);
      expect(find.text('Cash'), findsOneWidget);
      expect(find.text('₹ 22,000'), findsOneWidget);

      await tester.ensureVisible(find.text('CLOSE'));
      await tester.tap(find.text('CLOSE'));
      await tester.pumpAndSettle();
      (client.dio.httpClientAdapter as _StubAvailableLoadsAdapter).lastOptions =
          null;

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            dioClientProvider.overrideWithValue(client),
            driverApiRepositoryProvider.overrideWithValue(apiRepo),
            truckRepositoryProvider.overrideWithValue(
              ApiTruckRepository(apiRepo),
            ),
            profileRepositoryProvider.overrideWithValue(
              _FakeFleetProfileRepository(role: PartnerRole.fleetOwner),
            ),
            jobRepositoryProvider.overrideWithValue(
              _SingleAcceptedJobRepository(acceptedJob),
            ),
            bidRepositoryProvider.overrideWithValue(_EmptyBidRepository()),
          ],
          child: const MaterialApp(home: JobsDashboardScreen()),
        ),
      );

      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Accepted'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Accepted'));
      await tester.pumpAndSettle();

      expect(find.text('ASSIGN'), findsOneWidget);
      expect(find.text('DETAILS'), findsOneWidget);

      await tester.tap(find.text('DETAILS'));
      await tester.pumpAndSettle();

      expect(
        (client.dio.httpClientAdapter as _StubAvailableLoadsAdapter)
            .lastOptions
            ?.uri
            .path,
        ApiEndpoints.fleetBidDetails(72),
      );
      expect(find.text('Bid Status Details'), findsOneWidget);
      expect(
        find.text('Trans Asia Cyber Park, Infopark Phase 2, Kochi'),
        findsWidgets,
      );
      expect(find.text('Infopark Rd, Brahmapuram, Kochi'), findsWidgets);
      expect(find.text('Construction Material'), findsOneWidget);
      expect(find.text('20 Tons'), findsOneWidget);
      expect(find.text('Open Body 10-20T'), findsWidgets);
      expect(find.text('19 Dec 2026, 10:00 AM'), findsOneWidget);
      expect(find.text('₹ 22,000'), findsOneWidget);
      expect(find.text('Cash'), findsOneWidget);
      expect(find.text('Accepted'), findsWidgets);
    },
  );

  testWidgets(
    'Fleet Truck Marketplace ACCEPT calls POST /api/fleet/bids/72/accept/',
    (tester) async {
      final apiRepo = DriverApiRepositoryImpl(client: client);
      final adapter = client.dio.httpClientAdapter as _StubAvailableLoadsAdapter;
      final loadWithBid = LoadApiModel.fromJson({
        'id': 79,
        'bid_id': 72,
        'load_id': 'LOAD-2026-079',
        'status': 'bidding',
        'pickup_location': 'Trans Asia Cyber Park, Infopark Phase 2, Kochi',
        'drop_location': 'Infopark Rd, Brahmapuram, Kochi',
        'material_type_display': 'Construction Material',
        'load_weight': '20.00',
        'truck_type_display': 'Open Body 10-20T',
        'expected_fare_min': '22000.00',
      }).toTruckLoad();

      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, __) => const TruckDashboardScreen(),
          ),
          GoRoute(
            path: '/truck/details',
            builder: (_, __) => const Scaffold(body: Text('Trip Details')),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dioClientProvider.overrideWithValue(client),
            driverApiRepositoryProvider.overrideWithValue(apiRepo),
            truckRepositoryProvider.overrideWithValue(
              _SingleLoadTruckRepository(loadWithBid),
            ),
            profileRepositoryProvider.overrideWithValue(
              _FakeFleetProfileRepository(role: PartnerRole.fleetOwner),
            ),
            jobRepositoryProvider.overrideWithValue(_EmptyJobRepository()),
            bidRepositoryProvider.overrideWithValue(_EmptyBidRepository()),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );

      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('ACCEPT').first);
      await tester.tap(find.text('ACCEPT').first);
      await tester.pumpAndSettle();

      expect(
        adapter.recordedRequests.any(
          (r) => r.method == 'POST' && r.uri.path == ApiEndpoints.acceptFleetBid(72),
        ),
        isTrue,
      );
    },
  );

  testWidgets(
    'BlackBuck Submit Bid (Driver) SUBMIT FOR APPROVAL navigates to BidSubmittedSuccessScreen',
    (tester) async {
      final apiRepo = DriverApiRepositoryImpl(client: client);
      final sampleLoad = LoadApiModel.fromJson({
        'id': 59,
        'load_id': 'LOAD-2026-059',
        'status': 'bidding',
        'pickup_location': 'Kochi, Keralam',
        'drop_location': 'Bengaluru, Karnataka',
        'material_type_display': 'Construction Material',
        'load_weight': '20.00',
        'truck_type_display': 'Open Body 10-20T',
        'expected_fare_min': '19500.00',
      }).toTruckLoad();

      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, __) => TruckBidScreen(load: sampleLoad),
          ),
          GoRoute(
            path: '/truck/bid-submitted',
            builder: (_, state) {
              final rawExtra = state.extra;
              final amount = rawExtra is num
                  ? rawExtra.toDouble()
                  : (double.tryParse(rawExtra?.toString() ?? '0') ?? 0.0);
              return BidSubmittedSuccessScreen(bidAmount: amount);
            },
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dioClientProvider.overrideWithValue(client),
            driverApiRepositoryProvider.overrideWithValue(apiRepo),
            truckRepositoryProvider.overrideWithValue(
              _SingleLoadTruckRepository(sampleLoad),
            ),
            profileRepositoryProvider.overrideWithValue(
              _FakeFleetProfileRepository(role: PartnerRole.truckDriver),
            ),
            jobRepositoryProvider.overrideWithValue(_EmptyJobRepository()),
            bidRepositoryProvider.overrideWithValue(_EmptyBidRepository()),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('Submit Bid (Driver)'), findsOneWidget);
      expect(find.text('SUBMIT FOR APPROVAL'), findsOneWidget);

      await tester.ensureVisible(find.text('SUBMIT FOR APPROVAL'));
      await tester.tap(find.text('SUBMIT FOR APPROVAL'));
      await tester.pumpAndSettle();

      expect(find.byType(BidSubmittedSuccessScreen), findsOneWidget);
      expect(find.text('Bid Submitted '), findsOneWidget);
      expect(find.text('VIEW'), findsOneWidget);
      expect(find.text('BACK TO BOOKINGS'), findsOneWidget);
      expect(find.text('Bid Sent ✓'), findsNothing);
    },
  );

  testWidgets(
    'BlackBuck and Fleet tapping VIEW on BidSubmittedSuccessScreen goes to Bookings -> All Bids',
    (tester) async {
      final apiRepo = DriverApiRepositoryImpl(client: client);
      final driverBidRepo = _SingleBidRepository(
        Bid(
          id: '72',
          loadId: '79',
          partnerId: '112',
          loadTitle: 'LOAD-2026-079',
          routeSummary: 'Open Body 10-20T',
          customerOfferedPrice: 22000,
          yourBidAmount: 22000,
          status: BidStatus.active,
          submittedAt: DateTime(2026, 12, 18, 12),
          rawStatus: 'pending',
        ),
      );

      final blackbuckRouter = GoRouter(
        initialLocation: '/truck/bid-submitted',
        routes: [
          GoRoute(
            path: '/bookings',
            builder: (_, state) {
              final tabParam =
                  int.tryParse(state.uri.queryParameters['tab'] ?? '');
              return MainShellScreen(
                initialTab: 1,
                initialBookingsTab: tabParam,
              );
            },
          ),
          GoRoute(
            path: '/truck/bid-submitted',
            builder: (_, __) => const BidSubmittedSuccessScreen(bidAmount: 22000),
          ),
          GoRoute(
            path: '/truck/bids',
            builder: (_, __) => const Scaffold(body: Text('Fleet Bids Page')),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            dioClientProvider.overrideWithValue(client),
            driverApiRepositoryProvider.overrideWithValue(apiRepo),
            truckRepositoryProvider.overrideWithValue(
              ApiTruckRepository(apiRepo),
            ),
            profileRepositoryProvider.overrideWithValue(
              _FakeFleetProfileRepository(role: PartnerRole.truckDriver),
            ),
            jobRepositoryProvider.overrideWithValue(_EmptyJobRepository()),
            bidRepositoryProvider.overrideWithValue(driverBidRepo),
          ],
          child: MaterialApp.router(routerConfig: blackbuckRouter),
        ),
      );

      await tester.pumpAndSettle();
      await tester.tap(find.text('VIEW'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(JobsDashboardScreen), findsOneWidget);
      expect(find.text('LOAD-2026-079'), findsOneWidget);
      expect(find.text('VIEW BID STATUS'), findsOneWidget);
      expect(find.text('Fleet Bids Page'), findsNothing);

      final fleetRouter = GoRouter(
        initialLocation: '/truck/bid-submitted',
        routes: [
          GoRoute(
            path: '/bookings',
            builder: (_, state) {
              final tabParam =
                  int.tryParse(state.uri.queryParameters['tab'] ?? '');
              return MainShellScreen(
                initialTab: 1,
                initialBookingsTab: tabParam,
              );
            },
          ),
          GoRoute(
            path: '/truck/bid-submitted',
            builder: (_, __) => const BidSubmittedSuccessScreen(bidAmount: 22000),
          ),
          GoRoute(
            path: '/truck/bids',
            builder: (_, __) => const Scaffold(body: Text('Fleet Bids Page')),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            dioClientProvider.overrideWithValue(client),
            driverApiRepositoryProvider.overrideWithValue(apiRepo),
            truckRepositoryProvider.overrideWithValue(
              ApiTruckRepository(apiRepo),
            ),
            profileRepositoryProvider.overrideWithValue(
              _FakeFleetProfileRepository(role: PartnerRole.fleetOwner),
            ),
            jobRepositoryProvider.overrideWithValue(_EmptyJobRepository()),
            bidRepositoryProvider.overrideWithValue(driverBidRepo),
          ],
          child: MaterialApp.router(routerConfig: fleetRouter),
        ),
      );

      await tester.pumpAndSettle();
      await tester.tap(find.text('VIEW'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(JobsDashboardScreen), findsOneWidget);
      expect(find.text('LOAD-2026-079'), findsOneWidget);
      expect(find.text('VIEW BID STATUS'), findsOneWidget);
      expect(find.text('Fleet Bids Page'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 500));
    },
  );

  testWidgets(
    'Fleet and BlackBuck Available CALL button fits on narrow screens and reports unavailable customer phone',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final apiRepo = DriverApiRepositoryImpl(client: client);
      final loadNoPhone = LoadApiModel.fromJson({
        'id': 79,
        'load_id': 'LOAD-2026-079',
        'status': 'bidding',
        'pickup_location': 'Kochi, Keralam',
        'drop_location': 'Bengaluru, Karnataka',
        'material_type_display': 'Construction Material',
        'load_weight': '20.00',
        'truck_type_display': 'Open Body 10-20T',
        'expected_fare_min': '22000.00',
      }).toTruckLoad();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dioClientProvider.overrideWithValue(client),
            driverApiRepositoryProvider.overrideWithValue(apiRepo),
            truckRepositoryProvider.overrideWithValue(
              _SingleLoadTruckRepository(loadNoPhone),
            ),
            profileRepositoryProvider.overrideWithValue(
              _FakeFleetProfileRepository(role: PartnerRole.truckDriver),
            ),
            jobRepositoryProvider.overrideWithValue(_EmptyJobRepository()),
            bidRepositoryProvider.overrideWithValue(_EmptyBidRepository()),
          ],
          child: const MaterialApp(home: JobsDashboardScreen()),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('CALL'), findsOneWidget);
      expect(find.text('BID'), findsOneWidget);
      expect(find.text('ACCEPT'), findsNothing);

      await tester.ensureVisible(find.text('CALL'));
      await tester.tap(find.text('CALL'));
      await tester.pumpAndSettle();

      expect(
        find.text('Customer phone number is unavailable.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'BlackBuck Bookings -> All Bids -> VIEW BID STATUS calls GET /api/fleet/bids/40/ and displays rejected details',
    (tester) async {
      final apiRepo = DriverApiRepositoryImpl(client: client);
      final bid40Repo = _SingleBidRepository(
        Bid(
          id: '40',
          loadId: '66',
          partnerId: '112',
          loadTitle: 'LOAD-2026-066',
          routeSummary: 'Open Body 10-20T',
          customerOfferedPrice: 22000,
          yourBidAmount: 22000,
          status: BidStatus.rejected,
          submittedAt: DateTime(2026, 12, 17, 10),
          rawStatus: 'rejected',
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dioClientProvider.overrideWithValue(client),
            driverApiRepositoryProvider.overrideWithValue(apiRepo),
            truckRepositoryProvider.overrideWithValue(
              ApiTruckRepository(apiRepo),
            ),
            profileRepositoryProvider.overrideWithValue(
              _FakeFleetProfileRepository(role: PartnerRole.truckDriver),
            ),
            jobRepositoryProvider.overrideWithValue(_EmptyJobRepository()),
            bidRepositoryProvider.overrideWithValue(bid40Repo),
          ],
          child: const MaterialApp(home: JobsDashboardScreen()),
        ),
      );

      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('All Bids'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('All Bids'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('VIEW BID STATUS').first);
      await tester.pumpAndSettle();

      expect(
        (client.dio.httpClientAdapter as _StubAvailableLoadsAdapter)
            .lastOptions
            ?.uri
            .path,
        ApiEndpoints.fleetBidDetails(40),
      );
      expect(find.text('Bid Status Details'), findsOneWidget);
      expect(find.text('Rejected'), findsWidgets);
      expect(find.text('Kakkanad, Keralam'), findsOneWidget);
      expect(find.text('Bengaluru, Karnataka'), findsOneWidget);
      expect(find.text('Construction Material'), findsOneWidget);
      expect(find.text('1020 Tons'), findsOneWidget);
      expect(find.text('Open Body 10-20T'), findsWidgets);
      expect(find.text('17 Dec 2026, 10:00 AM'), findsOneWidget);
      expect(find.text('₹ 22,000'), findsOneWidget);
      expect(find.text('Cash'), findsOneWidget);
    },
  );

  testWidgets(
    'BlackBuck Bookings -> Accepted -> DETAILS calls GET /api/fleet/bids/40/ and displays response details',
    (tester) async {
      final apiRepo = DriverApiRepositoryImpl(client: client);
      final acceptedJob = BookingApiModel.fromJson({
        'id': 66,
        'bid_id': 40,
        'status': 'driver_assigned',
        'partner_type': 'truck_driver',
        'service_type': 'transport',
        'load_code': 'LOAD-2026-066',
        'pickup_location': 'Kakkanad, Keralam',
        'drop_location': 'Bengaluru, Karnataka',
        'estimated_fare': '22000.00',
        'vehicle_type': 'Open Body 10-20T',
        'goods_category': 'Construction Material',
        'goods_weight': '1020.00',
      }).toJob(overrideStatus: JobStatus.accepted);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dioClientProvider.overrideWithValue(client),
            driverApiRepositoryProvider.overrideWithValue(apiRepo),
            truckRepositoryProvider.overrideWithValue(
              ApiTruckRepository(apiRepo),
            ),
            profileRepositoryProvider.overrideWithValue(
              _FakeFleetProfileRepository(role: PartnerRole.truckDriver),
            ),
            jobRepositoryProvider.overrideWithValue(
              _SingleAcceptedJobRepository(acceptedJob),
            ),
            bidRepositoryProvider.overrideWithValue(_EmptyBidRepository()),
          ],
          child: const MaterialApp(home: JobsDashboardScreen()),
        ),
      );

      await tester.pumpAndSettle();
      await tester.tap(find.text('Accepted'));
      await tester.pumpAndSettle();

      expect(find.text('DETAILS'), findsOneWidget);
      await tester.tap(find.text('DETAILS'));
      await tester.pumpAndSettle();

      expect(
        (client.dio.httpClientAdapter as _StubAvailableLoadsAdapter)
            .lastOptions
            ?.uri
            .path,
        ApiEndpoints.fleetBidDetails(40),
      );
      expect(find.text('Bid Status Details'), findsOneWidget);
      expect(find.text('Rejected'), findsWidgets);
      expect(find.text('Kakkanad, Keralam'), findsWidgets);
      expect(find.text('Bengaluru, Karnataka'), findsWidgets);
      expect(find.text('Construction Material'), findsOneWidget);
      expect(find.text('1020 Tons'), findsOneWidget);
      expect(find.text('Open Body 10-20T'), findsWidgets);
      expect(find.text('17 Dec 2026, 10:00 AM'), findsOneWidget);
      expect(find.text('₹ 22,000'), findsOneWidget);
      expect(find.text('Cash'), findsOneWidget);
    },
  );

  testWidgets(
    'Earnings screen displays My Earnings without back button',
    (tester) async {
      final apiRepo = DriverApiRepositoryImpl(client: client);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dioClientProvider.overrideWithValue(client),
            driverApiRepositoryProvider.overrideWithValue(apiRepo),
            earningsRepositoryProvider.overrideWithValue(_EmptyEarningsRepository()),
            profileRepositoryProvider.overrideWithValue(
              _FakeFleetProfileRepository(role: PartnerRole.fleetOwner),
            ),
          ],
          child: const MaterialApp(home: EarningsDashboardScreen()),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('My Earnings'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);
    },
  );

  testWidgets(
    'BlackBuck Bookings -> Accepted -> START opens Fleet Cargo Delivery screen and calls fleet cargo workflow APIs',
    (tester) async {
      final apiRepo = DriverApiRepositoryImpl(client: client);
      final adapter = client.dio.httpClientAdapter as _StubAvailableLoadsAdapter;
      final acceptedJob = BookingApiModel.fromJson({
        'id': 66,
        'bid_id': 40,
        'status': 'driver_assigned',
        'partner_type': 'truck_driver',
        'service_type': 'transport',
        'load_code': 'LOAD-2026-066',
        'pickup_location': 'Kakkanad, Keralam',
        'drop_location': 'Bengaluru, Karnataka',
        'estimated_fare': '18500.00',
        'vehicle_type': 'Open Body 10-20T',
        'goods_category': 'Construction Material',
        'goods_weight': '1020.00',
      }).toJob(overrideStatus: JobStatus.accepted);

      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, __) => const JobsDashboardScreen(),
          ),
          GoRoute(
            path: '/fleet/delivery',
            builder: (_, state) {
              final job = state.extra is Job ? state.extra as Job : null;
              return PorterDashboardScreen(initialJob: job, isFleetMode: true);
            },
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dioClientProvider.overrideWithValue(client),
            driverApiRepositoryProvider.overrideWithValue(apiRepo),
            truckRepositoryProvider.overrideWithValue(
              ApiTruckRepository(apiRepo),
            ),
            porterRepositoryProvider.overrideWithValue(
              ApiPorterRepository(apiRepo),
            ),
            profileRepositoryProvider.overrideWithValue(
              _FakeFleetProfileRepository(role: PartnerRole.truckDriver),
            ),
            jobRepositoryProvider.overrideWithValue(
              _SingleAcceptedJobRepository(acceptedJob),
            ),
            bidRepositoryProvider.overrideWithValue(_EmptyBidRepository()),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );

      await tester.pumpAndSettle();
      await tester.tap(find.text('Accepted'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('START'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(PorterDashboardScreen), findsOneWidget);
      expect(find.text('Delivery'), findsOneWidget);
      expect(find.text('Fleet Cargo Delivery'), findsNothing);
      expect(find.text('NAVIGATE TO PICKUP'), findsOneWidget);
      expect(
        adapter.recordedRequests.any(
          (r) => r.method == 'GET' && r.uri.path == ApiEndpoints.fleetCargoWorkflow(66),
        ),
        isTrue,
      );

      await tester.ensureVisible(find.text('NAVIGATE TO PICKUP'));
      await tester.tap(find.text('NAVIGATE TO PICKUP'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(
        adapter.recordedRequests.any(
          (r) =>
              r.method == 'POST' &&
              r.uri.path == ApiEndpoints.fleetCargoGoingToPickup(66),
        ),
        isTrue,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 500));
    },
  );

  testWidgets(
    'Fleet Bookings -> Accepted shows ASSIGN first, calls GET /api/vehicles/ with KA 12 H5134, and changes ASSIGN to START',
    (tester) async {
      final apiRepo = DriverApiRepositoryImpl(client: client);
      final adapter = client.dio.httpClientAdapter as _StubAvailableLoadsAdapter;
      adapter.vehiclesOverride = [
        {
          'id': 12,
          'vehicle_number': 'KA 12 H5134',
          'brand': 'Tata',
          'model': '407',
          'vehicle_type': 'heavy_truck',
          'status': 'available',
        },
      ];
      final acceptedJob = BookingApiModel.fromJson({
        'id': 66,
        'bid_id': 72,
        'status': 'driver_assigned',
        'partner_type': 'fleet_owner',
        'service_type': 'transport',
        'load_code': 'LOAD-2026-066',
        'pickup_location': 'Kakkanad, Keralam',
        'drop_location': 'Bengaluru, Karnataka',
        'estimated_fare': '18500.00',
        'vehicle_type': 'Open Body 10-20T',
        'goods_category': 'Construction Material',
        'goods_weight': '1020.00',
      }).toJob(overrideStatus: JobStatus.accepted);

      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, __) => const JobsDashboardScreen(),
          ),
          GoRoute(
            path: '/fleet/delivery',
            builder: (_, state) {
              final job = state.extra is Job ? state.extra as Job : null;
              return PorterDashboardScreen(initialJob: job, isFleetMode: true);
            },
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dioClientProvider.overrideWithValue(client),
            driverApiRepositoryProvider.overrideWithValue(apiRepo),
            truckRepositoryProvider.overrideWithValue(
              ApiTruckRepository(apiRepo),
            ),
            porterRepositoryProvider.overrideWithValue(
              ApiPorterRepository(apiRepo),
            ),
            profileRepositoryProvider.overrideWithValue(
              _FakeFleetProfileRepository(role: PartnerRole.fleetOwner),
            ),
            jobRepositoryProvider.overrideWithValue(
              _SingleAcceptedJobRepository(acceptedJob),
            ),
            bidRepositoryProvider.overrideWithValue(_EmptyBidRepository()),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );

      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Accepted'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Accepted'));
      await tester.pumpAndSettle();

      expect(find.text('ASSIGN'), findsOneWidget);
      expect(find.text('START'), findsNothing);

      await tester.tap(find.text('ASSIGN'));
      await tester.pumpAndSettle();

      expect(
        adapter.recordedRequests.any(
          (r) => r.method == 'GET' && r.uri.path == ApiEndpoints.vehicles,
        ),
        isTrue,
      );
      expect(find.text('Assign Vehicle'), findsOneWidget);
      expect(find.text('KA 12 H5134'), findsOneWidget);

      await tester.tap(find.text('ASSIGN VEHICLE'));
      await tester.pumpAndSettle();

      expect(find.text('START'), findsOneWidget);
      expect(find.text('ASSIGN'), findsNothing);

      await tester.tap(find.text('START'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(PorterDashboardScreen), findsOneWidget);
      expect(find.text('Fleet Cargo Delivery'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 500));
    },
  );

  testWidgets(
    'Fleet and BlackBuck Bookings -> Completed hides START button',
    (tester) async {
      final apiRepo = DriverApiRepositoryImpl(client: client);
      final completedJob = BookingApiModel.fromJson({
        'id': 66,
        'status': 'trip_completed',
        'partner_type': 'fleet_owner',
        'service_type': 'transport',
        'load_code': 'LOAD-2026-066',
        'pickup_location': 'Kakkanad, Keralam',
        'drop_location': 'Bengaluru, Karnataka',
        'estimated_fare': '18500.00',
        'vehicle_type': 'Open Body 10-20T',
        'goods_category': 'Construction Material',
        'goods_weight': '1020.00',
      }).toJob(overrideStatus: JobStatus.completed);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dioClientProvider.overrideWithValue(client),
            driverApiRepositoryProvider.overrideWithValue(apiRepo),
            truckRepositoryProvider.overrideWithValue(
              ApiTruckRepository(apiRepo),
            ),
            profileRepositoryProvider.overrideWithValue(
              _FakeFleetProfileRepository(role: PartnerRole.fleetOwner),
            ),
            jobRepositoryProvider.overrideWithValue(
              _SingleHistoryJobRepository(completedJob),
            ),
            bidRepositoryProvider.overrideWithValue(_EmptyBidRepository()),
          ],
          child: const MaterialApp(home: JobsDashboardScreen()),
        ),
      );

      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Completed'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Completed'));
      await tester.pumpAndSettle();

      expect(find.text('Kakkanad'), findsOneWidget);
      expect(find.text('START'), findsNothing);

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            dioClientProvider.overrideWithValue(client),
            driverApiRepositoryProvider.overrideWithValue(apiRepo),
            truckRepositoryProvider.overrideWithValue(
              ApiTruckRepository(apiRepo),
            ),
            profileRepositoryProvider.overrideWithValue(
              _FakeFleetProfileRepository(role: PartnerRole.truckDriver),
            ),
            jobRepositoryProvider.overrideWithValue(
              _SingleHistoryJobRepository(completedJob),
            ),
            bidRepositoryProvider.overrideWithValue(_EmptyBidRepository()),
          ],
          child: const MaterialApp(home: JobsDashboardScreen()),
        ),
      );

      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Completed'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Completed'));
      await tester.pumpAndSettle();

      expect(find.text('Kakkanad'), findsOneWidget);
      expect(find.text('START'), findsNothing);
    },
  );

  testWidgets(
    'Rider tapping Earnings calls GET /api/rider/earnings/?driver_id=182 and renders backend response',
    (tester) async {
      final apiRepo = DriverApiRepositoryImpl(client: client);
      final adapter = client.dio.httpClientAdapter as _StubAvailableLoadsAdapter;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dioClientProvider.overrideWithValue(client),
            driverApiRepositoryProvider.overrideWithValue(apiRepo),
            earningsRepositoryProvider.overrideWithValue(
              ApiEarningsRepository(apiRepo),
            ),
            profileRepositoryProvider.overrideWithValue(
              _FakeFleetProfileRepository(
                role: PartnerRole.rider,
                id: '182',
              ),
            ),
            jobRepositoryProvider.overrideWithValue(_EmptyJobRepository()),
          ],
          child: const MaterialApp(home: MainShellScreen(initialTab: 0)),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      adapter.recordedRequests.clear();

      await tester.tap(find.text('Earnings'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(
        adapter.recordedRequests.any(
          (r) =>
              r.method == 'GET' &&
              r.uri.toString() ==
                  '${ApiEndpoints.baseUrl}/api/rider/earnings/?driver_id=182',
        ),
        isTrue,
      );
      expect(find.text('My Earnings'), findsOneWidget);
      expect(find.text('₹0.00'), findsWidgets);
      expect(find.text('Trip Details (0 Trips)'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 500));
    },
  );

  testWidgets(
    'Profile -> Personal Information removes Address and Bank Account while keeping identity fields',
    (tester) async {
      final apiRepo = DriverApiRepositoryImpl(client: client);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dioClientProvider.overrideWithValue(client),
            driverApiRepositoryProvider.overrideWithValue(apiRepo),
            profileRepositoryProvider.overrideWithValue(
              _FakeFleetProfileRepository(
                role: PartnerRole.rider,
                id: '182',
              ),
            ),
          ],
          child: const MaterialApp(home: ProfileScreen()),
        ),
      );

      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Personal Information'));
      await tester.tap(find.text('Personal Information'));
      await tester.pumpAndSettle();

      expect(find.text('Full Name'), findsOneWidget);
      expect(find.text('Flow Partner'), findsOneWidget);
      expect(find.text('Mobile Number'), findsOneWidget);
      expect(find.text('Email Address'), findsOneWidget);
      expect(find.text('Partner Type'), findsOneWidget);
      expect(find.text('Verification Status'), findsOneWidget);
      expect(find.text('Completed Trips'), findsOneWidget);
      expect(find.text('Address'), findsNothing);
      expect(find.text('Kakkanad, Kochi'), findsNothing);
      expect(find.text('Bank Account'), findsNothing);
      expect(find.text('Vehicle Details'), findsOneWidget);
      expect(find.text('Vehicles & Fleet'), findsNothing);
      expect(find.text('Bank Settlement Account'), findsOneWidget);
    },
  );

  testWidgets(
    'Documents screen shows Documents title, removes Add/Verified/subtitle, and lists only uploaded DL and RC Book',
    (tester) async {
      final apiRepo = DriverApiRepositoryImpl(client: client);
      final docRepo = _StubDocumentRepository([
        PartnerDocument(
          id: 'dl-1',
          partnerId: '182',
          type: DocumentType.drivingLicense,
          title: 'Driving License',
          documentNumber: 'KL07-2026-1234',
          status: DocumentStatus.verified,
          updatedAt: DateTime(2026, 12, 19),
        ),
        PartnerDocument(
          id: 'id-1',
          partnerId: '182',
          type: DocumentType.aadhaarCard,
          title: 'Identity Proof',
          documentNumber: '1234-5678-9012',
          status: DocumentStatus.verified,
          updatedAt: DateTime(2026, 12, 19),
        ),
        PartnerDocument(
          id: 'rc-1',
          partnerId: '182',
          type: DocumentType.rcBook,
          title: 'Vehicle RC Book (KL07AB1234)',
          documentNumber: 'KL07AB1234',
          status: DocumentStatus.verified,
          updatedAt: DateTime(2026, 12, 19),
        ),
        PartnerDocument(
          id: 'ins-1',
          partnerId: '182',
          type: DocumentType.insurancePolicy,
          title: 'Vehicle Insurance (KL07AB1234)',
          documentNumber: 'KL07AB1234',
          status: DocumentStatus.verified,
          updatedAt: DateTime(2026, 12, 19),
        ),
      ]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dioClientProvider.overrideWithValue(client),
            driverApiRepositoryProvider.overrideWithValue(apiRepo),
            documentRepositoryProvider.overrideWithValue(docRepo),
            profileRepositoryProvider.overrideWithValue(
              _FakeFleetProfileRepository(role: PartnerRole.rider, id: '182'),
            ),
          ],
          child: const MaterialApp(home: DocumentsDashboardScreen()),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Documents'), findsOneWidget);
      expect(find.text('Document Compliance'), findsNothing);
      expect(find.text('Required Partner Credentials'), findsNothing);
      expect(find.byIcon(Icons.add_circle_outline_rounded), findsNothing);
      expect(find.textContaining('of 4 Verified'), findsNothing);
      expect(
        find.text('All mandatory commercial permits and licenses are active.'),
        findsNothing,
      );

      expect(find.text('Driving License'), findsOneWidget);
      expect(find.text('Vehicle RC Book (KL07AB1234)'), findsOneWidget);
      expect(find.text('Identity Proof'), findsNothing);
      expect(find.text('Vehicle Insurance (KL07AB1234)'), findsNothing);

      await tester.tap(find.text('Driving License'));
      await tester.pumpAndSettle();
      expect(find.text('Document Number'), findsOneWidget);
      expect(find.text('KL07-2026-1234'), findsOneWidget);
    },
  );
}

class _StubDocumentRepository extends Fake implements DocumentRepository {
  final List<PartnerDocument> docs;
  _StubDocumentRepository(this.docs);

  @override
  Future<List<PartnerDocument>> getDocuments({
    dynamic driverId,
    bool isRider = false,
    bool isBlackbuck = false,
    bool isFleetOwner = false,
  }) async =>
      docs;
}

class _SingleHistoryJobRepository extends _EmptyJobRepository {
  final Job job;
  _SingleHistoryJobRepository(this.job);

  @override
  Future<List<Job>> getJobHistory({JobType? filterType}) async => [job];
}

class _EmptyEarningsRepository extends Fake implements EarningsRepository {
  @override
  Future<EarningsDashboardData> getEarningsDashboardData({
    required DateTime selectedMonth,
    required DateTime selectedDate,
    bool isRider = false,
    bool isPorter = false,
    bool isBlackbuck = false,
    bool isFleetOwner = false,
    dynamic driverId,
    int? userId,
  }) async =>
      const EarningsDashboardData(
        summary: EarningsSummary(
          totalGross: 0,
          netEarnings: 0,
          commissionDeducted: 0,
          bonuses: 0,
          completedTrips: 0,
          onlineHours: 0,
          todayEarnings: 0,
          weekEarnings: 0,
          monthEarnings: 0,
        ),
      );
}

class _SingleLoadTruckRepository extends Fake implements TruckRepository {
  final TruckLoad load;
  _SingleLoadTruckRepository(this.load);

  @override
  Future<List<TruckLoad>> getAvailableLoads() async => [load];
}

class _SingleAcceptedJobRepository extends _EmptyJobRepository {
  final Job job;
  _SingleAcceptedJobRepository(this.job);

  @override
  Future<List<Job>> getAcceptedJobs({bool isFleetOwner = false}) async => [job];
}

class _SingleBidRepository extends Fake implements BidRepository {
  final Bid bid;
  _SingleBidRepository(this.bid);

  @override
  Future<List<Bid>> getBids({
    BidStatus? statusFilter,
    bool isFleetOwner = false,
  }) async =>
      [bid];
}

class _MultiBidRepository extends Fake implements BidRepository {
  final List<Bid> bids;
  _MultiBidRepository(this.bids);

  @override
  Future<List<Bid>> getBids({
    BidStatus? statusFilter,
    bool isFleetOwner = false,
  }) async =>
      bids;
}
