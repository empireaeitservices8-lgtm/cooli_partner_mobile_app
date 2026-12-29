import 'dart:math' as math;
import '../models/models.dart';
import '../models/api/api_models.dart';
import 'api/driver_api_repository.dart';

abstract class PorterRepository {
  LocationPoint? get latestDriverLocation;
  Future<PorterJob?> getActivePorterJob();
  void setActivePorterJob(PorterJob job, {bool isFleet = false});
  Future<PorterJob> refreshFleetCargoDetails();
  Future<PorterJob> startNavigationToPickup();
  Future<PorterJob> updatePorterState(PorterState newState);
  Future<bool> verifyDropPin(String enteredPin);
  Future<void> cancelPorterJob(String reason);
}

class ApiPorterRepository implements PorterRepository {
  final DriverApiRepository _api;
  PorterJob? _currentJob;
  bool _isFleetMode = false;
  LocationPoint? _latestDriverLocation;

  ApiPorterRepository(this._api);

  @override
  LocationPoint? get latestDriverLocation => _latestDriverLocation;

  dynamic _parseId(String id) {
    final clean = id.replaceAll(RegExp(r'^[^\d]+'), '');
    return int.tryParse(clean) ?? id;
  }

  dynamic _parseFleetCargoId(String id) {
    final trimmed = id.trim();
    final numeric = int.tryParse(trimmed);
    if (numeric != null) return numeric;
    return trimmed;
  }

  double _haversineKm(double lat1, double lon1, double lat2, double lon2) {
    const earthRadiusKm = 6371.0;
    final dLat = (lat2 - lat1) * math.pi / 180.0;
    final dLon = (lon2 - lon1) * math.pi / 180.0;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180.0) *
            math.cos(lat2 * math.pi / 180.0) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  String _mapStateToBackendStatus(PorterState state) {
    return switch (state) {
      PorterState.available => 'pending',
      PorterState.accepted => 'accepted',
      PorterState.goingToPickup => 'driver_arriving',
      PorterState.arrivedAtPickup => 'driver_arriving',
      PorterState.goodsLoaded || PorterState.deliveryStarted => 'trip_started',
      PorterState.arrivedAtDrop => 'arrived_destination',
      PorterState.goodsDelivered || PorterState.completed => 'completed',
      PorterState.cancelled => 'cancelled',
    };
  }

  @override
  Future<PorterJob?> getActivePorterJob() async {
    if (_currentJob != null) return _currentJob;
    try {
      final bookings = await _api.getParcelBookings();
      for (final b in bookings) {
        final st = b.status.toLowerCase();
        if (st == 'accepted' ||
            st == 'driver_assigned' ||
            st == 'driver_arriving' ||
            st == 'driver_arrived' ||
            st == 'trip_started' ||
            st == 'started' ||
            st == 'active') {
          _currentJob = b.toJob().toPorterJob();
          return _currentJob;
        }
      }
    } catch (_) {}
    return _currentJob;
  }

  @override
  void setActivePorterJob(PorterJob job, {bool isFleet = false}) {
    _currentJob = job;
    _isFleetMode = isFleet;
    if (!isFleet) {
      _latestDriverLocation = null;
    }
  }

  PorterState _mapWorkflowToPorterState(
    ParcelWorkflowResponse wf,
    PorterState fallback,
  ) {
    final stage = wf.parcelStage.trim().toLowerCase();
    final status = wf.booking.status.trim().toLowerCase();
    final nextKey = wf.nextAction?.key.trim().toLowerCase() ?? '';

    if (nextKey == 'collect_payment') {
      return PorterState.arrivedAtDrop;
    }
    if (nextKey == 'completed' ||
        status == 'trip_completed' ||
        status == 'completed' ||
        status == 'delivered') {
      return PorterState.completed;
    }
    if (stage == 'delivery_handover') {
      return PorterState.arrivedAtDrop;
    }
    if (stage == 'in_transit' ||
        status == 'traveling' ||
        nextKey == 'verify_receiver_pin' ||
        nextKey == 'complete_delivery') {
      return PorterState.deliveryStarted;
    }
    if (stage == 'goods_loaded' || nextKey == 'in_transit') {
      return PorterState.goodsLoaded;
    }
    if (status == 'driver_arrived') {
      return PorterState.arrivedAtPickup;
    }
    if (stage == 'going_to_pickup' ||
        status == 'driver_arriving' ||
        nextKey == 'goods_loaded') {
      return PorterState.goingToPickup;
    }
    if (stage == 'booking_accepted' ||
        status == 'driver_assigned' ||
        nextKey == 'navigate_to_pickup') {
      return PorterState.accepted;
    }
    return fallback;
  }

