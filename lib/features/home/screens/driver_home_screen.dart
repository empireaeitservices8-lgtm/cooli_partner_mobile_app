import 'dart:async';
import 'dart:math' as math;
import 'package:cooli_partner/core/widgets/cooli_buttons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/connectivity_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/online_status_toggle.dart';
import '../../../core/widgets/cooli_card.dart';
import '../../../core/widgets/info_rows.dart';
import '../../../core/widgets/partner_map.dart';
import '../../../core/widgets/reconnecting_banner.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../models/models.dart';
import '../../../providers/providers.dart';
import '../../../services/fcm_service.dart';

class DriverHomeScreen extends ConsumerStatefulWidget {
  final bool isActive;

  const DriverHomeScreen({
    super.key,
    this.isActive = true,
  });

  @override
  ConsumerState<DriverHomeScreen> createState() => _DriverHomeScreenState();
}

class _DriverHomeScreenState extends ConsumerState<DriverHomeScreen>
    with WidgetsBindingObserver {
  final Set<String> _dismissedRequestIds = {};
  final Set<String> _userHandledRequestIds = {};
  bool _isRequestSheetOpen = false;
  bool _isRequestDismissed = false;
  Job? _activeRequestJob;
  BuildContext? _sheetContext;
  Timer? _pollingTimer;
  Timer? _activeRequestStatusTimer;
  StreamSubscription<BookingDismissalEvent>? _fcmDismissSub;
  StreamSubscription<Set<String>>? _fcmNewBookingSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(
      FcmService.instance.initialize(ref.read(driverApiRepositoryProvider)),
    );
    _fcmDismissSub = FcmService.instance.dismissalStream.listen((event) {
      if (!mounted) return;
      final currentRide = ref.read(rideNotifierProvider).ride;
      if (currentRide != null &&
          event.isCancelled &&
          event.candidateIds.contains(currentRide.id)) {
        ref
            .read(rideNotifierProvider.notifier)
            .notifyRemoteCancelled(event.displayMessage);
      }
      ref.read(jobsNotifierProvider.notifier).removeJobByIds(event.candidateIds);
      if (_isRequestSheetOpen &&
          _activeRequestJob != null &&
          _activeRequestJob!.matchesBookingIds(event.candidateIds)) {
        _dismissOpenRequestSheet(message: event.displayMessage);
      }
    });
    _fcmNewBookingSub = FcmService.instance.newBookingStream.listen((ids) {
      if (!mounted) return;
      _dismissedRequestIds.removeWhere(
        (id) => ids.contains(id) && !_userHandledRequestIds.contains(id),
      );
      ref.read(jobsNotifierProvider.notifier).unblockBookingIds(ids);
      final partner = ref.read(partnerNotifierProvider).partner;
      if (partner.role != PartnerRole.fleetOwner &&
          partner.isOnline &&
          partner.status == PartnerStatus.active) {
        ref.read(jobsNotifierProvider.notifier).pollAvailableJobsOnly();
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await ref.read(partnerNotifierProvider.notifier).loadProfile();
      if (!mounted) return;
      await ref.read(jobsNotifierProvider.notifier).loadJobs();
      if (!mounted) return;
      final partner = ref.read(partnerNotifierProvider).partner;
      _syncPolling(
        partner.isOnline && partner.role != PartnerRole.fleetOwner,
      );
      if (!mounted) return;
      _maybeShowPendingRequestSheet();
    });
  }

  @override
  void didUpdateWidget(covariant DriverHomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isActive && widget.isActive) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref.read(partnerNotifierProvider.notifier).loadProfile();
        _maybeShowPendingRequestSheet();
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      _pollingTimer?.cancel();
      _pollingTimer = null;
      _activeRequestStatusTimer?.cancel();
      _activeRequestStatusTimer = null;
      return;
    }
    if (state == AppLifecycleState.resumed && mounted) {
      ref.read(partnerNotifierProvider.notifier).loadProfile();
      final partner = ref.read(partnerNotifierProvider).partner;
      _syncPolling(
        partner.isOnline && partner.role != PartnerRole.fleetOwner,
      );
      if (partner.role != PartnerRole.fleetOwner &&
          partner.isOnline &&
          partner.status == PartnerStatus.active) {
        ref.read(jobsNotifierProvider.notifier).pollAvailableJobsOnly();
      }
      if (_isRequestSheetOpen &&
          !_isRequestDismissed &&
          _activeRequestJob != null) {
        unawaited(_checkOpenRequestStillAvailable(_activeRequestJob!));
        _startActiveRequestStatusTimer(_activeRequestJob!);
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollingTimer?.cancel();
    _activeRequestStatusTimer?.cancel();
    _fcmDismissSub?.cancel();
    _fcmNewBookingSub?.cancel();
    super.dispose();
  }

  void _syncPolling(bool isOnline) {
    _pollingTimer?.cancel();
    _pollingTimer = null;
    final partner = ref.read(partnerNotifierProvider).partner;
    if (isOnline && partner.role != PartnerRole.fleetOwner) {
      _pollingTimer = Timer.periodic(const Duration(seconds: 7), (_) {
        if (!mounted || !widget.isActive) return;
        final currentPartner = ref.read(partnerNotifierProvider).partner;
        if (currentPartner.role != PartnerRole.fleetOwner &&
            currentPartner.isOnline &&
            currentPartner.status == PartnerStatus.active) {
          ref.read(jobsNotifierProvider.notifier).pollAvailableJobsOnly();
        }
      });
    }
  }

  void _closeRequestSheetIfOpen() {
    _activeRequestStatusTimer?.cancel();
    _activeRequestStatusTimer = null;
    if (_isRequestSheetOpen &&
        !_isRequestDismissed &&
        _sheetContext != null &&
        _sheetContext!.mounted &&
        Navigator.of(_sheetContext!).canPop()) {
      _isRequestDismissed = true;
      Navigator.of(_sheetContext!).pop();
    }
  }

  void _dismissOpenRequestSheet({String? message}) {
    if (!_isRequestSheetOpen || _isRequestDismissed) return;
    _isRequestDismissed = true;
    _activeRequestStatusTimer?.cancel();
    _activeRequestStatusTimer = null;
    if (_activeRequestJob != null) {
      _dismissedRequestIds.add(_activeRequestJob!.id);
    }
    if (_sheetContext != null &&
        _sheetContext!.mounted &&
        Navigator.of(_sheetContext!, rootNavigator: true).canPop()) {
      Navigator.of(_sheetContext!, rootNavigator: true).pop();
    }
    if (mounted && message != null && message.trim().isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message.trim()),
          backgroundColor: AppColors.textPrimary,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _openJobInsidePage(
    BuildContext context,
    Job job, {
    bool isAccepted = false,
  }) {
    final effectiveJob = isAccepted
        ? job.copyWith(
            status: JobStatus.accepted,
            acceptedAt: job.acceptedAt ?? DateTime.now(),
          )
        : job;

    if (effectiveJob.type == JobType.ride) {
      ref.read(rideNotifierProvider.notifier).setRideFromJob(
            effectiveJob,
            overrideState: isAccepted ? RideState.accepted : null,
          );
      context.push('/ride/active', extra: effectiveJob);
    } else if (effectiveJob.type == JobType.porter) {
      ref.read(porterNotifierProvider.notifier).setPorterFromJob(
            effectiveJob,
            overrideState: isAccepted ? PorterState.accepted : null,
          );
      context.push('/porter', extra: effectiveJob);
    } else {
      context.push(
        '/truck/details',
        extra: effectiveJob.toTruckLoad(
          overrideStatus: isAccepted ? TruckLoadStatus.booked : null,
        ),
      );
    }
  }

  void _maybeShowPendingRequestSheet() {
    if (!mounted || !widget.isActive || _isRequestSheetOpen) return;
    if (ModalRoute.of(context)?.isCurrent != true) return;

    final partner = ref.read(partnerNotifierProvider).partner;
    if ((partner.role != PartnerRole.rider &&
            partner.role != PartnerRole.porter) ||
        !partner.isOnline ||
        partner.status != PartnerStatus.active) {
      return;
    }

    final jobsState = ref.read(jobsNotifierProvider);
    final roleJobType = partner.role.associatedJobType;
    final pendingJob = jobsState.availableJobs.where((j) {
      final matchesRole = roleJobType == null || j.type == roleJobType;
      return matchesRole && !_dismissedRequestIds.contains(j.id);
    }).firstOrNull;

    if (pendingJob != null) {
      _showRideRequestBottomSheet(pendingJob);
    }
  }

  bool _isCheckingRequestStatus = false;

  Future<bool> _checkOpenRequestStillAvailable(Job job) async {
    if (!mounted ||
        !_isRequestSheetOpen ||
        _isRequestDismissed ||
        _isCheckingRequestStatus) {
      return false;
    }
    _isCheckingRequestStatus = true;
    try {
      final repo = ref.read(driverApiRepositoryProvider);
      final statusRes = await repo.getBookingAvailabilityStatus(
        job.id,
        isRide: job.type == JobType.ride,
        isParcel: job.type == JobType.porter,
        singleEndpointOnly: true,
      );
      if (!mounted || !_isRequestSheetOpen || _isRequestDismissed) return false;
      if (statusRes != null && statusRes.shouldDismiss) {
        ref
            .read(jobsNotifierProvider.notifier)
            .removeJobByIds(job.allBookingIds);
        _dismissOpenRequestSheet(message: statusRes.displayMessage);
        return true;
      }
      return false;
    } finally {
      _isCheckingRequestStatus = false;
    }
  }

  void _startActiveRequestStatusTimer(
    Job job, {
    VoidCallback? onDismissed,
  }) {
    _activeRequestStatusTimer?.cancel();
    _activeRequestStatusTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) async {
        if (!mounted || !_isRequestSheetOpen || _isRequestDismissed) {
          _activeRequestStatusTimer?.cancel();
          return;
        }
        final dismissed = await _checkOpenRequestStillAvailable(job);
        if (dismissed) {
          onDismissed?.call();
        }
      },
    );
  }

  Future<void> _showRideRequestBottomSheet(Job job) async {
    if (_isRequestSheetOpen || !mounted) return;
    _isRequestSheetOpen = true;
    _isRequestDismissed = false;
    _activeRequestJob = job;
    bool handledAction = false;
    bool declinedAction = false;
    int secondsRemaining = 20;
    Timer? autoCloseTimer;

    _startActiveRequestStatusTimer(
      job,
      onDismissed: () {
        autoCloseTimer?.cancel();
        handledAction = true;
      },
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        _sheetContext = sheetCtx;
        bool isSubmitting = false;

        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            autoCloseTimer ??=
                Timer.periodic(const Duration(seconds: 1), (timer) {
              if (!ctx.mounted || isSubmitting) {
                if (isSubmitting) timer.cancel();
                return;
              }
              if (secondsRemaining > 1) {
                setSheetState(() {
                  secondsRemaining--;
                });
              } else {
                timer.cancel();
                if (ctx.mounted && Navigator.of(ctx).canPop()) {
                  Navigator.of(ctx).pop();
                }
              }
            });

            return SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: AppColors.cardBorder,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            StatusBadge(
                              label: job.typeLabel,
                              type: BadgeType.info,
                              icon: job.type == JobType.porter
                                  ? Icons.inventory_2_rounded
                                  : (job.type == JobType.truck
                                      ? Icons.local_shipping_rounded
                                      : Icons.local_taxi_rounded),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.primaryBlue.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${secondsRemaining}s',
                                style: AppTextStyles.captionBold.copyWith(
                                  color: AppColors.primaryBlue,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Text(
                              '₹${job.displayPrice.toStringAsFixed(0)}',
                              style: AppTextStyles.priceLarge.copyWith(
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                color: AppColors.primaryBlue,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Earn',
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.success,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor:
                              AppColors.primaryBlue.withOpacity(0.12),
                          child: Text(
                            job.customerName.isNotEmpty
                                ? job.customerName[0].toUpperCase()
                                : 'U',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryBlue,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                job.customerName,
                                style: AppTextStyles.bodyMedium.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                job.vehicleRequired,
                                style: AppTextStyles.caption.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    RouteRow(
                      pickup: job.pickup.title.split(',').first,
                      destination: job.destination.title.split(',').first,
                      distanceText: '${job.distanceKm.toStringAsFixed(1)} km',
                      etaText: '${job.estimatedMinutes} min',
                    ),
                    if (job.packageDetails != null &&
                        job.packageDetails!.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          job.packageDetails!,
                          style: AppTextStyles.caption
                              .copyWith(color: AppColors.textPrimary),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                    if (job.type == JobType.porter) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: (job.helperRequirement != null &&
                                  job.helperRequirement!.isNotEmpty)
                              ? const Color(0xFFFFFBEB)
                              : AppColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: (job.helperRequirement != null &&
                                    job.helperRequirement!.isNotEmpty)
                                ? const Color(0xFFF59E0B)
                                : AppColors.cardBorder,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.people_alt_outlined,
                              size: 16,
                              color: (job.helperRequirement != null &&
                                      job.helperRequirement!.isNotEmpty)
                                  ? const Color(0xFFD97706)
                                  : AppColors.textSecondary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                (job.helperRequirement != null &&
                                        job.helperRequirement!.isNotEmpty)
                                    ? 'Helper Needed: ${job.helperRequirement}'
                                    : 'No Helper Required',
                                style: AppTextStyles.captionBold.copyWith(
                                  color: (job.helperRequirement != null &&
                                          job.helperRequirement!.isNotEmpty)
                                      ? const Color(0xFF92400E)
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: CooliSecondaryButton(
                            label: 'DECLINE',
                            height: 46,
                            textColor: AppColors.textSecondary,
                            isLoading: isSubmitting,
                            onPressed: isSubmitting
                                ? null
                                : () {
                                    autoCloseTimer?.cancel();
                                    handledAction = true;
                                    declinedAction = true;
                                    _userHandledRequestIds.add(job.id);
                                    _dismissedRequestIds.add(job.id);
                                    if (ctx.mounted) {
                                      Navigator.of(ctx).pop();
                                    }
                                    unawaited(
                                      ref
                                          .read(jobsNotifierProvider.notifier)
                                          .declineJob(job.id),
                                    );
                                    if (mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                              'Declined ${job.typeLabel} assignment'),
                                          duration: const Duration(seconds: 2),
                                          backgroundColor: AppColors.textPrimary,
                                        ),
                                      );
                                    }
                                  },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: CooliPrimaryButton(
                            label: 'ACCEPT',
                            height: 46,
                            icon: Icons.check_circle_outline_rounded,
                            isLoading: isSubmitting,
                            onPressed: isSubmitting
                                ? null
                                : () async {
                                    autoCloseTimer?.cancel();
                                    _activeRequestStatusTimer?.cancel();
                                    handledAction = true;
                                    _userHandledRequestIds.add(job.id);
                                    _dismissedRequestIds.add(job.id);
                                    setSheetState(() => isSubmitting = true);
                                    final success = await ref
                                        .read(jobsNotifierProvider.notifier)
                                        .acceptJob(job.id, fallbackJob: job);
                                    final jobsState =
                                        ref.read(jobsNotifierProvider);
                                    final acceptRes =
                                        jobsState.lastAcceptResponse;
                                    if (!_isRequestDismissed &&
                                        ctx.mounted &&
                                        Navigator.of(ctx).canPop()) {
                                      _isRequestDismissed = true;
                                      Navigator.of(ctx).pop();
                                    }
                                    if (!mounted) return;
                                    if (!success) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            jobsState.error ??
                                                'Booking is no longer available.',
                                          ),
                                          backgroundColor: AppColors.error,
                                        ),
                                      );
                                      return;
                                    }
                                    final acceptedJob = job.copyWith(
                                      status: JobStatus.accepted,
                                      acceptedAt: DateTime.now(),
                                    );
                                    final msg = acceptRes != null &&
                                            acceptRes.message.isNotEmpty
                                        ? acceptRes.message
                                        : 'Accepted ${job.typeLabel} (₹${job.displayPrice.toStringAsFixed(0)})!';
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(msg),
                                        backgroundColor: AppColors.success,
                                      ),
                                    );
                                    final resolvedJob = acceptRes?.booking
                                            ?.toJob(
                                                overrideStatus:
                                                    JobStatus.accepted)
                                            .copyWith(
                                                acceptedAt: DateTime.now()) ??
                                        acceptedJob;
                                    _openJobInsidePage(
                                      context,
                                      resolvedJob,
                                      isAccepted: true,
                                    );
                                  },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    autoCloseTimer?.cancel();
    _activeRequestStatusTimer?.cancel();
    _activeRequestStatusTimer = null;
    if (!handledAction) {
      _dismissedRequestIds.add(job.id);
    }
    _activeRequestJob = null;
    _sheetContext = null;
    _isRequestSheetOpen = false;
    _isRequestDismissed = false;

    if (declinedAction && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _maybeShowPendingRequestSheet();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<PartnerState>(partnerNotifierProvider, (prev, next) {
      final wasOnline = (prev?.partner.isOnline ?? false) &&
          prev?.partner.role != PartnerRole.fleetOwner;
      final nowOnline =
          next.partner.isOnline && next.partner.role != PartnerRole.fleetOwner;
      if (wasOnline != nowOnline) {
        _syncPolling(nowOnline);
        if (!nowOnline) {
          _dismissedRequestIds.clear();
          _closeRequestSheetIfOpen();
        } else {
          _dismissedRequestIds.clear();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _maybeShowPendingRequestSheet();
          });
        }
      }
    });

    ref.listen<JobsState>(jobsNotifierProvider, (prev, next) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        for (final job in next.availableJobs) {
          if (!job.matchesBookingIds(next.cancelledBookingIds) &&
              !_userHandledRequestIds.contains(job.id)) {
            _dismissedRequestIds.remove(job.id);
          }
        }
        if (_isRequestSheetOpen &&
            !_isRequestDismissed &&
            _activeRequestJob != null) {
          final isCancelled =
              _activeRequestJob!.matchesBookingIds(next.cancelledBookingIds);
          final stillAvailable = next.availableJobs.any(
            (j) => j.matchesBookingIds(_activeRequestJob!.allBookingIds),
          );
          if (isCancelled || (!next.isLoading && !stillAvailable)) {
            _dismissOpenRequestSheet(
              message: isCancelled
                  ? 'Booking was cancelled by the customer.'
                  : 'Booking is no longer available.',
            );
            return;
          }
        }
        _maybeShowPendingRequestSheet();
      });
    });

    ref.listen<bool>(connectivityProvider, (wasReconnecting, isReconnecting) {
      if (wasReconnecting == true && !isReconnecting) {
        Future(() async {
          await ref.read(partnerNotifierProvider.notifier).loadProfile();
          await ref.read(jobsNotifierProvider.notifier).loadJobs();
        });
      }
    });

    final partnerState = ref.watch(partnerNotifierProvider);
    final partner = partnerState.partner;
    final isOnline = partner.isOnline;
    final notificationState = ref.watch(notificationNotifierProvider);
    final earningsState = ref.watch(earningsNotifierProvider);
    final locationState = ref.watch(locationNotifierProvider);
    final jobsState = ref.watch(jobsNotifierProvider);
    final rideState = ref.watch(rideNotifierProvider);
    final porterState = ref.watch(porterNotifierProvider);

    final activeRide = rideState.ride;
    final isRideFinished = activeRide != null &&
        (activeRide.state == RideState.completed ||
            activeRide.state == RideState.paymentReceived ||
            activeRide.state == RideState.rated ||
            activeRide.state == RideState.cancelled);
    final hasOngoingRideState = partner.role == PartnerRole.rider &&
        activeRide != null &&
        !isRideFinished &&
        (!jobsState.hasLoadedFromBackend ||
            jobsState.acceptedJobs.any(
              (j) => j.type == JobType.ride && j.id == activeRide.id,
            ));
    final ongoingAcceptedRideJob = partner.role == PartnerRole.rider
        ? jobsState.acceptedJobs
            .where((j) =>
                j.type == JobType.ride &&
                (!isRideFinished || j.id != activeRide.id) &&
                (j.status == JobStatus.accepted ||
                    j.status == JobStatus.active))
            .firstOrNull
        : null;

    final activePorter = porterState.job;
    final isPorterFinished = activePorter != null &&
        (activePorter.state == PorterState.goodsDelivered ||
            activePorter.state == PorterState.completed ||
            activePorter.state == PorterState.cancelled);
    final hasOngoingPorterState = activePorter != null &&
        !isPorterFinished &&
        (partner.role == PartnerRole.porter ||
            (porterState.isFleet &&
                (partner.role == PartnerRole.truckDriver ||
                    partner.role == PartnerRole.fleetOwner)));
    final ongoingAcceptedPorterJob = partner.role == PartnerRole.porter
        ? jobsState.acceptedJobs
            .where((j) =>
                j.type == JobType.porter &&
                (!isPorterFinished || j.id != activePorter.id) &&
                (j.status == JobStatus.accepted ||
                    j.status == JobStatus.active))
            .firstOrNull
        : null;
    final ongoingAcceptedTruckJob = (partner.role == PartnerRole.truckDriver ||
            partner.role == PartnerRole.fleetOwner)
        ? jobsState.acceptedJobs
            .where((j) =>
                j.type == JobType.truck &&
                (!isPorterFinished || j.id != activePorter.id) &&
                j.status == JobStatus.active)
            .firstOrNull
        : null;

    final hasOngoingTrip = hasOngoingRideState ||
        ongoingAcceptedRideJob != null ||
        hasOngoingPorterState ||
        ongoingAcceptedPorterJob != null ||
        ongoingAcceptedTruckJob != null;
    final ongoingTitle = partner.role == PartnerRole.rider
        ? 'Ongoing Trip'
        : 'Active Delivery';
    final ongoingSubtitle = partner.role == PartnerRole.rider
        ? (activeRide?.dropoff.title.isNotEmpty == true
            ? '${activeRide!.pickup.title} → ${activeRide.dropoff.title}'
            : (ongoingAcceptedRideJob != null
                ? '${ongoingAcceptedRideJob.pickup.title} → ${ongoingAcceptedRideJob.destination.title}'
                : 'Tap to resume your active ride'))
        : (activePorter?.dropoff.title.isNotEmpty == true
            ? '${activePorter!.pickup.title} → ${activePorter.dropoff.title}'
            : (ongoingAcceptedPorterJob != null
                ? '${ongoingAcceptedPorterJob.pickup.title} → ${ongoingAcceptedPorterJob.destination.title}'
                : (ongoingAcceptedTruckJob != null
                    ? '${ongoingAcceptedTruckJob.pickup.title} → ${ongoingAcceptedTruckJob.destination.title}'
                    : 'Tap to resume your active delivery')));

    return AppScaffold(
      header: AppHeader(
        driverName: partner.name.split(' ').first,
        avatarUrl: partner.avatarUrl,
        rating: partner.rating,
        unreadNotifications: notificationState.unreadCount,
        onNotificationTap: () => context.push('/notifications'),
        onProfileTap: () => context.push('/profile'),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final minBodyHeight = math.max(constraints.maxHeight, 560.0);
          return RefreshIndicator(
            onRefresh: () async {
              _dismissedRequestIds.clear();
              await ref.read(partnerNotifierProvider.notifier).loadProfile();
              await ref.read(jobsNotifierProvider.notifier).loadJobs();
              await ref.read(earningsNotifierProvider.notifier).loadEarnings();
              await ref
                  .read(locationNotifierProvider.notifier)
                  .refreshLocation();
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 16),
              child: SizedBox(
                height: minBodyHeight - 16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
              const ReconnectingBanner(),

              if (hasOngoingTrip)
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16.0, vertical: 4.0),
                  child: Material(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        if (partner.role == PartnerRole.rider) {
                          if (hasOngoingRideState) {
                            context.push('/ride/active');
                          } else if (ongoingAcceptedRideJob != null) {
                            _openJobInsidePage(
                              context,
                              ongoingAcceptedRideJob,
                              isAccepted: true,
                            );
                          }
                        } else if (hasOngoingPorterState) {
                          context.push(
                            porterState.isFleet ? '/fleet/delivery' : '/porter',
                          );
                        } else if (ongoingAcceptedPorterJob != null) {
                          _openJobInsidePage(
                            context,
                            ongoingAcceptedPorterJob,
                            isAccepted: true,
                          );
                        } else if (ongoingAcceptedTruckJob != null) {
                          ref
                              .read(porterNotifierProvider.notifier)
                              .setPorterFromJob(
                                ongoingAcceptedTruckJob,
                                overrideState: PorterState.goingToPickup,
                                isFleet: true,
                              );
                          context.push(
                            '/fleet/delivery',
                            extra: ongoingAcceptedTruckJob,
                          );
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.primaryBlue.withOpacity(0.35),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.primaryBlue.withOpacity(0.12),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                partner.role == PartnerRole.rider
                                    ? Icons.local_taxi_rounded
                                    : Icons.local_shipping_rounded,
                                color: AppColors.primaryBlue,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    ongoingTitle,
                                    style: AppTextStyles.captionBold.copyWith(
                                      color: AppColors.primaryBlue,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    ongoingSubtitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.caption.copyWith(
                                      color: AppColors.textSecondary,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: AppColors.primaryBlue,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'RESUME',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

              // Online / Offline Status Toggle Banner
              if (partner.role != PartnerRole.fleetOwner)
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16.0, vertical: 6.0),
                  child: OnlineStatusToggle(
                    isOnline: isOnline,
                    onToggle: (val) async {
                      final updated = await ref
                          .read(partnerNotifierProvider.notifier)
                          .toggleOnlineStatus(isOnline: val);
                      if (updated && val && context.mounted) {
                        await ref.read(jobsNotifierProvider.notifier).loadJobs();
                      } else if (!updated && context.mounted) {
                        final errMsg =
                            ref.read(partnerNotifierProvider).error ??
                                'Could not update availability status. Please try again.';
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(errMsg),
                            backgroundColor: AppColors.error,
                          ),
                        );
                      }
                    },
                  ),
                ),

              // Today's Performance Stat Row (Today's Earnings & Trips Done)
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        title: "Today's Earnings",
                        value:
                            '₹${earningsState.summary.todayEarnings.toStringAsFixed(0)}',
                        icon: Icons.currency_rupee_rounded,
                        iconColor: AppColors.primaryBlue,
                        iconBackgroundColor: AppColors.infoLight,
                        onTap: () => context.push('/earnings'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: StatCard(
                        title: 'Trips Done',
                        value: '${earningsState.summary.completedTrips}',
                        icon: Icons.check_circle_outline_rounded,
                        iconColor: AppColors.success,
                        iconBackgroundColor: const Color(0xFFDCFCE7),
                      ),
                    ),
                  ],
                ),
              ),

              // Interactive Route & Live Driver Location Map Section
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16.0, 4.0, 16.0, 0.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SectionHeader(
                        title: 'Live Location',
                        actionLabel: '',
                        onAction: () => ref
                            .read(locationNotifierProvider.notifier)
                            .refreshLocation(),
                      ),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, mapConstraints) {
                            return PartnerMap(
                              height: math.max(mapConstraints.maxHeight, 0.0),
                              driverLocation: locationState.currentLocation,
                              controlsBottomPadding: 84,
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
          );
        },
      ),
    );
  }
}
