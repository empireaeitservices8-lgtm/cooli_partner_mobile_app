import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import 'app_providers.dart';
import 'job_provider.dart';

class PorterStateWrapper {
  final PorterJob? job;
  final LocationPoint? backendDriverLocation;
  final bool isFleet;
  final bool isLoading;
  final String? error;

  const PorterStateWrapper({
    this.job,
    this.backendDriverLocation,
    this.isFleet = false,
    this.isLoading = false,
    this.error,
  });

  PorterStateWrapper copyWith({
    PorterJob? job,
    bool clearJob = false,
    LocationPoint? backendDriverLocation,
    bool? isFleet,
    bool? isLoading,
    String? error,
  }) {
    return PorterStateWrapper(
      job: clearJob ? null : (job ?? this.job),
      backendDriverLocation:
          backendDriverLocation ?? this.backendDriverLocation,
      isFleet: isFleet ?? this.isFleet,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class PorterNotifier extends StateNotifier<PorterStateWrapper> {
  final Ref ref;

  PorterNotifier(this.ref) : super(const PorterStateWrapper()) {
    _syncFromJobsState(ref.read(jobsNotifierProvider));
    ref.listen<JobsState>(jobsNotifierProvider, (prev, next) {
      _syncFromJobsState(next);
    });
  }

  void _syncFromJobsState(JobsState jobsState) {
    if (state.isFleet) return;
    final current = state.job;

    final acceptedPorter = jobsState.acceptedJobs
        .where((j) => j.type == JobType.porter)
        .firstOrNull;

    if (acceptedPorter != null &&
        (current == null || current.id == acceptedPorter.id)) {
      final keepState = (current != null && current.id == acceptedPorter.id)
          ? current.state
          : PorterState.accepted;
      setPorterFromJob(acceptedPorter, overrideState: keepState);
    } else if (jobsState.hasLoadedFromBackend &&
        acceptedPorter == null &&
        current != null &&
        current.state != PorterState.cancelled &&
        current.state.index < PorterState.goodsDelivered.index) {
      state = const PorterStateWrapper();
    }
  }

  void clearJob() {
    state = const PorterStateWrapper();
  }

  void notifyRemoteCancelled() {
    final current = state.job;
    if (current == null ||
        current.state == PorterState.cancelled ||
        current.state == PorterState.completed ||
        current.state == PorterState.goodsDelivered) {
      return;
    }
    ref.read(jobsNotifierProvider.notifier).clearLocallyAccepted(current.id);
    unawaited(ref.read(jobsNotifierProvider.notifier).loadJobs());
    state = state.copyWith(
      job: current.copyWith(state: PorterState.cancelled),
      isLoading: false,
      error: null,
    );
  }

  void setPorterFromJob(
    Job bookingJob, {
    PorterState? overrideState,
    bool isFleet = false,
  }) {
    final mapped = bookingJob.toPorterJob(overrideState: overrideState);
    ref
        .read(porterRepositoryProvider)
        .setActivePorterJob(mapped, isFleet: isFleet);
    state = state.copyWith(
      job: mapped,
      isFleet: isFleet,
      isLoading: false,
      error: null,
    );
  }

  Future<void> _applyJobUpdate(
    Future<PorterJob> Function() updater,
  ) async {
    final current = state.job;
    if (current == null) return;

    state = state.copyWith(isLoading: true);
    final repo = ref.read(porterRepositoryProvider);
    repo.setActivePorterJob(current, isFleet: state.isFleet);
    final updated = await updater();
    state = state.copyWith(
      job: updated,
      backendDriverLocation: repo.latestDriverLocation,
      isLoading: false,
    );
  }

  Future<void> loadFleetCargoDetails() async {
    final current = state.job;
    if (current == null || !state.isFleet) return;

    state = state.copyWith(isLoading: true, error: null);
    try {
      final repo = ref.read(porterRepositoryProvider);
      repo.setActivePorterJob(current, isFleet: true);
      final updated = await repo.refreshFleetCargoDetails();
      state = state.copyWith(
        job: updated,
        backendDriverLocation: repo.latestDriverLocation,
        isLoading: false,
        error: null,
      );
    } catch (_) {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> navigateToPickup() {
    return _applyJobUpdate(
      () => ref.read(porterRepositoryProvider).startNavigationToPickup(),
    );
  }

  Future<void> advanceToNextState() async {
    final current = state.job;
    if (current == null) return;

    PorterState next;
    switch (current.state) {
      case PorterState.available:
        next = PorterState.accepted;
        break;
      case PorterState.accepted:
        next = PorterState.goingToPickup;
        break;
      case PorterState.goingToPickup:
        next = PorterState.arrivedAtPickup;
        break;
      case PorterState.arrivedAtPickup:
        next = PorterState.goodsLoaded;
        break;
      case PorterState.goodsLoaded:
        next = PorterState.deliveryStarted;
        break;
      case PorterState.deliveryStarted:
        next = PorterState.arrivedAtDrop;
        break;
      case PorterState.arrivedAtDrop:
        next = PorterState.goodsDelivered;
        break;
      case PorterState.goodsDelivered:
        next = PorterState.completed;
        break;
      case PorterState.completed:
      case PorterState.cancelled:
        return;
    }

    await _applyJobUpdate(
      () => ref.read(porterRepositoryProvider).updatePorterState(next),
    );
  }

  Future<void> completeDelivery() async {
    await _applyJobUpdate(
      () => ref
          .read(porterRepositoryProvider)
          .updatePorterState(PorterState.completed),
    );
    final completedJob = state.job;
    if (completedJob != null) {
      ref
          .read(jobsNotifierProvider.notifier)
          .clearLocallyAccepted(completedJob.id);
      unawaited(ref.read(jobsNotifierProvider.notifier).loadJobs());
    }
  }

  Future<bool> cancelDelivery({String reason = 'Cancelled by driver'}) async {
    final current = state.job;
    if (current == null) return false;
    state = state.copyWith(isLoading: true, error: null);
    try {
      ref
          .read(porterRepositoryProvider)
          .setActivePorterJob(current, isFleet: state.isFleet);
      await ref.read(porterRepositoryProvider).cancelPorterJob(reason);
      ref.read(jobsNotifierProvider.notifier).clearLocallyAccepted(current.id);
      unawaited(ref.read(jobsNotifierProvider.notifier).loadJobs());
      state = state.copyWith(
        job: current.copyWith(state: PorterState.cancelled),
        isLoading: false,
        error: null,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Could not cancel delivery: $e',
      );
      return false;
    }
  }

  Future<bool> verifyDropPin(String pin) async {
    state = state.copyWith(isLoading: true, error: null);
    if (state.job != null) {
      ref
          .read(porterRepositoryProvider)
          .setActivePorterJob(state.job!, isFleet: state.isFleet);
    }
    final success = await ref.read(porterRepositoryProvider).verifyDropPin(pin);
    if (success) {
      final updated =
          await ref.read(porterRepositoryProvider).getActivePorterJob();
      final completedJob = updated ?? state.job;
      if (completedJob != null) {
        ref.read(jobsNotifierProvider.notifier).clearLocallyAccepted(completedJob.id);
        unawaited(ref.read(jobsNotifierProvider.notifier).loadJobs());
      }
      state = state.copyWith(job: completedJob, isLoading: false);
      return true;
    } else {
      state = state.copyWith(
          isLoading: false, error: 'Incorrect Drop PIN. Please verify and try again.');
      return false;
    }
  }

  void resetJob() {
    final current = state.job;
    if (current != null) {
      final reset = current.copyWith(state: PorterState.accepted);
      ref
          .read(porterRepositoryProvider)
          .setActivePorterJob(reset, isFleet: state.isFleet);
      state = PorterStateWrapper(job: reset, isFleet: state.isFleet);
    } else {
      state = const PorterStateWrapper();
    }
  }
}

final porterNotifierProvider =
    StateNotifierProvider<PorterNotifier, PorterStateWrapper>((ref) {
  return PorterNotifier(ref);
});