  PorterJob _mergeLocationIntoJob(
    PorterJob base,
    FleetCargoLocationResponse loc, {
    bool recomputeDistance = false,
  }) {
    final pickupAddr = loc.pickupLocation.trim().isNotEmpty
        ? loc.pickupLocation.trim()
        : base.pickup.address;
    final dropAddr = loc.dropLocation.trim().isNotEmpty
        ? loc.dropLocation.trim()
        : base.dropoff.address;

    final updatedPickup = LocationPoint(
      latitude: loc.pickupLat ?? base.pickup.latitude,
      longitude: loc.pickupLng ?? base.pickup.longitude,
      title: pickupAddr.contains(',')
          ? pickupAddr.split(',').first.trim()
          : pickupAddr,
      address: pickupAddr,
      landmark: base.pickup.landmark,
    );
    final updatedDrop = LocationPoint(
      latitude: loc.dropLat ?? base.dropoff.latitude,
      longitude: loc.dropLng ?? base.dropoff.longitude,
      title:
          dropAddr.contains(',') ? dropAddr.split(',').first.trim() : dropAddr,
      address: dropAddr,
      landmark: base.dropoff.landmark,
    );

    if (loc.driverLat != null && loc.driverLng != null) {
      _latestDriverLocation = LocationPoint(
        latitude: loc.driverLat!,
        longitude: loc.driverLng!,
        title: 'Driver Live Location',
        address: 'Driver Live Location',
      );
    }

    double effectiveDist = base.distanceKm;
    if (recomputeDistance || effectiveDist <= 0) {
      final computedDist = _haversineKm(
        updatedPickup.latitude,
        updatedPickup.longitude,
        updatedDrop.latitude,
        updatedDrop.longitude,
      );
      if (computedDist > 0.1) {
        effectiveDist = double.parse(computedDist.toStringAsFixed(1));
      }
    }

    return base.copyWith(
      pickup: updatedPickup,
      dropoff: updatedDrop,
      distanceKm: effectiveDist,
      senderName:
          loc.customerName.trim().isNotEmpty && base.senderName == 'Customer'
              ? loc.customerName.trim()
              : base.senderName,
      senderPhone:
          loc.customerMobile.trim().isNotEmpty && base.senderPhone.trim().isEmpty
              ? loc.customerMobile.trim()
              : base.senderPhone,
    );
  }

  @override
  Future<PorterJob> refreshFleetCargoDetails() async {
    final job = _currentJob;
    if (job == null) {
      throw StateError('No active fleet cargo job to load');
    }
    final cargoId = _parseFleetCargoId(job.id);

    ParcelWorkflowResponse? workflow;
    FleetCargoLocationResponse? locationRes;

    await Future.wait([
      () async {
        try {
          workflow = await _api.getFleetCargoWorkflow(cargoId);
        } catch (_) {}
      }(),
      () async {
        try {
          locationRes = await _api.getFleetCargoCustomerLocation(cargoId);
        } catch (_) {}
      }(),
    ]);

    var updated = job;
    bool hasBackendDistance = false;
    if (workflow != null) {
      hasBackendDistance =
          (double.tryParse(workflow!.raw['distance']?.toString() ?? '') ?? 0) >
              0;
      final resolvedState = _mapWorkflowToPorterState(workflow!, job.state);
      updated = _mergeWorkflowIntoJob(
        updated,
        workflow!,
        targetState: resolvedState,
      );
      if (workflow!.driverLat != null && workflow!.driverLng != null) {
        _latestDriverLocation = LocationPoint(
          latitude: workflow!.driverLat!,
          longitude: workflow!.driverLng!,
          title: 'Driver Live Location',
          address: 'Driver Live Location',
        );
      }
    }

    if (locationRes != null) {
      updated = _mergeLocationIntoJob(
        updated,
        locationRes!,
        recomputeDistance: !hasBackendDistance,
      );
    }

    _currentJob = updated;
    return _currentJob!;
  }

