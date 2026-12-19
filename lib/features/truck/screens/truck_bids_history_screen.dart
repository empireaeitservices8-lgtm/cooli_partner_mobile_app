import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/selection_widgets.dart';
import '../../../core/widgets/cooli_cards_specialized.dart';
import '../../../core/widgets/cooli_text_fields.dart';
import '../../../core/widgets/state_views.dart';
import '../../../models/models.dart';
import '../../../providers/providers.dart';
import '../widgets/bid_status_details_sheet.dart';

class TruckBidsHistoryScreen extends ConsumerStatefulWidget {
  const TruckBidsHistoryScreen({super.key});

  @override
  ConsumerState<TruckBidsHistoryScreen> createState() => _TruckBidsHistoryScreenState();
}

class _TruckBidsHistoryScreenState extends ConsumerState<TruckBidsHistoryScreen> {
  BidStatus? _selectedStatusFilter;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(truckNotifierProvider.notifier).loadBids();
    });
  }

  void _showCounterDialog(Bid bid) {
    final counterController = TextEditingController(
      text: ((bid.counterOfferAmount ?? bid.yourBidAmount) + 100).toStringAsFixed(0),
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Counter Back to Shipper', style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.w800)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Enter Fleet counter proposal for ${bid.loadTitle}:', style: AppTextStyles.bodySmall),
            const SizedBox(height: 16),
            CooliTextField(
              controller: counterController,
              hintText: 'Counter amount in ₹',
              keyboardType: TextInputType.number,
              prefixIcon: const Icon(Icons.currency_rupee_rounded, color: AppColors.primaryBlue),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            onPressed: () {
              final newAmount = double.tryParse(counterController.text.trim());
              if (newAmount != null) {
                ref.read(truckNotifierProvider.notifier).counterAgain(bid.id, newAmount);
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Fleet counter offer of ₹${newAmount.toInt()} sent to shipper!')),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryBlue),
            child: const Text('SEND COUNTER', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showAdjustDialog(Bid bid) {
    final adjustController = TextEditingController(
      text: bid.yourBidAmount.toStringAsFixed(0),
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Adjust & Approve Driver Bid', style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.w800)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Adjust driver ${bid.driverName ?? ''}\'s proposed quote for ${bid.loadTitle}:', style: AppTextStyles.bodySmall),
            const SizedBox(height: 16),
            CooliTextField(
              controller: adjustController,
              hintText: 'Adjusted quote in ₹',
              keyboardType: TextInputType.number,
              prefixIcon: const Icon(Icons.currency_rupee_rounded, color: AppColors.primaryBlue),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            onPressed: () {
              final newAmount = double.tryParse(adjustController.text.trim());
              if (newAmount != null) {
                ref.read(truckNotifierProvider.notifier).counterAgain(bid.id, newAmount);
                ref.read(truckNotifierProvider.notifier).approveBid(bid.id);
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('✓ Quote adjusted to ₹${newAmount.toInt()} and confirmed to shipper!'),
                    backgroundColor: AppColors.success,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
            child: const Text('CONFIRM & APPROVE', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final partner = ref.watch(partnerNotifierProvider).partner;
    final isFleetOwner = partner.role == PartnerRole.fleetOwner;
    final isTruckDriver = partner.role == PartnerRole.truckDriver;

    final truckState = ref.watch(truckNotifierProvider);
    final allBids = truckState.bids;

    final pendingApprovalCount =
        allBids.where((b) => b.status == BidStatus.pendingFleetApproval).length;
    final counterCount =
        allBids.where((b) => b.status == BidStatus.counterOfferReceived).length;

    final filteredBids = _selectedStatusFilter == null
        ? allBids
        : allBids.where((b) => b.status == _selectedStatusFilter).toList();

    return AppScaffold(
      header: BackHeader(
        title: isFleetOwner ? 'Fleet Bids & Approvals' : 'My Bids & Quotes',
        onBack: () => context.pop(),
      ),
      body: Column(
        children: [
          // Fleet Owner Pending Approvals Alert Banner
          if (isFleetOwner && pendingApprovalCount > 0)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 6),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFF59E0B)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.notifications_active_rounded,
                      color: Color(0xFFD97706), size: 24),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$pendingApprovalCount Driver Bid(s) Awaiting Approval',
                          style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF92400E),
                              fontSize: 13),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Drivers proposed quotes. Review and confirm below to send to shippers.',
                          style: TextStyle(
                              color: Color(0xFF78350F), fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      setState(() => _selectedStatusFilter =
                          BidStatus.pendingFleetApproval);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFD97706),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text('REVIEW',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            )
          else if (isTruckDriver)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 6),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFEDE9FE),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFC4B5FD)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.shield_outlined,
                      color: Color(0xFF6D28D9), size: 24),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Truck Driver Mode: You can submit bids. Only your Fleet Owner has authority to confirm bids and counter offers.',
                      style: TextStyle(
                          color: Color(0xFF5B21B6),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),

          // Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              children: [
                if (isFleetOwner) ...[
                  FilterChipWidget(
                    label: 'All Bids',
                    isSelected: _selectedStatusFilter == null,
                    onTap: () => setState(() => _selectedStatusFilter = null),
                  ),
                  const SizedBox(width: 8),
                  FilterChipWidget(
                    label: 'Accepted',
                    isSelected: _selectedStatusFilter == BidStatus.accepted,
                    onTap: () => setState(
                        () => _selectedStatusFilter = BidStatus.accepted),
                  ),
                  const SizedBox(width: 8),
                  FilterChipWidget(
                    label: 'Rejected',
                    isSelected: _selectedStatusFilter == BidStatus.rejected,
                    onTap: () => setState(
                        () => _selectedStatusFilter = BidStatus.rejected),
                  ),
                ] else ...[
                  if (isTruckDriver) ...[
                    FilterChipWidget(
                      label: 'Awaiting Fleet Approval',
                      isSelected: _selectedStatusFilter ==
                          BidStatus.pendingFleetApproval,
                      onTap: () => setState(() => _selectedStatusFilter =
                          BidStatus.pendingFleetApproval),
                    ),
                    const SizedBox(width: 8),
                  ],
                  FilterChipWidget(
                    label: 'All Bids',
                    isSelected: _selectedStatusFilter == null,
                    onTap: () => setState(() => _selectedStatusFilter = null),
                  ),
                  const SizedBox(width: 8),
                  FilterChipWidget(
                    label: counterCount > 0
                        ? 'Counter Received ($counterCount)'
                        : 'Counter Received',
                    isSelected:
                        _selectedStatusFilter == BidStatus.counterOfferReceived,
                    onTap: () => setState(() => _selectedStatusFilter =
                        BidStatus.counterOfferReceived),
                  ),
                  const SizedBox(width: 8),
                  FilterChipWidget(
                    label: 'Active with Shipper',
                    isSelected: _selectedStatusFilter == BidStatus.active,
                    onTap: () =>
                        setState(() => _selectedStatusFilter = BidStatus.active),
                  ),
                  const SizedBox(width: 8),
                  FilterChipWidget(
                    label: 'Accepted',
                    isSelected: _selectedStatusFilter == BidStatus.accepted,
                    onTap: () => setState(
                        () => _selectedStatusFilter = BidStatus.accepted),
                  ),
                  const SizedBox(width: 8),
                  FilterChipWidget(
                    label: 'Rejected',
                    isSelected: _selectedStatusFilter == BidStatus.rejected,
                    onTap: () => setState(
                        () => _selectedStatusFilter = BidStatus.rejected),
                  ),
                ],
              ],
            ),
          ),

          // Bid Cards List
          Expanded(
            child: truckState.isLoading && filteredBids.isEmpty
                ? const LoadingState(message: 'Loading fleet bids...')
                : RefreshIndicator(
                    onRefresh: () =>
                        ref.read(truckNotifierProvider.notifier).loadBids(),
                    child: filteredBids.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: [
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                  minHeight:
                                      MediaQuery.of(context).size.height * 0.5,
                                ),
                                child: const Center(
                                  child: EmptyState(
                                    icon: Icons.gavel_outlined,
                                    title: 'No Bids Found',
                                    message:
                                        'There are no bidding records under this filter.',
                                  ),
                                ),
                              ),
                            ],
                          )
                        : ListView.separated(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16.0, vertical: 12.0),
                            itemCount: filteredBids.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final item = filteredBids[index];
                              return CooliBidCard(
                                bid: item,
                                isFleetOwner: isFleetOwner,
                                isTruckDriver: isTruckDriver,
                                onApproveBid: () {
                                  ref
                                      .read(truckNotifierProvider.notifier)
                                      .approveBid(item.id);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                          '✓ Approved rate quote of ₹${item.yourBidAmount.toInt()}! Submitted to shipper.'),
                                      backgroundColor: AppColors.success,
                                    ),
                                  );
                                },
                                onRejectBid: () {
                                  ref
                                      .read(truckNotifierProvider.notifier)
                                      .rejectBid(item.id,
                                          reason: 'Declined by Fleet Owner.');
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text('Bid declined.')),
                                  );
                                },
                                onAdjustBid: () => _showAdjustDialog(item),
                                onAcceptCounter: () {
                                  ref
                                      .read(truckNotifierProvider.notifier)
                                      .acceptCounterOffer(item.id);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                          '✓ Counter offer accepted! Load confirmed for vehicle ${item.vehicleNumber ?? ''}.'),
                                      backgroundColor: AppColors.success,
                                    ),
                                  );
                                },
                                onRejectCounter: () {
                                  ref
                                      .read(truckNotifierProvider.notifier)
                                      .rejectCounterOffer(item.id);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content:
                                            Text('Counter offer rejected.')),
                                  );
                                },
                                onCounterAgain: () => _showCounterDialog(item),
                                onViewBidStatus: ((isFleetOwner ||
                                            isTruckDriver) &&
                                        _selectedStatusFilter == null)
                                    ? () => showBidStatusDetailsSheet(
                                        context, ref, item)
                                    : null,
                              );
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }
}
