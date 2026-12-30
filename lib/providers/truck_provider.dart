import 'dart:math' as math;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/network/api_exceptions.dart';
import '../core/network/api_logger.dart';
import '../models/models.dart';
import 'app_providers.dart';
import 'partner_provider.dart';
import 'vehicle_provider.dart';
import 'job_provider.dart';

class TruckState {
  final List<TruckLoad> loads;
  final List<Bid> bids;
  final BidStatus? bidFilter;
  final bool isLoading;
  final String? error;
  final String? lastSubmittedBidId;
  final double? lastSubmittedBidAmount;

  const TruckState({
    this.loads = const [],
    this.bids = const [],
    this.bidFilter,
    this.isLoading = false,
    this.error,
    this.lastSubmittedBidId,
    this.lastSubmittedBidAmount,
  });

  TruckState copyWith({
    List<TruckLoad>? loads,
    List<Bid>? bids,
    BidStatus? bidFilter,
    bool clearBidFilter = false,
    bool? isLoading,
    String? error,
    String? lastSubmittedBidId,
    double? lastSubmittedBidAmount,
  }) {
    return TruckState(
      loads: loads ?? this.loads,
      bids: bids ?? this.bids,
      bidFilter: clearBidFilter ? null : (bidFilter ?? this.bidFilter),
      isLoading: isLoading ?? this.isLoading,
      error: error,
      lastSubmittedBidId: lastSubmittedBidId ?? this.lastSubmittedBidId,
      lastSubmittedBidAmount:
          lastSubmittedBidAmount ?? this.lastSubmittedBidAmount,
    );
  }
}

class TruckNotifier extends StateNotifier<TruckState> {
  final Ref ref;
  int _loadRequestId = 0;
  bool _isLoadingTruckData = false;
  final Set<String> _submittedLoadIds = {};

  TruckNotifier(this.ref) : super(const TruckState()) {
    ref.listen<PartnerState>(partnerNotifierProvider, (prev, next) {
      if (prev?.partner.id != next.partner.id ||
          prev?.partner.role != next.partner.role) {
        _submittedLoadIds.clear();
        if (next.partner.role == PartnerRole.fleetOwner ||
            next.partner.role == PartnerRole.truckDriver) {
          loadTruckData();
        }
      }
    });
    final initialRole = ref.read(partnerNotifierProvider).partner.role;
    if (initialRole == PartnerRole.fleetOwner ||
        initialRole == PartnerRole.truckDriver) {
      loadTruckData();
    }
  }

  bool _bidMatchesLoad(Bid bid, TruckLoad load) {
    final loadId = load.id.trim();
    if (loadId.isNotEmpty) {
      if (bid.loadId.trim() == loadId) return true;
      if (bid.loadDetails?.id.trim() == loadId) return true;
    }
    final loadCode = load.loadCode?.trim() ?? '';
    if (loadCode.isNotEmpty) {
      if (bid.loadTitle.trim() == loadCode) return true;
      if (bid.loadDetails?.loadCode?.trim() == loadCode) return true;
    }
    return false;
  }

  bool hasBidForLoad(TruckLoad load) {
    final loadId = load.id.trim();
    if (loadId.isNotEmpty && _submittedLoadIds.contains(loadId)) {
      return true;
    }
    return state.bids.any((b) => _bidMatchesLoad(b, load));
  }

  List<TruckLoad> _excludeBidLoads(List<TruckLoad> loads, List<Bid> bids) {
    return loads.where((load) {
      final loadId = load.id.trim();
      if (loadId.isNotEmpty && _submittedLoadIds.contains(loadId)) {
        return false;
      }
      return !bids.any((b) => _bidMatchesLoad(b, load));
    }).toList();
  }

