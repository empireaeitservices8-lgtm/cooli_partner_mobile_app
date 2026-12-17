import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/cooli_cards_specialized.dart';
import '../../../core/widgets/state_views.dart';
import '../../../models/models.dart';
import '../../../providers/providers.dart';

class TruckDashboardScreen extends ConsumerWidget {
  const TruckDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final truckState = ref.watch(truckNotifierProvider);
    final loads = truckState.loads;

    return AppScaffold(
      header: BackHeader(
        title: 'Truck Freight Marketplace',
        onBack: () => context.pop(),
        actions: [
          IconButton(
            icon:
                const Icon(Icons.refresh_rounded, color: AppColors.primaryBlue),
            tooltip: 'Refresh Live Freight',
            onPressed: () =>
                ref.read(truckNotifierProvider.notifier).loadTruckData(),
          ),
          IconButton(
            icon:
                const Icon(Icons.history_rounded, color: AppColors.primaryBlue),
            tooltip: 'My Bids & Counters',
            onPressed: () => context.push('/truck/bids'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () =>
            ref.read(truckNotifierProvider.notifier).loadTruckData(),
        child: truckState.isLoading
            ? const LoadingState(
                message: 'Loading freight loads from live API...')
            : truckState.error != null
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(
                        height: MediaQuery.of(context).size.height * 0.6,
                        child: ErrorState(
                          title: 'Could Not Load Freight',
                          message: truckState.error!,
                          onRetry: () => ref
                              .read(truckNotifierProvider.notifier)
                              .loadTruckData(),
                        ),
                      ),
                    ],
                  )
                : loads.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          SizedBox(
                            height: MediaQuery.of(context).size.height * 0.6,
                            child: EmptyState(
                              icon: Icons.local_shipping_outlined,
                              title: 'No Active Freight Loads',
                              message:
                                  'Currently no shippers have open bidding requests for your vehicle capacity.',
                              actionLabel: 'Refresh Live API',
                              onAction: () => ref
                                  .read(truckNotifierProvider.notifier)
                                  .loadTruckData(),
                            ),
                          ),
                        ],
                      )
                    : ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        itemCount: loads.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 14),
                        itemBuilder: (context, index) {
                          final load = loads[index];
                          return CooliLoadCard(
                            load: load,
                            onTap: () {
                              context.push('/truck/details', extra: load);
                            },
                            onAccept: () async {
                              final res = await ref
                                  .read(truckNotifierProvider.notifier)
                                  .acceptLoad(load);
                              if (context.mounted) {
                                if (!res.success) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(res.message ??
                                          'Could not accept load. Please try again.'),
                                      backgroundColor: AppColors.error,
                                    ),
                                  );
                                  return;
                                }
                                final bookedLoad = load.copyWith(
                                  status: TruckLoadStatus.booked,
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      (res.message != null &&
                                              res.message!.isNotEmpty)
                                          ? res.message!
                                          : '✓ Accepted load for ${load.material} at ₹${load.customerOfferedPrice.toStringAsFixed(0)}! Ready for dispatch.',
                                    ),
                                    backgroundColor: AppColors.success,
                                  ),
                                );
                                context.push(
                                  '/truck/details',
                                  extra: bookedLoad,
                                );
                              }
                            },
                            onBid: () {
                              context.push('/truck/bid', extra: load);
                            },
                          );
                        },
                      ),
      ),
    );
  }
}
