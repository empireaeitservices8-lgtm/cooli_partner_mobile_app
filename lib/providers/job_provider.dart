import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../models/api/api_models.dart';
import 'app_providers.dart';
import 'partner_provider.dart';
import 'porter_provider.dart';
import 'ride_provider.dart';

class JobsState {
  final List<Job> availableJobs;
  final List<Job> acceptedJobs;
  final List<Job> historyJobs;
  final Job? incomingRequest;
  final JobType? selectedFilter;
  final AcceptBookingResponse? lastAcceptResponse;
  final bool isLoading;
  final String? error;

  const JobsState({
    this.availableJobs = const [],
    this.acceptedJobs = const [],
    this.historyJobs = const [],
    this.incomingRequest,
    this.selectedFilter,
    this.lastAcceptResponse,
    this.isLoading = false,
    this.error,
  });

  JobsState copyWith({
    List<Job>? availableJobs,
    List<Job>? acceptedJobs,
    List<Job>? historyJobs,
    Job? incomingRequest,
    bool clearIncoming = false,
    JobType? selectedFilter,
    bool clearFilter = false,
    AcceptBookingResponse? lastAcceptResponse,
    bool clearLastAcceptResponse = false,
    bool? isLoading,
    String? error,
  }) {
    return JobsState(
      availableJobs: availableJobs ?? this.availableJobs,
      acceptedJobs: acceptedJobs ?? this.acceptedJobs,
      historyJobs: historyJobs ?? this.historyJobs,
      incomingRequest:
          clearIncoming ? null : (incomingRequest ?? this.incomingRequest),
      selectedFilter:
          clearFilter ? null : (selectedFilter ?? this.selectedFilter),
      lastAcceptResponse: clearLastAcceptResponse
          ? null
          : (lastAcceptResponse ?? this.lastAcceptResponse),
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class JobsNotifier extends StateNotifier<JobsState> {
  final Ref ref;
  final Map<String, Job> _locallyAccepted = {};

  JobsNotifier(this.ref) : super(const JobsState()) {
    loadJobs();
  }

  Future<void> loadJobs() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final jobRepo = ref.read(jobRepositoryProvider);
      final partner = ref.read(partnerNotifierProvider).partner;
      final isOfflineRestricted =
          !partner.isOnline && partner.role != PartnerRole.fleetOwner;

      // Strict role isolation: lock filter to partner's associatedJobType (truck for truckDriver and fleetOwner)
      final effectiveFilter = partner.role.associatedJobType;

      // Do not allow or fetch incoming ride/job requests while driver is offline
      final available = isOfflineRestricted
          ? <Job>[]
          : await jobRepo.getAvailableJobs(filterType: effectiveFilter);
      final accepted = await jobRepo.getAcceptedJobs(
        isFleetOwner: partner.role == PartnerRole.fleetOwner,
      );
      final history = await jobRepo.getJobHistory(filterType: effectiveFilter);

      final filteredAvailable =
          available.where((j) => !_locallyAccepted.containsKey(j.id)).toList();

      final mergedAccepted = <Job>[...accepted];
      for (final localJob in _locallyAccepted.values) {
        if (!mergedAccepted.any((j) => j.id == localJob.id)) {
          mergedAccepted.insert(0, localJob);
        }
      }

      state = state.copyWith(
        availableJobs: filteredAvailable,
        acceptedJobs: mergedAccepted,
        historyJobs: history,
        clearIncoming: isOfflineRestricted,
        isLoading: false,
        error: null,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load jobs from API: $e',
      );
    }
  }

  void setFilter(JobType? filter) {
    if (filter == state.selectedFilter) {
      state = state.copyWith(clearFilter: true);
    } else {
      state = state.copyWith(selectedFilter: filter);
    }
    loadJobs();
  }

  void triggerIncomingJob(Job job) {
    final partner = ref.read(partnerNotifierProvider).partner;
    if (!partner.isOnline && partner.role != PartnerRole.fleetOwner) return;
    state = state.copyWith(incomingRequest: job);
  }

  void dismissIncomingJob() {
    state = state.copyWith(clearIncoming: true);
  }

  void clearLocallyAccepted(String jobId) {
    _locallyAccepted.remove(jobId);
  }

  Future<bool> acceptJob(String jobId, {Job? fallbackJob}) async {
    final partner = ref.read(partnerNotifierProvider).partner;
    state = state.copyWith(clearLastAcceptResponse: true);
    final targetJob = state.availableJobs
            .where((j) => j.id == jobId)
            .firstOrNull ??
        (state.incomingRequest?.id == jobId ? state.incomingRequest : null) ??
        fallbackJob;

    if (!partner.isOnline &&
        partner.role != PartnerRole.fleetOwner &&
        targetJob?.type != JobType.truck) {
      return false;
    }

    if (targetJob != null) {
      final accepted = targetJob.copyWith(
        status: JobStatus.accepted,
        acceptedAt: DateTime.now(),
      );
      _locallyAccepted[jobId] = accepted;

      if (accepted.type == JobType.ride) {
        ref
            .read(rideNotifierProvider.notifier)
            .setRideFromJob(accepted, overrideState: RideState.accepted);
      } else if (accepted.type == JobType.porter) {
        ref
            .read(porterNotifierProvider.notifier)
            .setPorterFromJob(accepted, overrideState: PorterState.accepted);
      }
    }

    final acceptRes = await ref
        .read(jobRepositoryProvider)
        .acceptJobWithResponse(jobId, jobType: targetJob?.type);
    final success = acceptRes != null &&
        (acceptRes.isAccepted || acceptRes.bookingId != null);
    if (acceptRes != null) {
      final resolvedBookingJob = acceptRes.booking?.toJob(
        overrideStatus: JobStatus.accepted,
      );
      if (resolvedBookingJob != null) {
        final enrichedJob = resolvedBookingJob.copyWith(
          acceptedAt: DateTime.now(),
        );
        _locallyAccepted[jobId] = enrichedJob;
        if (enrichedJob.type == JobType.porter) {
          ref
              .read(porterNotifierProvider.notifier)
              .setPorterFromJob(enrichedJob, overrideState: PorterState.accepted);
        } else if (enrichedJob.type == JobType.ride) {
          ref
              .read(rideNotifierProvider.notifier)
              .setRideFromJob(enrichedJob, overrideState: RideState.accepted);
        }
      }
      state = state.copyWith(lastAcceptResponse: acceptRes);
    }
    dismissIncomingJob();
    await loadJobs();
    return success || targetJob != null;
  }

  Future<bool> declineJob(String jobId) async {
    final success = await ref.read(jobRepositoryProvider).declineJob(jobId);
    dismissIncomingJob();
    await loadJobs();
    return success;
  }
}

final jobsNotifierProvider =
    StateNotifierProvider<JobsNotifier, JobsState>((ref) {
  return JobsNotifier(ref);
});