  Future<void> loadTruckData({bool forceRefresh = false}) async {
    if (_isLoadingTruckData && !forceRefresh) return;
    _isLoadingTruckData = true;
    final requestId = ++_loadRequestId;
    final partner = ref.read(partnerNotifierProvider).partner;
    if (partner.role == PartnerRole.fleetOwner) {
      ApiConsoleLogger.isFleetMode = true;
      ApiConsoleLogger.isBlackbuckMode = false;
    } else if (partner.role == PartnerRole.truckDriver) {
      ApiConsoleLogger.isFleetMode = false;
      ApiConsoleLogger.isBlackbuckMode = true;
    }
    state = state.copyWith(isLoading: true, error: null);
    try {
      final truckRepo = ref.read(truckRepositoryProvider);
      final bidRepo = ref.read(bidRepositoryProvider);
      final isFleetOwner = partner.role == PartnerRole.fleetOwner;
      final loads = await truckRepo.getAvailableLoads();
      List<Bid> bids = state.bids;
      try {
        bids = await bidRepo.getBids(
          statusFilter: state.bidFilter,
          isFleetOwner: isFleetOwner,
        );
      } catch (_) {}
      if (!mounted || requestId != _loadRequestId) return;
      final availableLoads = _excludeBidLoads(loads, bids);
      state = state.copyWith(
        loads: availableLoads,
        bids: bids,
        isLoading: false,
      );
    } catch (_) {
      if (!mounted || requestId != _loadRequestId) return;
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load truck marketplace.',
      );
    } finally {
      _isLoadingTruckData = false;
    }
  }

  Future<void> loadBids() async {
    final partner = ref.read(partnerNotifierProvider).partner;
    final isFleetOwner = partner.role == PartnerRole.fleetOwner;
    if (isFleetOwner) {
      ApiConsoleLogger.isFleetMode = true;
      ApiConsoleLogger.isBlackbuckMode = false;
    } else if (partner.role == PartnerRole.truckDriver) {
      ApiConsoleLogger.isFleetMode = false;
      ApiConsoleLogger.isBlackbuckMode = true;
    }
    state = state.copyWith(isLoading: true, error: null);
    try {
      final bidRepo = ref.read(bidRepositoryProvider);
      final bids = await bidRepo.getBids(
        statusFilter: state.bidFilter,
        isFleetOwner: isFleetOwner,
      );
      if (!mounted) return;
      state = state.copyWith(bids: bids, isLoading: false);
    } catch (_) {
      if (!mounted) return;
      state = state.copyWith(isLoading: false);
    }
  }

  void setBidFilter(BidStatus? filter) {
    if (filter == state.bidFilter) {
      state = state.copyWith(clearBidFilter: true);
    } else {
      state = state.copyWith(bidFilter: filter);
    }
    loadTruckData();
  }

  Future<bool> submitBid({
    required TruckLoad load,
    required double yourBidAmount,
    BidStatus? overrideStatus,
  }) async {
    if (hasBidForLoad(load)) {
      state = state.copyWith(
        isLoading: false,
        error: 'You have already submitted a bid for this order.',
      );
      return false;
    }
    state = state.copyWith(isLoading: true, error: null);
    try {
      final partner = ref.read(partnerNotifierProvider).partner;
      final isTruckDriver = partner.role == PartnerRole.truckDriver;
      final isFleetOwner = partner.role == PartnerRole.fleetOwner;

      final BidStatus bidStatus;
      if (overrideStatus != null) {
        bidStatus = overrideStatus;
      } else if (isTruckDriver) {
        bidStatus = BidStatus.pendingFleetApproval;
      } else {
        bidStatus = BidStatus.active;
      }

      final String driverName = partner.name.trim().isNotEmpty
          ? partner.name.trim()
          : (ref
                  .read(vehicleNotifierProvider)
                  .porterVehicleDetails
                  ?.driverName
                  ?.trim() ??
              '');
      final String driverPhone = partner.phone.trim().isNotEmpty
          ? partner.phone.trim()
          : (ref
                  .read(vehicleNotifierProvider)
                  .porterVehicleDetails
                  ?.driverMobile
                  ?.trim() ??
              '');
      var vehicleState = ref.read(vehicleNotifierProvider);
      if (isFleetOwner &&
          vehicleState.activeVehicle == null &&
          vehicleState.vehicles.isEmpty) {
        await ref.read(vehicleNotifierProvider.notifier).loadVehicles(partner);
        vehicleState = ref.read(vehicleNotifierProvider);
      }
      final activeVehicle =
          vehicleState.activeVehicle ?? vehicleState.vehicles.firstOrNull;
      final vehicleDetails = vehicleState.porterVehicleDetails;
      final rawTruckNumber =
          (activeVehicle?.registrationNumber.trim().isNotEmpty == true
                  ? activeVehicle!.registrationNumber
                  : (vehicleDetails?.vehicleNumber ?? ''))
              .trim();
      final String? vehicleNumber = rawTruckNumber.isNotEmpty
          ? (isTruckDriver
              ? rawTruckNumber.replaceAll(RegExp(r'\s+'), '')
              : rawTruckNumber)
          : null;
      final String truckType = load.vehicleRequired.trim().isNotEmpty
          ? load.vehicleRequired.trim()
          : ((vehicleDetails?.vehicleTypeDisplay?.trim().isNotEmpty == true)
              ? vehicleDetails!.vehicleTypeDisplay!.trim()
              : (activeVehicle?.typeDisplayName ?? ''));
      final int etaHours = load.distanceKm > 0
          ? math.max(1, (load.distanceKm / 40.0).ceil())
          : (isFleetOwner ? 20 : 18);
      final String? resolvedVehicleId = (() {
        final candidate = activeVehicle?.id ??
            partner.activeVehicleId ??
            vehicleDetails?.id?.toString();
        if (candidate == null ||
            candidate.trim().isEmpty ||
            candidate.startsWith('veh-')) {
          return null;
        }
        return candidate.trim();
      })();
      final String transporterName = partner.name.trim();
      final String? fleetOwnerId =
          isFleetOwner ? partner.id : activeVehicle?.fleetOwnerId;
      const String? fleetName = null;
      final String note = isTruckDriver
          ? 'Submitted by driver $driverName. Awaiting Fleet Owner confirmation.'
          : 'Direct bid placed by Fleet Owner.';

      final bid = await ref.read(bidRepositoryProvider).submitBid(
            loadId: load.id,
            loadTitle: '${load.material} (${load.weightDescription})',
            routeSummary: '${load.pickup.title.split(',').first} → ${load.destination.title.split(',').first} (${load.distanceKm} km)',
            customerOfferedPrice: load.customerOfferedPrice,
            yourBidAmount: yourBidAmount,
            driverName: driverName,
            driverPhone: driverPhone,
            vehicleNumber: vehicleNumber,
            truckType: truckType,
            etaHours: etaHours,
            vehicleId: resolvedVehicleId,
            transporterName: transporterName,
            useLoadBidEndpoint: isTruckDriver,
            useFleetLoadBidEndpoint: isFleetOwner,
            fleetOwnerId: fleetOwnerId,
            fleetName: fleetName,
            status: bidStatus,
            fleetApprovalNote: note,
          );
      final submittedLoadId = load.id.trim();
      if (submittedLoadId.isNotEmpty) {
        _submittedLoadIds.add(submittedLoadId);
      }
      final updatedBids = state.bids.any((b) => _bidMatchesLoad(b, load))
          ? state.bids
          : [bid, ...state.bids];
      final updatedLoads = _excludeBidLoads(state.loads, updatedBids);
      state = state.copyWith(
        loads: updatedLoads,
        bids: updatedBids,
        lastSubmittedBidId: bid.id,
        lastSubmittedBidAmount: bid.yourBidAmount,
      );
      await loadTruckData(forceRefresh: true);
      return true;
    } catch (e) {
      final msg = e is ApiException ? e.message : 'Could not submit bid.';
      state = state.copyWith(isLoading: false, error: msg);
      return false;
    }
  }

  Future<({bool success, String? message})> acceptLoad(TruckLoad load) async {
    final partner = ref.read(partnerNotifierProvider).partner;
    if (partner.role == PartnerRole.fleetOwner) {
      try {
        var vehicleState = ref.read(vehicleNotifierProvider);
        if (vehicleState.activeVehicle == null &&
            vehicleState.vehicles.isEmpty) {
          await ref.read(vehicleNotifierProvider.notifier).loadVehicles(partner);
          vehicleState = ref.read(vehicleNotifierProvider);
        }
        final activeVehicle =
            vehicleState.activeVehicle ?? vehicleState.vehicles.firstOrNull;
        final vehicleDetails = vehicleState.porterVehicleDetails;
        final String? resolvedVehicleId = (() {
          final candidate = activeVehicle?.id ??
              partner.activeVehicleId ??
              vehicleDetails?.id?.toString();
          if (candidate == null ||
              candidate.trim().isEmpty ||
              candidate.startsWith('veh-')) {
            return null;
          }
          return candidate.trim();
        })();
        final rawTruckNumber =
            (activeVehicle?.registrationNumber.trim().isNotEmpty == true
                    ? activeVehicle!.registrationNumber
                    : (vehicleDetails?.vehicleNumber ?? ''))
                .trim();
        final truckNumber = rawTruckNumber.replaceAll(RegExp(r'\s+'), '');
        final truckType = activeVehicle != null
            ? switch (activeVehicle.type) {
                VehicleType.container => 'container',
                VehicleType.heavyTruck => 'heavy_truck',
                VehicleType.tataAce => 'tata_ace',
                VehicleType.miniTruck => 'mini_truck',
                VehicleType.pickupTruck => 'pickup_truck',
                VehicleType.auto => 'auto',
                VehicleType.bike => 'bike',
                VehicleType.car => 'car',
                VehicleType.premiumCar => 'premium_car',
              }
            : (vehicleDetails?.vehicleType.trim().isNotEmpty == true
                ? vehicleDetails!.vehicleType.trim()
                : load.vehicleRequired.trim());
        final num finalFare =
            load.customerOfferedPrice == load.customerOfferedPrice.roundToDouble()
                ? load.customerOfferedPrice.toInt()
                : load.customerOfferedPrice;

        final matchingBid = state.bids.where((b) {
          if (load.bidId != null &&
              load.bidId!.isNotEmpty &&
              b.id == load.bidId) {
            return true;
          }
          if (load.loadCode != null &&
              load.loadCode!.trim().isNotEmpty &&
              b.loadTitle.trim() == load.loadCode!.trim()) {
            return true;
          }
          return b.loadId == load.id;
        }).firstOrNull;
        final targetBidId =
            (load.bidId != null && load.bidId!.trim().isNotEmpty)
                ? load.bidId!.trim()
                : (matchingBid?.id.trim().isNotEmpty == true
                    ? matchingBid!.id.trim()
                    : load.id.trim());

        final res = await ref.read(driverApiRepositoryProvider).acceptFleetBid(
              bidId: targetBidId,
              vehicleId: resolvedVehicleId,
              finalFare: finalFare,
              truckNumber: truckNumber,
              truckType: truckType,
            );
        await loadTruckData();
        return (success: true, message: res['message']?.toString());
      } catch (e) {
        final msg =
            e is ApiException ? e.message : 'Could not accept freight load.';
        state = state.copyWith(error: msg);
        return (success: false, message: msg);
      }
    }

    final ok = await ref.read(jobsNotifierProvider.notifier).acceptJob(load.id);
    await loadTruckData();
    return (success: ok, message: null);
  }

  Future<bool> approveBid(String bidId) async {
    final success = await ref.read(bidRepositoryProvider).approveBid(bidId);
    if (success) await loadTruckData();
    return success;
  }

  Future<bool> rejectBid(String bidId, {String? reason}) async {
    final success = await ref.read(bidRepositoryProvider).rejectBid(bidId, reason: reason);
    if (success) await loadTruckData();
    return success;
  }

  Future<bool> acceptCounterOffer(String bidId) async {
    final success = await ref.read(bidRepositoryProvider).acceptCounterOffer(bidId);
    if (success) await loadTruckData();
    return success;
  }

  Future<bool> rejectCounterOffer(String bidId) async {
    final success = await ref.read(bidRepositoryProvider).rejectCounterOffer(bidId);
    if (success) await loadTruckData();
    return success;
  }

  Future<bool> counterAgain(String bidId, double newBidAmount) async {
    final success = await ref.read(bidRepositoryProvider).counterAgain(bidId, newBidAmount);
    if (success) await loadTruckData();
    return success;
  }
}

final truckNotifierProvider = StateNotifierProvider<TruckNotifier, TruckState>((ref) {
  return TruckNotifier(ref);
});
