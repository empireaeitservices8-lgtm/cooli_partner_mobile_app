import 'package:cooli_partner/core/widgets/cooli_buttons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/selection_widgets.dart';
import '../../../core/widgets/cooli_cards_specialized.dart';
import '../../../core/widgets/state_views.dart';
import '../../../models/models.dart';
import '../../../providers/providers.dart';

class JobsDashboardScreen extends ConsumerStatefulWidget {
  const JobsDashboardScreen({super.key});

  @override
  ConsumerState<JobsDashboardScreen> createState() =>
      _JobsDashboardScreenState();
}

class _JobsDashboardScreenState extends ConsumerState<JobsDashboardScreen> {
  int _selectedTabIndex = 0; // 0: Available, 1: Accepted, 2: Completed History
  final List<String> _tabs = const ['Available', 'Accepted', 'Completed'];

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
    final jobsState = ref.watch(jobsNotifierProvider);
    final partnerState = ref.watch(partnerNotifierProvider);
    final partner = partnerState.partner;
    final selectedFilter = jobsState.selectedFilter;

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
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Jobs Management',
                          style: AppTextStyles.headline
                              .copyWith(fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ),
                    Text(
                      'Role: ${partner.role.title} (${partner.role.shortTitle})',
                      style: AppTextStyles.caption
                          .copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
                IconButton(
                  tooltip: 'Refresh API Jobs Feed',
                  icon: const Icon(Icons.refresh_rounded,
                      color: AppColors.primaryBlue),
                  onPressed: () =>
                      ref.read(jobsNotifierProvider.notifier).loadJobs(),
                ),
              ],
            ),
          ),

          // Primary Tab Selector: Available | Accepted | Completed
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
            child: TabSelector(
              tabs: _tabs,
              selectedIndex: _selectedTabIndex,
              onTabSelected: (index) {
                setState(() {
                  _selectedTabIndex = index;
                });
              },
            ),
          ),

          // Role-Locked Banner for Single-Role Partners vs Multi-Class Fleet Owner
          if (partner.role != PartnerRole.fleetOwner)
            Container(
              margin:
                  const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
              padding:
                  const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
              decoration: BoxDecoration(
                color: _getRoleColor(partner.role).withOpacity(0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: _getRoleColor(partner.role).withOpacity(0.3),
                    width: 1.2),
              ),
              child: Row(
                children: [
                  Icon(_getRoleIcon(partner.role),
                      size: 20, color: _getRoleColor(partner.role)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Showing ONLY Live ${partner.role.title} Bookings from API',
                          style: AppTextStyles.captionBold.copyWith(
                            color: _getRoleColor(partner.role),
                            fontSize: 12.5,
                          ),
                        ),
                        Text(
                          partner.role.description,
                          style: AppTextStyles.caption.copyWith(
                              color: AppColors.textSecondary, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: _getRoleColor(partner.role),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'API SYNC',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            )
          else
            // Fleet Owner has full commercial fleet controls
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding:
                  const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
              child: Row(
                children: [
                  FilterChipWidget(
                    label: 'All Commercial Freight',
                    isSelected: selectedFilter == null,
                    onTap: () =>
                        ref.read(jobsNotifierProvider.notifier).setFilter(null),
                  ),
                  const SizedBox(width: 8),
                  FilterChipWidget(
                    label: 'Porter Cargo (Mini-Truck)',
                    isSelected: selectedFilter == JobType.porter,
                    onTap: () => ref
                        .read(jobsNotifierProvider.notifier)
                        .setFilter(JobType.porter),
                  ),
                  const SizedBox(width: 8),
                  FilterChipWidget(
                    label: 'Truck Freight (Heavy)',
                    isSelected: selectedFilter == JobType.truck,
                    onTap: () => ref
                        .read(jobsNotifierProvider.notifier)
                        .setFilter(JobType.truck),
                  ),
                ],
              ),
            ),

          // Content List
          Expanded(
            child: _buildJobsList(jobsState),
          ),
        ],
      ),
    );
  }

  Widget _buildJobsList(JobsState state) {
    if (state.isLoading) {
      return const LoadingState(
          message: 'Fetching live jobs from COOLI API...');
    }

    if (state.error != null) {
      return Center(
        child: Padding(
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
    if (_selectedTabIndex == 0) {
      targetList = state.availableJobs;
    } else if (_selectedTabIndex == 1) {
      targetList = state.acceptedJobs;
    } else {
      targetList = state.historyJobs;
    }

    if (targetList.isEmpty) {
      Widget emptyWidget;
      if (_selectedTabIndex == 0) {
        emptyWidget = EmptyState(
          icon: Icons.search_off_rounded,
          title: 'No Available Jobs Found',
          message:
              'No live ${ref.read(partnerNotifierProvider).partner.role.title} bookings pending from API at this moment.',
          actionLabel: 'Refresh Feed',
          onAction: () => ref.read(jobsNotifierProvider.notifier).loadJobs(),
        );
      } else if (_selectedTabIndex == 1) {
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
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.5,
              child: emptyWidget,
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
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final job = targetList[index];
            final isAvailableTab = _selectedTabIndex == 0;
            final isAcceptedTab = _selectedTabIndex == 1;
            final isCompletedTab = _selectedTabIndex == 2;

            return CooliJobCard(
              job: job,
              onTap: () => _openJobInsidePage(
                job,
                isAccepted: !isAvailableTab,
                isCompleted: isCompletedTab,
              ),
              acceptLabel: isAvailableTab
                  ? 'ACCEPT'
                  : (isAcceptedTab ? 'VIEW ACTIVE TRIP' : 'VIEW SUMMARY'),
              acceptIcon: isAvailableTab
                  ? Icons.check_circle_outline_rounded
                  : (isAcceptedTab
                      ? Icons.navigation_rounded
                      : Icons.receipt_long_rounded),
              declineLabel: 'DECLINE',
              onAccept: () async {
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
                  if (mounted && success) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                            '✓ Accepted ${job.typeLabel} (₹${job.displayPrice.toStringAsFixed(0)})!'),
                        backgroundColor: AppColors.success,
                        duration: const Duration(seconds: 2),
                      ),
                    );
                    _openJobInsidePage(acceptedJob, isAccepted: true);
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
