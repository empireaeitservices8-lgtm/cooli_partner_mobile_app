import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/network/api_exceptions.dart';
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
  final Set<String> cancelledBookingIds;
  final bool lastAcceptWasCancelled;
  final bool hasLoadedFromBackend;
  final bool isLoading;
  final String? error;

  const JobsState({
    this.availableJobs = const [],
    this.acceptedJobs = const [],
    this.historyJobs = const [],
    this.incomingRequest,
    this.selectedFilter,
    this.lastAcceptResponse,
    this.cancelledBookingIds = const {},
    this.lastAcceptWasCancelled = false,
    this.hasLoadedFromBackend = false,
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
    Set<String>? cancelledBookingIds,
    bool? lastAcceptWasCancelled,
    bool? hasLoadedFromBackend,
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
      cancelledBookingIds: cancelledBookingIds ?? this.cancelledBookingIds,
      lastAcceptWasCancelled:
          lastAcceptWasCancelled ?? this.lastAcceptWasCancelled,
      hasLoadedFromBackend: hasLoadedFromBackend ?? this.hasLoadedFromBackend,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class JobsNotifier extends StateNotifier<JobsState> {
  final Ref ref;
  final Map<String, Job> _locallyAccepted = {};
  final Set<String> _finishedBookingIds = {};
  final Set<String> _driverCancelledIds = {};
  bool _isPollingAvailable = false;
  bool _isLoadingJobs = false;

  JobsNotifier(this.ref) : super(const JobsState());

  Future<void> loadJobs() async {
    if (_isLoadingJobs) return;
    _isLoadingJobs = true;
    state = state.copyWith(isLoading: true, error: null);
    try {
      final jobRepo = ref.read(jobRepositoryProvider);
      final partner = ref.read(partnerNotifierProvider).partner;
      final isOfflineRestricted =
          !partner.isOnline && partner.role != PartnerRole.fleetOwner;

      // Strict role isolation: lock filter to partner's associatedJobType (truck for truckDriver and fleetOwner)
      final effectiveFilter = partner.role.associatedJobType;

      // Do not allow or fetch incoming ride/job requests while driver is offline
      final results = await Future.wait<List<Job>>([
        isOfflineRestricted
            ? Future.value(<Job>[])
            : jobRepo.getAvailableJobs(filterType: effectiveFilter),
        jobRepo.getAcceptedJobs(
          isFleetOwner: partner.role == PartnerRole.fleetOwner,
          currentDriverId: partner.id,
          filterType: effectiveFilter,
        ),
        jobRepo.getJobHistory(filterType: effectiveFilter),
      ]);
      final available = results[0];
      final accepted = results[1];
      final history = results[2];

      final cancelledIds = <String>{
        ...jobRepo.lastCancelledBookingIds,
        ..._driverCancelledIds,
      };
      final filteredAvailable = available
          .where((j) =>
              !_locallyAccepted.containsKey(j.id) &&
              !j.matchesBookingIds(cancelledIds))
          .toList();

      final historyIds = history.expand((h) => h.allBookingIds).toSet();
      final mergedAccepted = <Job>[
        for (final j in accepted)
          if (!j.matchesBookingIds(_finishedBookingIds) &&
              !j.matchesBookingIds(historyIds))
            j,
      ];
      for (final localJob in _locallyAccepted.values) {
        if (!localJob.matchesBookingIds(_finishedBookingIds) &&
            !localJob.matchesBookingIds(historyIds) &&
            !mergedAccepted.any((j) => j.id == localJob.id)) {
          mergedAccepted.insert(0, localJob);
        }
      }
      for (final acc in mergedAccepted) {
        cancelledIds.removeAll(acc.allBookingIds);
      }

      final incomingStillAvailable = state.incomingRequest != null &&
          !state.incomingRequest!.matchesBookingIds(cancelledIds) &&
          filteredAvailable.any(
            (j) => j.matchesBookingIds(state.incomingRequest!.allBookingIds),
          );

      state = state.copyWith(
        availableJobs: filteredAvailable,
        acceptedJobs: mergedAccepted,
        historyJobs: history,
        cancelledBookingIds: cancelledIds,
        hasLoadedFromBackend: true,
        clearIncoming: isOfflineRestricted ||
            (state.incomingRequest != null && !incomingStillAvailable),
        isLoading: false,
        error: null,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load jobs from API: $e',
      );
    } finally {
      _isLoadingJobs = false;
    }
  }

  /// Lightweight background poll: calls only the single endpoint matching the
  /// driver's role without reloading profile, trips, or history.
  Future<void> pollAvailableJobsOnly() async {
    if (_isPollingAvailable) return;
    _isPollingAvailable = true;
    try {
      final partner = ref.read(partnerNotifierProvider).partner;
      if (partner.role == PartnerRole.fleetOwner ||
          !partner.isOnline ||
          partner.status != PartnerStatus.active) {
        return;
      }

      final api = ref.read(driverApiRepositoryProvider);
      final effectiveFilter = partner.role.associatedJobType;
      final Set<String> cancelledIds = {..._driverCancelledIds};
      final List<Job> filteredAvailable = [];

      if (effectiveFilter == JobType.truck) {
        final loads = await api.getTruckBookings();
        for (final b in loads) {
          final st = b.status.toLowerCase().trim();
          if (st.contains('cancel') ||
              st == 'completed' ||
              st == 'trip_completed' ||
              st == 'expired') {
            continue;
          }
          final job = b.toJob(overrideStatus: JobStatus.available);
          if (!_locallyAccepted.containsKey(job.id) &&
              !jMatchesCancelled(job, cancelledIds)) {
            filteredAvailable.add(job);
          }
        }
      } else {
        final poll = await api.getPendingBookingsPollResult(
          singleEndpointOnly: true,
        );
        for (final id in poll.cancelledBookingIds) {
          cancelledIds.add(id);
          final digits = id.replaceAll(RegExp(r'^[^\d]+'), '');
          if (digits.isNotEmpty) cancelledIds.add(digits);
        }
        for (final b in poll.pendingRequests) {
          final st = b.status.toLowerCase().trim();
          final rawDriver = b.raw?['driver'] ?? b.raw?['driver_id'];
          final hasAssignedDriver = rawDriver != null &&
              rawDriver.toString().trim().isNotEmpty &&
              rawDriver.toString().trim().toLowerCase() != 'null';
          if (hasAssignedDriver) continue;
          if (st.isNotEmpty &&
              st != 'pending' &&
              st != 'requested' &&
              st != 'searching' &&
              st != 'drivers_notified') {
            continue;
          }
          final job = b.toJob(overrideStatus: JobStatus.available);
          if (job.type == effectiveFilter &&
              !_locallyAccepted.containsKey(job.id) &&
              !jMatchesCancelled(job, cancelledIds)) {
            filteredAvailable.add(job);
          }
        }
      }

      for (final acc in state.acceptedJobs) {
        cancelledIds.removeAll(acc.allBookingIds);
      }

      final incomingStillAvailable = state.incomingRequest != null &&
          !state.incomingRequest!.matchesBookingIds(cancelledIds) &&
          filteredAvailable.any(
            (j) => j.matchesBookingIds(state.incomingRequest!.allBookingIds),
          );

      state = state.copyWith(
        availableJobs: filteredAvailable,
        cancelledBookingIds: cancelledIds,
        clearIncoming:
            state.incomingRequest != null && !incomingStillAvailable,
      );
    } catch (_) {
    } finally {
      _isPollingAvailable = false;
    }
  }

  static bool jMatchesCancelled(Job job, Set<String> cancelledIds) =>
      cancelledIds.isNotEmpty && job.matchesBookingIds(cancelledIds);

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
    if (partner.role == PartnerRole.fleetOwner || !partner.isOnline) return;
    state = state.copyWith(incomingRequest: job);
  }

  void removeJobByIds(Iterable<String> candidateIds) {
    final normalized = <String>{};
    for (final raw in candidateIds) {
      final clean = raw.trim();
      if (clean.isEmpty) continue;
      normalized.add(clean);
      final digits = clean.replaceAll(RegExp(r'^[^\d]+'), '');
      if (digits.isNotEmpty) normalized.add(digits);
    }
    if (normalized.isEmpty) return;

    _locallyAccepted.removeWhere(
      (key, job) => normalized.contains(key) || job.matchesBookingIds(normalized),
    );
    final updatedAvailable = state.availableJobs
        .where((j) => !j.matchesBookingIds(normalized))
        .toList();
    final updatedAccepted = state.acceptedJobs
        .where((j) => !j.matchesBookingIds(normalized))
        .toList();
    final shouldClearIncoming = state.incomingRequest != null &&
        state.incomingRequest!.matchesBookingIds(normalized);
    state = state.copyWith(
      availableJobs: updatedAvailable,
      acceptedJobs: updatedAccepted,
      cancelledBookingIds: {...state.cancelledBookingIds, ...normalized},
      clearIncoming: shouldClearIncoming,
    );
  }

  void dismissIncomingJob() {
    state = state.copyWith(clearIncoming: true);
  }

  void clearAllJobs() {
    _locallyAccepted.clear();
    _finishedBookingIds.clear();
    _driverCancelledIds.clear();
    state = const JobsState();
  }

  void markDriverCancelled(String jobId) {
    final clean = jobId.trim();
    if (clean.isEmpty) return;
    _driverCancelledIds.add(clean);
    final digits = clean.replaceAll(RegExp(r'^[^\d]+'), '');
    if (digits.isNotEmpty) _driverCancelledIds.add(digits);
    clearLocallyAccepted(jobId);
  }

  void unblockBookingIds(Iterable<String> candidateIds) {
    final normalized = <String>{};
    for (final raw in candidateIds) {
      final clean = raw.trim();
      if (clean.isEmpty) continue;
      normalized.add(clean);
      final digits = clean.replaceAll(RegExp(r'^[^\d]+'), '');
      if (digits.isNotEmpty) normalized.add(digits);
    }
    normalized.removeAll(_driverCancelledIds);
    if (normalized.isEmpty) return;
    _finishedBookingIds.removeAll(normalized);
    final updatedCancelled = state.cancelledBookingIds
        .where((id) => !normalized.contains(id))
        .toSet();
    if (updatedCancelled.length != state.cancelledBookingIds.length) {
      state = state.copyWith(cancelledBookingIds: updatedCancelled);
    }
  }

  void clearLocallyAccepted(String jobId) {
    final clean = jobId.trim();
    if (clean.isNotEmpty) {
      _finishedBookingIds.add(clean);
      final digits = clean.replaceAll(RegExp(r'^[^\d]+'), '');
      if (digits.isNotEmpty) _finishedBookingIds.add(digits);
    }
    _locallyAccepted.remove(jobId);
    final updatedAccepted = state.acceptedJobs
        .where((j) => j.id != jobId && !j.matchesBookingIds(_finishedBookingIds))
        .toList();
    if (updatedAccepted.length != state.acceptedJobs.length) {
      state = state.copyWith(acceptedJobs: updatedAccepted);
    }
  }

  Future<bool> acceptJob(String jobId, {Job? fallbackJob}) async {
    final partner = ref.read(partnerNotifierProvider).partner;
    state = state.copyWith(clearLastAcceptResponse: true, error: null);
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

    try {
      final acceptRes = await ref
          .read(jobRepositoryProvider)
          .acceptJobWithResponse(jobId, jobType: targetJob?.type);
      final success = acceptRes != null &&
          (acceptRes.isAccepted || acceptRes.bookingId != null);

      if (!success) {
        _locallyAccepted.remove(jobId);
        const errMsg = 'Booking is no longer available.';
        state = state.copyWith(
          availableJobs:
              state.availableJobs.where((j) => j.id != jobId).toList(),
          clearIncoming: state.incomingRequest?.id == jobId,
          clearLastAcceptResponse: true,
          error: errMsg,
        );
        unawaited(loadJobs().then((_) {
          state = state.copyWith(error: errMsg);
        }));
        return false;
      }

      final resolvedBookingJob = acceptRes.booking?.toJob(
        overrideStatus: JobStatus.accepted,
      );
      final acceptedJob = (resolvedBookingJob ??
              targetJob?.copyWith(status: JobStatus.accepted))
          ?.copyWith(acceptedAt: DateTime.now());
      final updatedAccepted = <Job>[...state.acceptedJobs];
      if (acceptedJob != null) {
        _locallyAccepted[jobId] = acceptedJob;
        if (!updatedAccepted.any((j) => j.id == acceptedJob.id)) {
          updatedAccepted.insert(0, acceptedJob);
        }
        if (acceptedJob.type == JobType.porter) {
          ref
              .read(porterNotifierProvider.notifier)
              .setPorterFromJob(acceptedJob, overrideState: PorterState.accepted);
        } else if (acceptedJob.type == JobType.ride) {
          ref
              .read(rideNotifierProvider.notifier)
              .setRideFromJob(acceptedJob, overrideState: RideState.accepted);
        }
      }

      state = state.copyWith(
        availableJobs:
            state.availableJobs.where((j) => j.id != jobId).toList(),
        acceptedJobs: updatedAccepted,
        lastAcceptResponse: acceptRes,
        clearIncoming: true,
        error: null,
      );
      unawaited(loadJobs());
      return true;
    } on ApiException catch (e) {
      _locallyAccepted.remove(jobId);
      bool isCancelled = false;
      if (e.data is Map) {
        final dataMap = e.data as Map;
        final code = dataMap['code']?.toString().trim().toUpperCase() ?? '';
        isCancelled = code == 'BOOKING_CANCELLED' ||
            code == 'BOOKING_TIMEOUT' ||
            code == 'BOOKING_UNAVAILABLE' ||
            dataMap['is_cancelled'] == true ||
            dataMap['is_cancelled']?.toString().toLowerCase() == 'true';
      }
      final errMsg = e.message.trim().isNotEmpty
          ? e.message.trim()
          : (isCancelled
              ? 'Booking was cancelled by the customer.'
              : 'Booking is no longer available.');
      state = state.copyWith(
        availableJobs:
            state.availableJobs.where((j) => j.id != jobId).toList(),
        clearIncoming: state.incomingRequest?.id == jobId,
        clearLastAcceptResponse: true,
        lastAcceptWasCancelled: isCancelled,
        error: errMsg,
      );
      unawaited(loadJobs().then((_) {
        state = state.copyWith(
          lastAcceptWasCancelled: isCancelled,
          error: errMsg,
        );
      }));
      return false;
    } catch (_) {
      _locallyAccepted.remove(jobId);
      const errMsg = 'Could not accept booking. Please try again.';
      state = state.copyWith(
        availableJobs:
            state.availableJobs.where((j) => j.id != jobId).toList(),
        clearIncoming: state.incomingRequest?.id == jobId,
        clearLastAcceptResponse: true,
        error: errMsg,
      );
      unawaited(loadJobs().then((_) {
        state = state.copyWith(error: errMsg);
      }));
      return false;
    }
  }

  Future<bool> declineJob(String jobId) async {
    state = state.copyWith(
      availableJobs: state.availableJobs.where((j) => j.id != jobId).toList(),
      clearIncoming: state.incomingRequest?.id == jobId,
    );
    final success = await ref.read(jobRepositoryProvider).declineJob(jobId);
    unawaited(loadJobs());
    return success;
  }
}

final jobsNotifierProvider =
    StateNotifierProvider<JobsNotifier, JobsState>((ref) {
  return JobsNotifier(ref);
});
