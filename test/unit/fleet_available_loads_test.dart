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
import 'package:cooli_partner/features/jobs/screens/jobs_dashboard_screen.dart';
import 'package:cooli_partner/features/truck/screens/bid_submitted_success_screen.dart';
import 'package:cooli_partner/features/truck/screens/truck_bid_screen.dart';
import 'package:cooli_partner/features/truck/screens/truck_bids_history_screen.dart';
import 'package:cooli_partner/models/api/api_models.dart';
import 'package:cooli_partner/models/models.dart';
import 'package:cooli_partner/providers/providers.dart';
import 'package:cooli_partner/repositories/api/driver_api_repository.dart';
import 'package:cooli_partner/repositories/repositories.dart';

class _StubAvailableLoadsAdapter implements HttpClientAdapter {
  RequestOptions? lastOptions;
  final List<RequestOptions> recordedRequests = [];
  Map<String, dynamic>? bidDetails72Override;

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
  bool? lastSetOnlineValue;

  _FakeFleetProfileRepository({this.role = PartnerRole.fleetOwner});

  Partner get _partner => Partner(
        id: '112',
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
      expect(find.text('Truck Type'), findsNothing);
      expect(find.text('Material'), findsWidgets);
      expect(find.text('Load ID'), findsWidgets);
      expect(find.text('Expected Fare'), findsWidgets);
      expect(find.text('LOAD-2026-074'), findsOneWidget);
      expect(find.text('Open Body 10-20T'), findsNothing);
      expect(find.text('₹18500'), findsWidgets);
      expect(find.text('BID'), findsWidgets);
      expect(find.text('ACCEPT'), findsWidgets);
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
      expect(find.text('Truck Type'), findsNothing);
      expect(find.text('Open Body 10-20T'), findsNothing);
      expect(find.text('Material'), findsWidgets);
      expect(find.text('LOAD-2026-074'), findsOneWidget);
      expect(find.text('₹18500'), findsWidgets);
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
    'Fleet Bookings -> Accepted includes DETAILS button that calls GET /api/fleet/bids/72/ while BlackBuck omits it',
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
      expect(find.text('DETAILS'), findsNothing);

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
    'Fleet Bookings -> Available ACCEPT calls POST /api/fleet/bids/72/accept/',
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
            builder: (_, __) => const JobsDashboardScreen(),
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
