import '../models/models.dart';
import '../models/api/api_models.dart';
import 'api/driver_api_repository.dart';

abstract class PorterRepository {
  Future<PorterJob?> getActivePorterJob();
  void setActivePorterJob(PorterJob job);
  Future<PorterJob> startNavigationToPickup();
  Future<PorterJob> updatePorterState(PorterState newState);
  Future<bool> verifyDropPin(String enteredPin);
  Future<void> cancelPorterJob(String reason);
}

class ApiPorterRepository implements PorterRepository {
  final DriverApiRepository _api;
  PorterJob? _currentJob;

  ApiPorterRepository(this._api);

  dynamic _parseId(String id) {
    final clean = id.replaceAll(RegExp(r'^[^\d]+'), '');
    return int.tryParse(clean) ?? id;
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
  void setActivePorterJob(PorterJob job) {
    _currentJob = job;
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

  @override
  Future<PorterJob> startNavigationToPickup() async {
    final job = _currentJob;
    if (job == null) {
      throw StateError('No active porter job to update');
    }

    final parsedId = _parseId(job.id);
    PorterJob updatedJob = job;

    try {
      final workflow = await _api.getParcelBookingWorkflow(parsedId);
      updatedJob = _mergeWorkflowIntoJob(
        job,
        workflow,
        targetState: PorterState.goingToPickup,
      );
    } catch (_) {}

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

    if (newState == PorterState.arrivedAtPickup ||
        newState == PorterState.goodsLoaded ||
        newState == PorterState.deliveryStarted ||
        newState == PorterState.completed) {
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
    try {
      await _api.updateBookingStatus(
        parsedId,
        'cancelled',
        forceConsoleLog: true,
      );
    } catch (_) {}
    _currentJob = job.copyWith(state: PorterState.cancelled);
  }
}