  Future<void> _syncBackendStatus(dynamic parsedId, String backendStatus) async {
    try {
      await _api.updateBookingStatus(
        parsedId,
        backendStatus,
        forceConsoleLog: true,
      );
    } catch (_) {
      try {
        await _api.updateTripStatus(
          parsedId,
          {'status': backendStatus},
          forceConsoleLog: true,
        );
      } catch (_) {}
    }
  }

  PorterJob _mergeWorkflowIntoJob(
    PorterJob base,
    ParcelWorkflowResponse workflow, {
    required PorterState targetState,
  }) {
    final raw = workflow.raw;
    final mapped = workflow.booking
        .toJob(overrideStatus: JobStatus.accepted)
        .toPorterJob(overrideState: targetState);
    final hasDistance =
        (double.tryParse(raw['distance']?.toString() ?? '') ?? 0.0) > 0;
    final hasEstimatedTime =
        int.tryParse(raw['estimated_time']?.toString() ?? '') != null;
    final hasGoodsCategory =
        raw['goods_category']?.toString().trim().isNotEmpty == true;
    final hasGoodsWeight =
        double.tryParse(raw['goods_weight']?.toString() ?? '') != null;

    return mapped.copyWith(
      id: base.id,
      securityPin: base.securityPin,
      goodsType: hasGoodsCategory ? mapped.goodsType : base.goodsType,
      weightKg: hasGoodsWeight ? mapped.weightKg : base.weightKg,
      packageCount:
          raw['number_of_items'] != null ? mapped.packageCount : base.packageCount,
      distanceKm: hasDistance ? mapped.distanceKm : base.distanceKm,
      estimatedMinutes:
          hasEstimatedTime ? mapped.estimatedMinutes : base.estimatedMinutes,
      loadingHelpRequired: mapped.loadingHelpRequired ?? base.loadingHelpRequired,
      totalFare: mapped.totalFare > 0 ? mapped.totalFare : base.totalFare,
      netEarnings: mapped.netEarnings > 0 ? mapped.netEarnings : base.netEarnings,
      state: targetState,
    );
  }

  Future<PorterJob> _applyFleetWorkflowUpdate(
    PorterJob base,
    PorterState targetState,
    Future<ParcelWorkflowResponse> Function(dynamic cargoId) action,
  ) async {
    final cargoId = _parseFleetCargoId(base.id);
    final parsedId = _parseId(base.id);
    PorterJob updatedJob = base.copyWith(state: targetState);
    try {
      final workflow = await action(cargoId);
      updatedJob = _mergeWorkflowIntoJob(
        base,
        workflow,
        targetState: targetState,
      );
      if (workflow.driverLat != null && workflow.driverLng != null) {
        _latestDriverLocation = LocationPoint(
          latitude: workflow.driverLat!,
          longitude: workflow.driverLng!,
          title: 'Driver Live Location',
          address: 'Driver Live Location',
        );
      }
    } catch (_) {
      await _syncBackendStatus(parsedId, _mapStateToBackendStatus(targetState));
    }
    return updatedJob;
  }

  @override
  Future<PorterJob> startNavigationToPickup() async {
    final job = _currentJob;
    if (job == null) {
      throw StateError('No active porter job to update');
    }

    final parsedId = _parseId(job.id);
    PorterJob updatedJob = job;

    if (_isFleetMode) {
      final cargoId = _parseFleetCargoId(job.id);
      updatedJob = await _applyFleetWorkflowUpdate(
        job,
        PorterState.goingToPickup,
        _api.markFleetCargoGoingToPickup,
      );
      try {
        final locationRes = await _api.getFleetCargoCustomerLocation(cargoId);
        updatedJob = _mergeLocationIntoJob(updatedJob, locationRes);
      } catch (_) {}
    } else {
      try {
        final workflow = await _api.getParcelBookingWorkflow(parsedId);
        updatedJob = _mergeWorkflowIntoJob(
          job,
          workflow,
          targetState: PorterState.goingToPickup,
        );
      } catch (_) {}
    }

    _currentJob = updatedJob.copyWith(state: PorterState.goingToPickup);
    return _currentJob!;
  }

