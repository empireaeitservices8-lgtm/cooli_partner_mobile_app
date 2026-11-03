import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../services/mock_data.dart';
import 'app_providers.dart';
import 'job_provider.dart';

class PorterStateWrapper {
  final PorterJob? job;
  final bool isLoading;
  final String? error;

  const PorterStateWrapper({
    this.job,
    this.isLoading = false,
    this.error,
  });

  PorterStateWrapper copyWith({
    PorterJob? job,
    bool? isLoading,
    String? error,
  }) {
    return PorterStateWrapper(
      job: job ?? this.job,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class PorterNotifier extends StateNotifier<PorterStateWrapper> {
  final Ref ref;

  PorterNotifier(this.ref)
      : super(PorterStateWrapper(job: MockData.activePorterJob)) {
    _syncFromJobsState(ref.read(jobsNotifierProvider));
    ref.listen<JobsState>(jobsNotifierProvider, (prev, next) {
      _syncFromJobsState(next);
    });
  }

  void _syncFromJobsState(JobsState jobsState) {
    final current = state.job;
    final isDefaultMock = current == null || current.id == 'porter-801';

    final acceptedPorter = jobsState.acceptedJobs
        .where((j) => j.type == JobType.porter)
        .firstOrNull;
    final availablePorter = jobsState.availableJobs
        .where((j) => j.type == JobType.porter)
        .firstOrNull;

    if (acceptedPorter != null &&
        (isDefaultMock || current.id == acceptedPorter.id)) {
      final keepState = (!isDefaultMock && current.id == acceptedPorter.id)
          ? current.state
          : PorterState.accepted;
      setPorterFromJob(acceptedPorter, overrideState: keepState);
    } else if (availablePorter != null && isDefaultMock) {
      setPorterFromJob(availablePorter, overrideState: PorterState.accepted);
    }
  }

  void setPorterFromJob(Job bookingJob, {PorterState? overrideState}) {
    final mapped = bookingJob.toPorterJob(overrideState: overrideState);
    ref.read(porterRepositoryProvider).setActivePorterJob(mapped);
    state = state.copyWith(
      job: mapped,
      isLoading: false,
      error: null,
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

    state = state.copyWith(isLoading: true);
    ref.read(porterRepositoryProvider).setActivePorterJob(current);
    final updated =
        await ref.read(porterRepositoryProvider).updatePorterState(next);
    state = state.copyWith(job: updated, isLoading: false);
  }

  Future<bool> verifyDropPin(String pin) async {
    state = state.copyWith(isLoading: true, error: null);
    if (state.job != null) {
      ref.read(porterRepositoryProvider).setActivePorterJob(state.job!);
    }
    final success = await ref.read(porterRepositoryProvider).verifyDropPin(pin);
    if (success) {
      final updated = await ref
          .read(porterRepositoryProvider)
          .updatePorterState(PorterState.completed);
      state = state.copyWith(job: updated, isLoading: false);
      return true;
    } else {
      state =
          state.copyWith(isLoading: false, error: 'Incorrect Drop PIN. Try 7392');
      return false;
    }
  }

  void resetJob() {
    final current = state.job;
    if (current != null) {
      final reset = current.copyWith(state: PorterState.accepted);
      ref.read(porterRepositoryProvider).setActivePorterJob(reset);
      state = PorterStateWrapper(job: reset);
    } else {
      ref.read(porterRepositoryProvider).setActivePorterJob(MockData.activePorterJob);
      state = PorterStateWrapper(job: MockData.activePorterJob);
    }
  }
}

final porterNotifierProvider =
    StateNotifierProvider<PorterNotifier, PorterStateWrapper>((ref) {
  return PorterNotifier(ref);
});
