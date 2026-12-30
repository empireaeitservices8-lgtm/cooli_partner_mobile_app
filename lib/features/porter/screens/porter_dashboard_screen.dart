import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/connectivity_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/phone_dialer.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/cooli_buttons.dart';
import '../../../core/widgets/cooli_card.dart';
import '../../../core/widgets/cooli_text_fields.dart';
import '../../../core/widgets/info_rows.dart';
import '../../../core/widgets/reconnecting_banner.dart';
import '../../../core/widgets/timeline_widget.dart';
import '../../../core/widgets/partner_map.dart';
import '../../../models/models.dart';
import '../../../providers/providers.dart';
import '../../../services/fcm_service.dart';
import '../../home/screens/main_shell_screen.dart';

class PorterDashboardScreen extends ConsumerStatefulWidget {
  final Job? initialJob;
  final bool isFleetMode;

  const PorterDashboardScreen({
    super.key,
    this.initialJob,
    this.isFleetMode = false,
  });

  @override
  ConsumerState<PorterDashboardScreen> createState() =>
      _PorterDashboardScreenState();
}

class _PorterDashboardScreenState extends ConsumerState<PorterDashboardScreen> {
  final GlobalKey _mapKey = GlobalKey();
  Timer? _cancelPollTimer;
  StreamSubscription<BookingDismissalEvent>? _fcmDismissSub;
  bool _handledRemoteCancel = false;
  bool _isCheckingCancelStatus = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(locationNotifierProvider.notifier).refreshLocation();
      if (widget.initialJob != null) {
        final porterState = ref.read(porterNotifierProvider);
        final current = porterState.job;
        if (current == null ||
            current.id != widget.initialJob!.id ||
            porterState.isFleet != widget.isFleetMode) {
          ref.read(porterNotifierProvider.notifier).setPorterFromJob(
                widget.initialJob!,
                isFleet: widget.isFleetMode,
              );
        }
      }
      if (widget.isFleetMode) {
        ref.read(porterNotifierProvider.notifier).loadFleetCargoDetails();
      } else {
        _startCancellationMonitor();
      }
    });
  }

  void _startCancellationMonitor() {
    _fcmDismissSub?.cancel();
    _fcmDismissSub = FcmService.instance.dismissalStream.listen((event) {
      if (!mounted || _handledRemoteCancel) return;
      final job = ref.read(porterNotifierProvider).job;
      if (job == null ||
          job.state == PorterState.completed ||
          job.state == PorterState.goodsDelivered ||
          job.state == PorterState.cancelled) {
        return;
      }
      final cleanId = job.id.replaceAll(RegExp(r'^[^\d]+'), '');
      if (event.candidateIds.contains(job.id) ||
          (cleanId.isNotEmpty && event.candidateIds.contains(cleanId))) {
        _handleRemotePorterCancelled(event.displayMessage);
      }
    });

    _cancelPollTimer?.cancel();
    _cancelPollTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
      if (!mounted || _handledRemoteCancel || _isCheckingCancelStatus) return;
      final job = ref.read(porterNotifierProvider).job;
      if (job == null ||
          job.state == PorterState.completed ||
          job.state == PorterState.goodsDelivered ||
          job.state == PorterState.cancelled) {
        _cancelPollTimer?.cancel();
        return;
      }
      _isCheckingCancelStatus = true;
      try {
        final repo = ref.read(driverApiRepositoryProvider);
        final statusRes = await repo.getBookingAvailabilityStatus(
          job.id,
          isRide: false,
          isParcel: true,
          singleEndpointOnly: true,
        );
        if (!mounted || _handledRemoteCancel) return;
        if (statusRes != null && statusRes.isCancelled) {
          _handleRemotePorterCancelled(statusRes.displayMessage);
        }
      } finally {
        _isCheckingCancelStatus = false;
      }
    });
  }

  void _handleRemotePorterCancelled(String message) {
    if (_handledRemoteCancel || !mounted) return;
    _handledRemoteCancel = true;
    _cancelPollTimer?.cancel();
    _fcmDismissSub?.cancel();
    ref.read(porterNotifierProvider.notifier).notifyRemoteCancelled();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message.trim().isNotEmpty ? message.trim() : 'Ride booking cancelled'),
        backgroundColor: AppColors.error,
        duration: const Duration(seconds: 3),
      ),
    );
    MainShellScreen.skipNextAutoRestore = true;
    MainShellScreen.requestedTab.value = 0;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  @override
  void dispose() {
    _cancelPollTimer?.cancel();
    _fcmDismissSub?.cancel();
    super.dispose();
  }

  void _scrollToMap() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = _mapKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOut,
          alignment: 0.05,
        );
      }
    });
  }

  Future<void> _completeAndShowAlert(PorterJob job) async {
    await ref.read(porterNotifierProvider.notifier).completeDelivery();
    if (!mounted) return;
    final updatedJob = ref.read(porterNotifierProvider).job ?? job;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.check_circle_rounded,
                color: AppColors.success, size: 28),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Delivery Completed',
                style: AppTextStyles.titleMedium
                    .copyWith(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        content: Text(
          'Delivery completed! ₹${updatedJob.netEarnings.toStringAsFixed(0)} credited to your account.',
          style: AppTextStyles.bodyMedium,
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
            child: const Text(
              'OK',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
    if (mounted) {
      ref.read(porterNotifierProvider.notifier).clearJob();
      MainShellScreen.skipNextAutoRestore = true;
      MainShellScreen.requestedTab.value = 0;
      context.go('/home');
    }
  }

  Future<void> _showCancelDialog(PorterJob job) async {
    final reasonController = TextEditingController(text: 'Change of plan');
    const quickReasons = [
      'Change of plan',
      'Customer not reachable',
      'Vehicle issue',
    ];

    final confirmedReason = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'Cancel Delivery?',
            style:
                AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.w800),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Select or enter a reason for cancelling this delivery:',
                style: AppTextStyles.bodyMedium,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: quickReasons.map((r) {
                  final selected = reasonController.text.trim() == r;
                  return ChoiceChip(
                    label: Text(r),
                    selected: selected,
                    onSelected: (_) {
                      setDialogState(() {
                        reasonController.text = r;
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              CooliTextField(
                controller: reasonController,
                hintText: 'Cancellation reason',
                onChanged: (_) => setDialogState(() {}),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('KEEP DELIVERY'),
            ),
            ElevatedButton(
              onPressed: () {
                final text = reasonController.text.trim();
                Navigator.of(ctx).pop(text.isEmpty ? 'Change of plan' : text);
              },
              style:
                  ElevatedButton.styleFrom(backgroundColor: AppColors.error),
              child: const Text(
                'CANCEL DELIVERY',
                style:
                    TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
    reasonController.dispose();

    if (confirmedReason == null || !mounted) return;

    _handledRemoteCancel = true;
    _cancelPollTimer?.cancel();
    final cancelled = await ref
        .read(porterNotifierProvider.notifier)
        .cancelDelivery(reason: confirmedReason);
    if (!mounted) return;
    if (cancelled) {
      ref.read(porterNotifierProvider.notifier).clearJob();
      MainShellScreen.skipNextAutoRestore = true;
      MainShellScreen.requestedTab.value = 0;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Delivery cancelled: $confirmedReason'),
          backgroundColor: AppColors.textPrimary,
        ),
      );
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/home');
      }
    } else {
      _handledRemoteCancel = false;
      final err = ref.read(porterNotifierProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err ?? 'Could not cancel delivery.'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<bool>(connectivityProvider, (wasReconnecting, isReconnecting) {
      if (wasReconnecting == true && !isReconnecting) {
        Future(() async {
          await ref.read(jobsNotifierProvider.notifier).loadJobs();
          if (widget.isFleetMode) {
            await ref
                .read(porterNotifierProvider.notifier)
                .loadFleetCargoDetails();
          }
        });
      }
    });

    final porterState = ref.watch(porterNotifierProvider);
    final locationState = ref.watch(locationNotifierProvider);
    final isBlackbuck =
        ref.watch(partnerNotifierProvider).partner.role ==
            PartnerRole.truckDriver;
    final job = porterState.job;

    if (job == null) {
      return AppScaffold(
        header: BackHeader(
          title: widget.isFleetMode
              ? (isBlackbuck ? 'Delivery' : 'Fleet Cargo Delivery')
              : 'Porter Logistics',
          onBack: () {
            MainShellScreen.skipNextAutoRestore = true;
            MainShellScreen.requestedTab.value = 0;
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/home');
            }
          },
        ),
        body: Center(
          child: Text(
            widget.isFleetMode
                ? 'No active fleet order.'
                : 'No active porter order.',
          ),
        ),
      );
    }

    String actionLabel;
    VoidCallback onAction;

    switch (job.state) {
      case PorterState.available:
      case PorterState.accepted:
        actionLabel = 'NAVIGATE TO PICKUP';
        onAction = () async {
          ref.read(locationNotifierProvider.notifier).refreshLocation();
          await ref.read(porterNotifierProvider.notifier).navigateToPickup();
          _scrollToMap();
        };
        break;
      case PorterState.goingToPickup:
        actionLabel = 'ARRIVED AT PICKUP';
        onAction = () =>
            ref.read(porterNotifierProvider.notifier).advanceToNextState();
        break;
      case PorterState.arrivedAtPickup:
        actionLabel = 'CONFIRM GOODS LOADED';
        onAction = () =>
            ref.read(porterNotifierProvider.notifier).advanceToNextState();
        break;
      case PorterState.goodsLoaded:
        actionLabel = 'START DELIVERY DISPATCH';
        onAction = () async {
          await ref.read(porterNotifierProvider.notifier).advanceToNextState();
          _scrollToMap();
        };
        break;
      case PorterState.deliveryStarted:
        actionLabel = 'ARRIVED AT DROP LOCATION';
        onAction = () =>
            ref.read(porterNotifierProvider.notifier).advanceToNextState();
        break;
      case PorterState.arrivedAtDrop:
        actionLabel = 'COMPLETE';
        onAction = () => _completeAndShowAlert(job);
        break;
      case PorterState.goodsDelivered:
      case PorterState.completed:
        actionLabel = 'ORDER COMPLETED ✓ (RETURN HOME)';
        onAction = () => context.go('/home');
        break;
      case PorterState.cancelled:
        actionLabel = 'ORDER CANCELLED';
        onAction = () => context.go('/home');
        break;
    }

    final timelineSteps = [
      TimelineStepItem(
        title: 'Booking Accepted',
        isCompleted: job.state.index > PorterState.accepted.index,
        isCurrent: job.state == PorterState.accepted,
      ),
      TimelineStepItem(
        title: 'Going to Pickup',
        isCompleted: job.state.index > PorterState.goingToPickup.index,
        isCurrent: job.state == PorterState.goingToPickup,
      ),
      TimelineStepItem(
        title: 'Goods Loaded & Secured',
        isCompleted: job.state.index > PorterState.goodsLoaded.index,
        isCurrent: job.state == PorterState.goodsLoaded,
      ),
      TimelineStepItem(
        title: 'In Transit to Destination',
        isCompleted: job.state.index > PorterState.deliveryStarted.index,
        isCurrent: job.state == PorterState.deliveryStarted,
      ),
      TimelineStepItem(
        title: 'Delivery Handover',
        isCompleted: job.state == PorterState.completed,
        isCurrent: job.state == PorterState.arrivedAtDrop,
      ),
    ];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && context.mounted) {
          MainShellScreen.skipNextAutoRestore = true;
          MainShellScreen.requestedTab.value = 0;
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/home');
          }
        }
      },
      child: AppScaffold(
      header: BackHeader(
        title: widget.isFleetMode
            ? (isBlackbuck ? 'Delivery' : 'Fleet Cargo Delivery')
            : 'Porter Goods Delivery',
        onBack: () {
          MainShellScreen.skipNextAutoRestore = true;
          MainShellScreen.requestedTab.value = 0;
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/home');
          }
        },
        actions: [
          IconButton(
            icon:
                const Icon(Icons.refresh_rounded, color: AppColors.primaryBlue),
            onPressed: () {
              if (widget.isFleetMode) {
                ref
                    .read(porterNotifierProvider.notifier)
                    .loadFleetCargoDetails();
              } else {
                ref.read(porterNotifierProvider.notifier).resetJob();
              }
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ReconnectingBanner(),
            // Cargo Highlight Card
            CooliCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              job.goodsType,
                              style: AppTextStyles.titleMedium.copyWith(
                                  fontWeight: FontWeight.w800, fontSize: 16),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (!widget.isFleetMode)
                              Text(
                                job.weightKg > 0
                                    ? '${job.weightKg.toInt()} kg · ${job.packageCount} Packages'
                                    : '${job.packageCount} Packages',
                                style: AppTextStyles.caption
                                    .copyWith(color: AppColors.textSecondary),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '₹${job.netEarnings.toStringAsFixed(0)}',
                        style: AppTextStyles.priceLarge.copyWith(
                            fontSize: 26, fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                  const Divider(height: 24),

                  // Route details
                  RouteRow(
                    pickup: job.pickup.title,
                    destination: job.dropoff.title,
                    distanceText: '${job.distanceKm} km',
                    etaText: '${job.estimatedMinutes} min',
                  ),
                  if (!widget.isFleetMode) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: (job.loadingHelpRequired != null &&
                                job.loadingHelpRequired!.trim().isNotEmpty)
                            ? const Color(0xFFFFFBEB)
                            : AppColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: (job.loadingHelpRequired != null &&
                                  job.loadingHelpRequired!.trim().isNotEmpty)
                              ? const Color(0xFFF59E0B)
                              : AppColors.cardBorder,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.people_alt_outlined,
                            size: 16,
                            color: (job.loadingHelpRequired != null &&
                                    job.loadingHelpRequired!.trim().isNotEmpty)
                                ? const Color(0xFFD97706)
                                : AppColors.textSecondary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              (job.loadingHelpRequired != null &&
                                      job.loadingHelpRequired!.trim().isNotEmpty)
                                  ? 'Helper Needed: ${job.loadingHelpRequired!.trim()}'
                                  : 'No Helper Required',
                              style: AppTextStyles.captionBold.copyWith(
                                color: (job.loadingHelpRequired != null &&
                                        job.loadingHelpRequired!
                                            .trim()
                                            .isNotEmpty)
                                    ? const Color(0xFF92400E)
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Live Route Map
            SizedBox(
              key: _mapKey,
              child: PartnerMap(
                height: (job.state.index >= PorterState.goingToPickup.index &&
                        job.state != PorterState.cancelled &&
                        job.state != PorterState.completed)
                    ? MediaQuery.of(context).size.height * 0.70
                    : 180,
                driverLocation: locationState.currentLocation ??
                    porterState.backendDriverLocation,
                pickup: job.pickup,
                destination:
                    job.state.index >= PorterState.deliveryStarted.index
                        ? job.dropoff
                        : null,
                distanceKm: job.distanceKm,
                etaMinutes: job.estimatedMinutes,
                routeFromPickupToDestination:
                    job.state.index >= PorterState.deliveryStarted.index,
                enableNavigationMode:
                    job.state.index >= PorterState.goingToPickup.index &&
                        job.state != PorterState.cancelled &&
                        job.state != PorterState.completed,
                showDriverBlueCircle:
                    job.state.index >= PorterState.goingToPickup.index &&
                        job.state != PorterState.cancelled,
              ),
            ),
            const SizedBox(height: 16),

            // Sender & Receiver Contact Card (merged Shipper row in Fleet/Truck delivery)
            CooliCard(
              padding: const EdgeInsets.all(16),
              child: widget.isFleetMode
                  ? InfoRow(
                      label: 'Shipper',
                      value: (job.senderName.trim().isNotEmpty
                              ? job.senderName
                              : job.receiverName)
                          .split('(')
                          .first
                          .trim(),
                      icon: Icons.person_outline_rounded,
                      trailing: IconButton(
                        icon: const Icon(Icons.call_rounded,
                            color: AppColors.success, size: 20),
                        onPressed: () => PhoneDialer.callPassenger(
                          context,
                          job.senderPhone.trim().isNotEmpty
                              ? job.senderPhone
                              : job.receiverPhone,
                        ),
                      ),
                    )
                  : Column(
                      children: [
                        InfoRow(
                          label: 'Pickup Sender',
                          value: job.senderName.split('(').first.trim(),
                          icon: Icons.person_outline_rounded,
                          trailing: IconButton(
                            icon: const Icon(Icons.call_rounded,
                                color: AppColors.success, size: 20),
                            onPressed: () => PhoneDialer.callPassenger(
                              context,
                              job.senderPhone,
                            ),
                          ),
                        ),
                        const Divider(height: 12),
                        InfoRow(
                          label: 'Drop Receiver',
                          value: job.receiverName.split('(').first.trim(),
                          icon: Icons.person_pin_circle_outlined,
                          trailing: IconButton(
                            icon: const Icon(Icons.call_rounded,
                                color: AppColors.success, size: 20),
                            onPressed: () => PhoneDialer.callPassenger(
                              context,
                              job.receiverPhone,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 16),

            // Visual Step Timeline
            CooliCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Delivery Workflow Progress',
                    style: AppTextStyles.titleMedium
                        .copyWith(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                  const SizedBox(height: 16),
                  TimelineWidget(steps: timelineSteps),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Main Progression Action Button
            CooliGradientButton(
              label: actionLabel,
              icon: Icons.arrow_forward_rounded,
              onPressed: onAction,
            ),
            if (!widget.isFleetMode &&
                job.state != PorterState.completed &&
                job.state != PorterState.goodsDelivered &&
                job.state != PorterState.cancelled) ...[
              const SizedBox(height: 10),
              CooliSecondaryButton(
                label: 'CANCEL',
                icon: Icons.cancel_outlined,
                height: 44,
                borderColor: AppColors.error.withOpacity(0.45),
                textColor: AppColors.error,
                isLoading: porterState.isLoading,
                onPressed: porterState.isLoading
                    ? null
                    : () => _showCancelDialog(job),
              ),
            ],
          ],
        ),
      ),
      ),
    );
  }
}
