import 'package:cooli_partner/core/widgets/cooli_buttons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/phone_dialer.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/selection_widgets.dart';
import '../../../core/widgets/cooli_cards_specialized.dart';
import '../../../core/widgets/state_views.dart';
import '../../../models/models.dart';
import '../../../providers/providers.dart';
import '../../truck/widgets/assign_vehicle_sheet.dart';
import '../../truck/widgets/bid_status_details_sheet.dart';

class JobsDashboardScreen extends ConsumerStatefulWidget {
  final int? initialTabIndex;

  const JobsDashboardScreen({super.key, this.initialTabIndex});

  @override
  ConsumerState<JobsDashboardScreen> createState() =>
      _JobsDashboardScreenState();
}

class _JobsDashboardScreenState extends ConsumerState<JobsDashboardScreen> {
  int _selectedTabIndex = 0; // 0: Available, 1: Accepted, 2: Completed History
  final List<String> _tabs = const ['Available', 'Accepted', 'Completed'];
  static const List<String> _truckTabs = [
    'Available',
    'Accepted',
    'Completed',
    'All Bids',
    'Pending',
  ];

  @override
  void initState() {
    super.initState();
    final requestedTab =
        ref.read(bookingsRequestedSubTabProvider) ?? widget.initialTabIndex;
    if (requestedTab != null) {
      _selectedTabIndex = requestedTab;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ref.read(bookingsRequestedSubTabProvider) != null) {
        ref.read(bookingsRequestedSubTabProvider.notifier).state = null;
      }
      final partner = ref.read(partnerNotifierProvider).partner;
      if (partner.role == PartnerRole.truckDriver ||
          partner.role == PartnerRole.fleetOwner) {
        ref.read(truckNotifierProvider.notifier).loadTruckData();
      }
    });
  }

  @override
  void didUpdateWidget(covariant JobsDashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTabIndex != null &&
        widget.initialTabIndex != oldWidget.initialTabIndex) {
      _selectedTabIndex = widget.initialTabIndex!;
    }
  }

  void _openJobInsidePage(
    Job job, {
    required bool isAccepted,
    bool isCompleted = false,
  }) {
    if (job.type == JobType.ride) {
      ref.read(rideNotifierProvider.notifier).setRideFromJob(
            job,
            overrideState: isCompleted
                ? RideState.completed
                : (isAccepted ? RideState.accepted : null),
          );
      if (isCompleted) {
        context.push('/ride/completed');
      } else {
        context.push('/ride/active', extra: job);
      }
    } else if (job.type == JobType.porter) {
      ref.read(porterNotifierProvider.notifier).setPorterFromJob(
            job,
            overrideState: isCompleted
                ? PorterState.completed
                : (isAccepted ? PorterState.accepted : null),
          );
      context.push('/porter', extra: job);
    } else {
      final role = ref.read(partnerNotifierProvider).partner.role;
      if ((role == PartnerRole.fleetOwner ||
              role == PartnerRole.truckDriver) &&
          isAccepted &&
          !isCompleted) {
        ref.read(porterNotifierProvider.notifier).setPorterFromJob(
              job,
              overrideState: PorterState.accepted,
              isFleet: true,
            );
        context.push('/fleet/delivery', extra: job);
        return;
      }
      context.push(
        '/truck/details',
        extra: job.toTruckLoad(
          overrideStatus: isCompleted
              ? TruckLoadStatus.delivered
              : (isAccepted ? TruckLoadStatus.booked : null),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int?>(bookingsRequestedSubTabProvider, (prev, next) {
      if (next != null) {
        setState(() {
          _selectedTabIndex = next;
        });
        if (next == 3 || next == 4) {
          ref.read(truckNotifierProvider.notifier).loadBids();
        } else if (next == 0) {
          ref.read(truckNotifierProvider.notifier).loadTruckData();
        }
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          if (ref.read(bookingsRequestedSubTabProvider) == next) {
            ref.read(bookingsRequestedSubTabProvider.notifier).state = null;
          }
        });
      }
    });
    final jobsState = ref.watch(jobsNotifierProvider);
    final truckState = ref.watch(truckNotifierProvider);
    final partnerState = ref.watch(partnerNotifierProvider);
    final partner = partnerState.partner;
    final isTruckPartner = partner.role == PartnerRole.truckDriver ||
        partner.role == PartnerRole.fleetOwner;
    final isFleetOwner = partner.role == PartnerRole.fleetOwner;
    final tabs = isTruckPartner ? _truckTabs : _tabs;
    final activeTabIndex =
        _selectedTabIndex >= tabs.length ? 0 : _selectedTabIndex;

    return AppScaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bookings',
                        maxLines: 1,
                        style: AppTextStyles.headline.copyWith(
                          fontWeight: FontWeight.w800,
                          fontSize: 20,
                        ),
                      ),
                      Text(
                        'Role: ${partner.role.title} (${partner.role.shortTitle})',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption
                            .copyWith(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isTruckPartner)
                      IconButton(
                        tooltip: 'My Bids & Counters',
                        icon: const Icon(Icons.gavel_rounded,
                            color: AppColors.primaryBlue),
                        onPressed: () => context.push('/truck/bids'),
                      ),
                    IconButton(
                      tooltip: 'Refresh API Jobs Feed',
                      icon: const Icon(Icons.refresh_rounded,
                          color: AppColors.primaryBlue),
                      onPressed: () {
                        if (isTruckPartner) {
                          ref
                              .read(truckNotifierProvider.notifier)
                              .loadTruckData();
                        }
                        ref.read(jobsNotifierProvider.notifier).loadJobs();
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Primary Tab Selector
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
            child: TabSelector(
              tabs: tabs,
              selectedIndex: activeTabIndex,
              isScrollable: isTruckPartner,
              onTabSelected: (index) {
                setState(() {
                  _selectedTabIndex = index;
                });
                if (isTruckPartner && index == 0) {
                  ref.read(truckNotifierProvider.notifier).loadTruckData();
                } else if (isTruckPartner && (index == 3 || index == 4)) {
                  ref.read(truckNotifierProvider.notifier).loadBids();
                } else if (isTruckPartner && (index == 1 || index == 2)) {
                  ref.read(jobsNotifierProvider.notifier).loadJobs();
                }
              },
            ),
          ),

          // Content List
          Expanded(
            child: isTruckPartner && activeTabIndex == 0
                ? _buildTruckLoadsList(truckState)
                : (isTruckPartner && (activeTabIndex == 3 || activeTabIndex == 4)
                    ? _buildTruckBidsList(
                        truckState,
                        pendingOnly: activeTabIndex == 4,
                        isFleetOwner: isFleetOwner,
                      )
                    : _buildJobsList(
                        jobsState,
                        activeTabIndex: activeTabIndex,
                        isFleetOwner: isFleetOwner,
                        isTruckPartner: isTruckPartner,
                      )),
          ),
        ],
      ),
    );
  }

  Widget _buildTruckLoadsList(TruckState state) {
    if (state.isLoading) {
      return const LoadingState(
          message: 'Fetching available truck loads...');
    }

    if (state.error != null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded,
                  size: 48, color: AppColors.error),
              const SizedBox(height: 12),
              Text(
                'Could Not Load Freight',
                style: AppTextStyles.titleMedium
                    .copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                state.error!,
                style: AppTextStyles.bodyMedium
                    .copyWith(color: AppColors.textSecondary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              CooliPrimaryButton(
                label: 'RETRY API',
                icon: Icons.refresh_rounded,
                width: 160,
                onPressed: () =>
                    ref.read(truckNotifierProvider.notifier).loadTruckData(),
              ),
            ],
          ),
        ),
      );
    }

    final loads = state.loads;
    if (loads.isEmpty) {
      return RefreshIndicator(
        onRefresh: () =>
            ref.read(truckNotifierProvider.notifier).loadTruckData(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: MediaQuery.of(context).size.height * 0.5,
              ),
              child: Center(
                child: EmptyState(
                  icon: Icons.local_shipping_outlined,
                  title: 'No Available Loads Found',
                  message:
                      'No active truck loads available for bidding at this moment.',
                  actionLabel: 'Refresh Feed',
                  onAction: () =>
                      ref.read(truckNotifierProvider.notifier).loadTruckData(),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () =>
          ref.read(truckNotifierProvider.notifier).loadTruckData(),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        itemCount: loads.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final load = loads[index];
          return CooliLoadCard(
            load: load,
            showTruckType: false,
            showNextArrow: false,
            isCompact: true,
            onTap: () => context.push('/truck/details', extra: load),
            onCall: () => PhoneDialer.callPassenger(
              context,
              load.shipperPhone,
              unavailableMessage: 'Customer phone number is unavailable.',
            ),
            onBid: () => context.push('/truck/bid', extra: load),
          );
        },
      ),
    );
  }

  Widget _buildTruckBidsList(
    TruckState state, {
    required bool pendingOnly,
    required bool isFleetOwner,
  }) {
    final bids = pendingOnly
        ? state.bids.where((b) {
            final raw = (b.rawStatus ?? '').trim().toLowerCase();
            return b.status == BidStatus.active ||
                b.status == BidStatus.pendingFleetApproval ||
                raw == 'pending';
          }).toList()
        : state.bids;

    if (state.isLoading && bids.isEmpty) {
      return LoadingState(
        message: pendingOnly
            ? 'Loading pending bids...'
            : 'Loading all bids...',
      );
    }

    if (bids.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => ref.read(truckNotifierProvider.notifier).loadBids(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: MediaQuery.of(context).size.height * 0.5,
              ),
              child: Center(
                child: EmptyState(
                  icon: Icons.gavel_outlined,
                  title: pendingOnly ? 'No Pending Bids Found' : 'No Bids Found',
                  message: pendingOnly
                      ? 'There are no pending bids at this moment.'
                      : 'There are no bidding records available.',
                  actionLabel: 'Refresh Feed',
                  onAction: () =>
                      ref.read(truckNotifierProvider.notifier).loadBids(),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(truckNotifierProvider.notifier).loadBids(),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        itemCount: bids.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final item = bids[index];
          return CooliBidCard(
            bid: item,
            isFleetOwner: isFleetOwner,
            isTruckDriver: !isFleetOwner,
            onViewBidStatus: !pendingOnly
                ? () => showBidStatusDetailsSheet(context, ref, item)
                : null,
          );
        },
      ),
    );
  }

  void _openFleetAcceptedDetails(Job job) {
    final bids = ref.read(truckNotifierProvider).bids;
    final cleanCode = job.loadCode?.trim();
    final matchedBid = bids.where((b) {
      if (job.bidId != null && job.bidId!.isNotEmpty && b.id == job.bidId) {
        return true;
      }
      if (cleanCode != null &&
          cleanCode.isNotEmpty &&
          b.loadTitle.trim() == cleanCode) {
        return true;
      }
      return b.loadId == job.id;
    }).firstOrNull;

    final resolvedBidId = (job.bidId != null && job.bidId!.isNotEmpty)
        ? job.bidId!
        : (matchedBid?.id.isNotEmpty == true ? matchedBid!.id : job.id);

    final bid = matchedBid?.copyWith(
          id: resolvedBidId,
          loadDetails: matchedBid.loadDetails ?? job.toTruckLoad(),
        ) ??
        Bid(
          id: resolvedBidId,
          loadId: job.id,
          partnerId: '',
          loadTitle: cleanCode ?? 'Load #${job.id}',
          routeSummary: '${job.pickup.title} → ${job.destination.title}',
          customerOfferedPrice: job.displayPrice,
          yourBidAmount: job.displayPrice,
          status: BidStatus.accepted,
          submittedAt: job.createdAt,
          rawStatus: 'accepted',
          loadDetails: job.toTruckLoad(),
        );
    showBidStatusDetailsSheet(context, ref, bid);
  }

  Widget _buildJobsList(
    JobsState state, {
    required int activeTabIndex,
    required bool isFleetOwner,
    required bool isTruckPartner,
  }) {
    final assignedVehicles = ref.watch(fleetAssignedBookingVehiclesProvider);
    if (state.isLoading) {
      return const LoadingState(
          message: 'Fetching live jobs from COOLI API...');
    }

    if (state.error != null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded,
                  size: 48, color: AppColors.error),
              const SizedBox(height: 12),
              Text(
                'Live API Connection Error',
                style: AppTextStyles.titleMedium
                    .copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                state.error!,
                style: AppTextStyles.bodyMedium
                    .copyWith(color: AppColors.textSecondary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              CooliPrimaryButton(
                label: 'RETRY API',
                icon: Icons.refresh_rounded,
                width: 160,
                onPressed: () =>
                    ref.read(jobsNotifierProvider.notifier).loadJobs(),
              ),
            ],
          ),
        ),
      );
    }

    List<Job> targetList;
    if (activeTabIndex == 0) {
      targetList = state.availableJobs;
    } else if (activeTabIndex == 1) {
      targetList = state.acceptedJobs;
    } else {
      targetList = state.historyJobs;
    }

    if (targetList.isEmpty) {
      Widget emptyWidget;
      if (activeTabIndex == 0) {
        emptyWidget = EmptyState(
          icon: Icons.search_off_rounded,
          title: 'No Available Jobs Found',
          message:
              'No live ${ref.read(partnerNotifierProvider).partner.role.title} bookings pending from API at this moment.',
          actionLabel: 'Refresh Feed',
          onAction: () => ref.read(jobsNotifierProvider.notifier).loadJobs(),
        );
      } else if (activeTabIndex == 1) {
        emptyWidget = const EmptyState(
          icon: Icons.assignment_outlined,
          title: 'No Accepted Jobs',
          message:
              'Accept an available booking from the Available tab to start a delivery or ride.',
        );
      } else {
        emptyWidget = const EmptyState(
          icon: Icons.history_rounded,
          title: 'No Completed Jobs Yet',
          message:
              'Your completed rides, porter dispatches, and heavy freight trips from the API will appear here.',
        );
      }

      return RefreshIndicator(
        onRefresh: () => ref.read(jobsNotifierProvider.notifier).loadJobs(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: MediaQuery.of(context).size.height * 0.5,
              ),
              child: Center(child: emptyWidget),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
        onRefresh: () => ref.read(jobsNotifierProvider.notifier).loadJobs(),
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          itemCount: targetList.length,
          separatorBuilder: (_, __) => SizedBox(
            height: (isTruckPartner && activeTabIndex == 1) ? 10 : 12,
          ),
          itemBuilder: (context, index) {
            final job = targetList[index];
            final isAvailableTab = activeTabIndex == 0;
            final isAcceptedTab = activeTabIndex == 1;
            final isCompletedTab = activeTabIndex == 2;
            final isCompactTruckAccepted = isTruckPartner && isAcceptedTab;
            final isFleetAssignPending = isFleetOwner &&
                isAcceptedTab &&
                !assignedVehicles.containsKey(job.id);

            return CooliJobCard(
              job: job,
              isCompact: isCompactTruckAccepted,
              onTap: () => _openJobInsidePage(
                job,
                isAccepted: !isAvailableTab,
                isCompleted: isCompletedTab,
              ),
              acceptLabel: isAvailableTab
                  ? 'ACCEPT'
                  : (isFleetAssignPending ? 'ASSIGN' : 'START'),
              acceptIcon: isAvailableTab
                  ? Icons.check_circle_outline_rounded
                  : (isFleetAssignPending
                      ? Icons.local_shipping_outlined
                      : (isAcceptedTab
                          ? Icons.navigation_rounded
                          : Icons.receipt_long_rounded)),
              declineLabel: 'DECLINE',
              onDetails: isTruckPartner && isAcceptedTab
                  ? () => _openFleetAcceptedDetails(job)
                  : null,
              onAccept: (isTruckPartner && isCompletedTab)
                  ? null
                  : () async {
                      if (isFleetAssignPending) {
                  showFleetAssignVehicleSheet(context, ref, job);
                  return;
                }
                if (isAvailableTab) {
                  final acceptedJob = job.copyWith(
                    status: JobStatus.accepted,
                    acceptedAt: DateTime.now(),
                  );
                  if (job.type == JobType.ride) {
                    ref.read(rideNotifierProvider.notifier).setRideFromJob(
                          acceptedJob,
                          overrideState: RideState.accepted,
                        );
                  } else if (job.type == JobType.porter) {
                    ref.read(porterNotifierProvider.notifier).setPorterFromJob(
                          acceptedJob,
                          overrideState: PorterState.accepted,
                        );
                  }

                  final success = await ref
                      .read(jobsNotifierProvider.notifier)
                      .acceptJob(job.id, fallbackJob: job);
                  final acceptRes =
                      ref.read(jobsNotifierProvider).lastAcceptResponse;
                  if (mounted && success) {
                    final msg = acceptRes != null &&
                            acceptRes.message.isNotEmpty
                        ? acceptRes.message
                        : '✓ Accepted ${job.typeLabel} (₹${job.displayPrice.toStringAsFixed(0)})!';
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(msg),
                        backgroundColor: AppColors.success,
                        duration: const Duration(seconds: 2),
                      ),
                    );
                    final resolvedJob = acceptRes?.booking
                            ?.toJob(overrideStatus: JobStatus.accepted)
                            .copyWith(acceptedAt: DateTime.now()) ??
                        acceptedJob;
                    _openJobInsidePage(resolvedJob, isAccepted: true);
                  }
                } else {
                  _openJobInsidePage(
                    job,
                    isAccepted: true,
                    isCompleted: isCompletedTab,
                  );
                }
              },
              onDecline: isAvailableTab
                  ? () async {
                      await ref
                          .read(jobsNotifierProvider.notifier)
                          .declineJob(job.id);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content:
                                Text('Declined ${job.typeLabel} assignment'),
                            duration: const Duration(seconds: 2),
                            backgroundColor: AppColors.textPrimary,
                          ),
                        );
                      }
                    }
                  : null,
            );
          },
        ));
  }

  Color _getRoleColor(PartnerRole role) {
    switch (role) {
      case PartnerRole.rider:
        return AppColors.primaryBlue;
      case PartnerRole.porter:
        return const Color(0xFFD97706);
      case PartnerRole.truckDriver:
        return AppColors.secondaryPurple;
      case PartnerRole.fleetOwner:
        return const Color(0xFF059669);
    }
  }

  IconData _getRoleIcon(PartnerRole role) {
    switch (role) {
      case PartnerRole.rider:
        return Icons.local_taxi_rounded;
      case PartnerRole.porter:
        return Icons.inventory_2_rounded;
      case PartnerRole.truckDriver:
        return Icons.local_shipping_rounded;
      case PartnerRole.fleetOwner:
        return Icons.domain_rounded;
    }
  }
}
