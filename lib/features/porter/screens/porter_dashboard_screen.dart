import 'package:cooli_partner/core/widgets/illustrations.dart';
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
import '../../../core/widgets/info_rows.dart';
import '../../../core/widgets/reconnecting_banner.dart';
import '../../../core/widgets/timeline_widget.dart';
import '../../../core/widgets/partner_map.dart';
import '../../../models/models.dart';
import '../../../providers/providers.dart';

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
      }
    });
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
      context.go('/home');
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
          onBack: () => context.pop(),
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
        subtitle: widget.isFleetMode
            ? 'Order assigned to your commercial truck'
            : 'Order assigned to your mini-truck',
        isCompleted: job.state.index > PorterState.accepted.index,
        isCurrent: job.state == PorterState.accepted,
      ),
      TimelineStepItem(
        title: 'Going to Pickup',
        subtitle: job.pickup.title,
        isCompleted: job.state.index > PorterState.goingToPickup.index,
        isCurrent: job.state == PorterState.goingToPickup,
      ),
      TimelineStepItem(
        title: 'Goods Loaded & Secured',
        subtitle: '${job.packageCount} Packages (${job.weightKg.toInt()} kg)',
        isCompleted: job.state.index > PorterState.goodsLoaded.index,
        isCurrent: job.state == PorterState.goodsLoaded,
      ),
      TimelineStepItem(
        title: 'In Transit to Destination',
        subtitle: job.dropoff.title,
        isCompleted: job.state.index > PorterState.deliveryStarted.index,
        isCurrent: job.state == PorterState.deliveryStarted,
      ),
      TimelineStepItem(
        title: 'Delivery Handover',
        subtitle: 'Receiver PIN verification',
        isCompleted: job.state == PorterState.completed,
        isCurrent: job.state == PorterState.arrivedAtDrop,
      ),
    ];

    return AppScaffold(
      header: BackHeader(
        title: widget.isFleetMode
            ? (isBlackbuck ? 'Delivery' : 'Fleet Cargo Delivery')
            : 'Porter Goods Delivery',
        onBack: () => context.pop(),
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
                        child: Row(
                          children: [
                            RealCargoImage(
                                materialName: job.goodsType,
                                width: 56,
                                height: 56),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    job.goodsType,
                                    style: AppTextStyles.titleMedium.copyWith(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 16),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    '${job.weightKg.toInt()} kg · ${job.packageCount} Packages',
                                    style: AppTextStyles.caption.copyWith(
                                        color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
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

                  if (job.loadingHelpRequired != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.handshake_outlined,
                              size: 16, color: AppColors.textSecondary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(job.loadingHelpRequired!,
                                style: AppTextStyles.caption),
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

            // Sender & Receiver Contact Card
            CooliCard(
              padding: const EdgeInsets.all(16),
              child: Column(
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
          ],
        ),
      ),
    );
  }
}
