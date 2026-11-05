import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cooli_partner/models/models.dart';
import 'package:cooli_partner/models/api/api_models.dart';
import 'package:cooli_partner/providers/providers.dart';
import 'package:cooli_partner/repositories/job_repository.dart';
import 'package:cooli_partner/repositories/ride_repository.dart';
import 'package:cooli_partner/repositories/porter_repository.dart';
import 'package:cooli_partner/repositories/bid_repository.dart';

void main() {
  group('COOLI PARTNER - Workflows & State Machines Tests', () {
    test('Job acceptance removes from available and moves to accepted', () async {
      final jobRepo = MockJobRepository();
      final initialJobs = await jobRepo.getAvailableJobs();
      expect(initialJobs.isNotEmpty, isTrue);

      final targetJobId = initialJobs.first.id;
      final acceptSuccess = await jobRepo.acceptJob(targetJobId);
      expect(acceptSuccess, isTrue);

      final acceptedJobs = await jobRepo.getAcceptedJobs();
      expect(acceptedJobs.any((j) => j.id == targetJobId), isTrue);

      final updatedAvailable = await jobRepo.getAvailableJobs();
      expect(updatedAvailable.any((j) => j.id == targetJobId), isFalse);
    });

    test('Ride progression state transitions execute correctly', () async {
      final rideRepo = MockRideRepository();
      var ride = await rideRepo.getActiveRide();
      expect(ride, isNotNull);

      // Verify OTP to start trip
      final otpSuccess = await rideRepo.verifyOtp('4821');
      expect(otpSuccess, isTrue);

      // Advance to destination
      ride = await rideRepo.updateRideState(RideState.arrivedAtDestination);
      expect(ride.state, RideState.arrivedAtDestination);

      // Complete trip
      ride = await rideRepo.updateRideState(RideState.completed);
      expect(ride.state, RideState.completed);
      expect(ride.endedAt, isNotNull);
    });

    test('Porter workflow PIN verification completes delivery', () async {
      final porterRepo = MockPorterRepository();
      var job = await porterRepo.getActivePorterJob();
      expect(job, isNotNull);

      // Going to pickup
      job = await porterRepo.updatePorterState(PorterState.goingToPickup);
      expect(job.state, PorterState.goingToPickup);

      // Goods loaded
      job = await porterRepo.updatePorterState(PorterState.goodsLoaded);
      expect(job.state, PorterState.goodsLoaded);

      // Verify Drop PIN
      final pinSuccess = await porterRepo.verifyDropPin('7392');
      expect(pinSuccess, isTrue);

      final completedJob = await porterRepo.getActivePorterJob();
      expect(completedJob!.state, PorterState.completed);
    });

    test('Truck bidding and counter-offer acceptance works seamlessly', () async {
      final bidRepo = MockBidRepository();

      // Submit new bid
      final newBid = await bidRepo.submitBid(
        loadId: 'load-001',
        loadTitle: 'Apples 1 Ton',
        routeSummary: 'Kochi → Thrissur',
        customerOfferedPrice: 3200.0,
        yourBidAmount: 3500.0,
      );
      expect(newBid.status, BidStatus.active);
      expect(newBid.yourBidAmount, 3500.0);

      // Accept counter offer on bid-501
      final acceptCounter = await bidRepo.acceptCounterOffer('bid-501');
      expect(acceptCounter, isTrue);

      final bids = await bidRepo.getBids(statusFilter: BidStatus.accepted);
      expect(bids.any((b) => b.id == 'bid-501'), isTrue);
    });

    test('Truck driver makes bid pending fleet owner approval, fleet owner confirms and approves', () async {
      final bidRepo = MockBidRepository();

      // 1. Truck Driver places a bid -> requires fleet owner approval
      final driverBid = await bidRepo.submitBid(
        loadId: 'load-101',
        loadTitle: 'Industrial Steel Rods (16 Ton)',
        routeSummary: 'Kochi Port → Thrissur',
        customerOfferedPrice: 18000.0,
        yourBidAmount: 20500.0,
        driverName: 'Arun Raj',
        driverPhone: '+91 94471 88301',
        vehicleNumber: 'KL 08 TR 9012',
        fleetOwnerId: 'CP50901',
        fleetName: 'K.V. Logistics',
        status: BidStatus.pendingFleetApproval,
      );

      expect(driverBid.status, BidStatus.pendingFleetApproval);
      expect(driverBid.driverName, 'Arun Raj');
      expect(driverBid.fleetOwnerId, 'CP50901');

      // 2. All bids listing for Fleet Owner contains driver's pending bid
      final pendingBids = await bidRepo.getBids(statusFilter: BidStatus.pendingFleetApproval);
      expect(pendingBids.any((b) => b.id == driverBid.id), isTrue);

      // 3. Fleet Owner confirms and approves driver's proposed bid -> status moves to active
      final approved = await bidRepo.approveBid(driverBid.id);
      expect(approved, isTrue);

      final activeBids = await bidRepo.getBids(statusFilter: BidStatus.active);
      final verifiedBid = activeBids.firstWhere((b) => b.id == driverBid.id);
      expect(verifiedBid.status, BidStatus.active);
      expect(verifiedBid.fleetApprovalNote, contains('Approved by Fleet Owner'));

      // 4. Counter offer confirmation by Fleet Owner
      final counterConfirmed = await bidRepo.acceptCounterOffer(driverBid.id);
      expect(counterConfirmed, isTrue);

      final acceptedBids = await bidRepo.getBids(statusFilter: BidStatus.accepted);
      expect(acceptedBids.any((b) => b.id == driverBid.id), isTrue);
    });

    test('Accepting Ride, Porter, and Truck jobs shows identical price in inside pages', () async {
      final container = ProviderContainer(
        overrides: [
          jobRepositoryProvider.overrideWithValue(MockJobRepository()),
        ],
      );
      addTearDown(container.dispose);

      // 1. Ride Job acceptance -> ActiveRideScreen & RideCompletedScreen price match
      final rideBooking = BookingApiModel.fromJson({
        'id': 201,
        'partner_type': 'rider',
        'pickup_location': 'Edappally, Kochi',
        'drop_location': 'Fort Kochi',
        'estimated_fare': '340.00',
        'customer_name': 'Son',
        'customer_phone': '+916282116325',
      }).toJob();

      await container
          .read(jobsNotifierProvider.notifier)
          .acceptJob(rideBooking.id, fallbackJob: rideBooking);

      final activeRide = container.read(rideNotifierProvider).ride!;
      expect(activeRide.id, equals(rideBooking.id));
      expect(
        activeRide.netEarnings.toStringAsFixed(0),
        equals(rideBooking.displayPrice.toStringAsFixed(0)),
      );

      // Advance ride state and verify price stays identical
      await container.read(rideNotifierProvider.notifier).advanceToNextState();
      expect(
        container.read(rideNotifierProvider).ride!.netEarnings.toStringAsFixed(0),
        equals(rideBooking.displayPrice.toStringAsFixed(0)),
      );

      // 2. Porter Job acceptance -> PorterDashboardScreen price match
      final porterBooking = BookingApiModel.fromJson({
        'id': 202,
        'partner_type': 'parcel_transportation',
        'pickup_location': 'MG Road, Kochi',
        'drop_location': 'Infopark, Kakkanad',
        'estimated_fare': '680.00',
        'goods_category': 'Electronics',
        'goods_weight': '85',
        'customer_name': 'John Smith',
      }).toJob();

      await container
          .read(jobsNotifierProvider.notifier)
          .acceptJob(porterBooking.id, fallbackJob: porterBooking);

      final activePorter = container.read(porterNotifierProvider).job!;
      expect(activePorter.id, equals(porterBooking.id));
      expect(
        activePorter.netEarnings.toStringAsFixed(0),
        equals(porterBooking.displayPrice.toStringAsFixed(0)),
      );

      await container.read(porterNotifierProvider.notifier).advanceToNextState();
      expect(
        container.read(porterNotifierProvider).job!.netEarnings.toStringAsFixed(0),
        equals(porterBooking.displayPrice.toStringAsFixed(0)),
      );

      // 3. Truck Job acceptance -> TruckLoadDetailsScreen price match
      final truckApiModel = BookingApiModel.fromJson({
        'id': 203,
        'partner_type': 'truck_driver',
        'pickup_location': 'Kochi',
        'drop_location': 'Calicut',
        'estimated_fare': '20000.00',
        'goods_category': 'Construction Material',
      });
      final truckJob = truckApiModel.toJob();
      final truckLoadFromJob =
          truckJob.toTruckLoad(overrideStatus: TruckLoadStatus.booked);
      final truckLoadFromApi = truckApiModel.toTruckLoad();

      expect(
        truckLoadFromJob.customerOfferedPrice.toStringAsFixed(0),
        equals(truckJob.displayPrice.toStringAsFixed(0)),
      );
      expect(
        truckLoadFromApi.customerOfferedPrice.toStringAsFixed(0),
        equals(truckJob.displayPrice.toStringAsFixed(0)),
      );
    });
  });
}