  @override
  Future<PorterJob> updatePorterState(PorterState newState) async {
    final job = _currentJob;
    if (job == null) {
      throw StateError('No active porter job to update');
    }

    final backendStatus = _mapStateToBackendStatus(newState);
    final parsedId = _parseId(job.id);
    PorterJob updatedJob = job.copyWith(state: newState);

    if (!_isFleetMode &&
        (newState == PorterState.arrivedAtPickup ||
            newState == PorterState.goodsLoaded ||
            newState == PorterState.deliveryStarted ||
            newState == PorterState.completed)) {
      try {
        final workflow = switch (newState) {
          PorterState.goodsLoaded =>
            await _api.markParcelGoodsLoaded(parsedId),
          PorterState.deliveryStarted =>
            await _api.markParcelInTransit(parsedId),
          _ => await _api.updateParcelBookingStatus(parsedId, backendStatus),
        };
        updatedJob = _mergeWorkflowIntoJob(
          job,
          workflow,
          targetState: newState,
        );
      } catch (_) {}
      _currentJob = updatedJob;
      return _currentJob!;
    }

    if (_isFleetMode &&
        (newState == PorterState.arrivedAtPickup ||
            newState == PorterState.goodsLoaded ||
            newState == PorterState.deliveryStarted ||
            newState == PorterState.arrivedAtDrop ||
            newState == PorterState.completed)) {
      final action = switch (newState) {
        PorterState.goodsLoaded => _api.markFleetCargoGoodsLoaded,
        PorterState.deliveryStarted => _api.markFleetCargoInTransit,
        PorterState.arrivedAtDrop => _api.verifyFleetCargoReceiverPin,
        PorterState.completed => _api.completeFleetCargoDelivery,
        _ => _api.markFleetCargoArrivedAtPickup,
      };
      updatedJob = await _applyFleetWorkflowUpdate(job, newState, action);
      if (newState == PorterState.deliveryStarted) {
        try {
          final locationRes = await _api.getFleetCargoCustomerLocation(
            _parseFleetCargoId(job.id),
          );
          updatedJob = _mergeLocationIntoJob(updatedJob, locationRes);
        } catch (_) {}
      }
      _currentJob = updatedJob;
      return _currentJob!;
    }

    await _syncBackendStatus(parsedId, backendStatus);

    _currentJob = updatedJob;
    return _currentJob!;
  }

  @override
  Future<bool> verifyDropPin(String enteredPin) async {
    final job = _currentJob;
    if (job == null) return false;
    final parsedId = _parseId(job.id);
    final trimmedPin = enteredPin.trim();
    if (trimmedPin.isEmpty) return false;

    try {
      final workflow =
          await _api.verifyParcelReceiverPin(parsedId, trimmedPin);
      final statusLower = workflow.booking.status.toLowerCase();
      final isVerified = workflow.verified ||
          workflow.receiverPinVerified ||
          statusLower == 'trip_completed' ||
          statusLower == 'completed' ||
          statusLower == 'delivered';
      if (!isVerified) {
        return false;
      }
      _currentJob = _mergeWorkflowIntoJob(
        job,
        workflow,
        targetState: PorterState.completed,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> cancelPorterJob(String reason) async {
    final job = _currentJob;
    if (job == null) return;
    final parsedId = _parseId(job.id);
    if (!_isFleetMode) {
      await _api.cancelGoodsBooking(parsedId, reason: reason);
    } else {
      try {
        await _api.updateBookingStatus(
          parsedId,
          'cancelled',
          forceConsoleLog: true,
        );
      } catch (_) {}
    }
    _currentJob = job.copyWith(state: PorterState.cancelled);
  }
}
