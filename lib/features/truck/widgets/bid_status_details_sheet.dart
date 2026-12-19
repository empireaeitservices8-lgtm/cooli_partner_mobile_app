import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/cooli_buttons.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../models/api/api_models.dart';
import '../../../models/models.dart';
import '../../../providers/providers.dart';

class _BidStatusSheetData {
  final FleetBidDetailsResponse? bidDetails;
  final TruckLoad? load;

  const _BidStatusSheetData({this.bidDetails, this.load});
}

String _formatSnakeLabel(String raw) {
  return raw
      .trim()
      .split('_')
      .where((p) => p.isNotEmpty)
      .map((p) => '${p[0].toUpperCase()}${p.substring(1).toLowerCase()}')
      .join(' ');
}

(String, BadgeType) _resolveStatusPresentation(
  Bid bid, {
  String? overrideRawStatus,
}) {
  final raw = (overrideRawStatus ?? bid.rawStatus ?? '').trim().toLowerCase();
  if (raw == 'accepted' || raw == 'approved' || raw == 'booked') {
    return ('Accepted', BadgeType.success);
  }
  if (raw == 'rejected' || raw == 'declined') {
    return ('Rejected', BadgeType.error);
  }
  if (raw == 'expired' || raw == 'cancelled') {
    return ('Expired', BadgeType.neutral);
  }
  if (raw == 'counter_offer' || raw == 'countered') {
    return ('Counter Offer', BadgeType.warning);
  }
  if (raw == 'pending_fleet_approval') {
    return ('Approval Needed', BadgeType.warning);
  }
  if (raw == 'pending') {
    return ('Pending', BadgeType.info);
  }
  return switch (bid.status) {
    BidStatus.accepted => ('Accepted', BadgeType.success),
    BidStatus.rejected => ('Rejected', BadgeType.error),
    BidStatus.expired => ('Expired', BadgeType.neutral),
    BidStatus.counterOfferReceived => ('Counter Offer', BadgeType.warning),
    BidStatus.pendingFleetApproval => ('Approval Needed', BadgeType.warning),
    BidStatus.active =>
      (raw == 'pending' ? 'Pending' : 'Active with Shipper', BadgeType.info),
  };
}

String _formatPickupDateTime({
  FleetBidDetailsResponse? bidDetails,
  TruckLoad? load,
}) {
  final directDt = bidDetails?.pickupDatetime.trim() ?? '';
  if (directDt.isNotEmpty) {
    final parsed = DateTime.tryParse(directDt);
    if (parsed != null) {
      final hasTime = directDt.contains('T') || directDt.contains(':');
      return hasTime
          ? DateFormat('dd MMM yyyy, hh:mm a').format(parsed)
          : DateFormat('dd MMM yyyy').format(parsed);
    }
    return directDt;
  }

  final dateStr = load?.pickupDate?.trim() ?? '';
  if (dateStr.isEmpty) return '—';
  final timeStr = load?.pickupTime?.trim() ?? '';
  final combined = timeStr.isNotEmpty ? '${dateStr}T$timeStr' : dateStr;
  final parsed = DateTime.tryParse(combined);
  if (parsed != null) {
    return timeStr.isNotEmpty
        ? DateFormat('dd MMM yyyy, hh:mm a').format(parsed)
        : DateFormat('dd MMM yyyy').format(parsed);
  }
  return timeStr.isNotEmpty ? '$dateStr, $timeStr' : dateStr;
}

String _formatAmount({
  FleetBidDetailsResponse? bidDetails,
  TruckLoad? load,
  required Bid bid,
}) {
  final numFmt = NumberFormat('#,##0', 'en_IN');
  final rawDetailsAmount = bidDetails?.amount.trim() ?? '';
  if (rawDetailsAmount.isNotEmpty) {
    final parsedAmount = double.tryParse(rawDetailsAmount);
    if (parsedAmount != null && parsedAmount > 0) {
      return '₹ ${numFmt.format(parsedAmount.round())}';
    }
    return rawDetailsAmount;
  }

  final minFare = (load != null && load.customerOfferedPrice > 0)
      ? load.customerOfferedPrice
      : bid.yourBidAmount;
  final maxFare = load?.expectedFareMax;
  if (minFare <= 0) return '—';
  if (maxFare != null && maxFare > minFare) {
    return '₹ ${numFmt.format(minFare.round())} – ${numFmt.format(maxFare.round())}';
  }
  return '₹ ${numFmt.format(minFare.round())}';
}

Future<_BidStatusSheetData> _loadBidStatusSheetData(
  WidgetRef ref,
  Bid bid,
  TruckLoad? matchedCached,
) async {
  final api = ref.read(driverApiRepositoryProvider);
  FleetBidDetailsResponse? bidDetails;
  if (bid.id.trim().isNotEmpty) {
    try {
      bidDetails = await api.getFleetBidDetails(bid.id);
    } catch (_) {}
  }
  if (bidDetails != null) {
    return _BidStatusSheetData(bidDetails: bidDetails, load: matchedCached);
  }
  if (matchedCached != null) {
    return _BidStatusSheetData(load: matchedCached);
  }
  if (bid.loadId.isNotEmpty) {
    final apiLoad = await api.getLoadById(bid.loadId);
    return _BidStatusSheetData(load: apiLoad?.toTruckLoad());
  }
  return const _BidStatusSheetData();
}

Widget _buildRequirementInfoCard({
  required IconData icon,
  required String label,
  required String value,
}) {
  return Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.cardBorder),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: AppColors.infoLight,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 19, color: AppColors.primaryBlue),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textSecondary,
                  fontSize: 11.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.body.copyWith(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Shows the Fleet Bid Status Details modal bottom sheet for [bid].
void showBidStatusDetailsSheet(
  BuildContext context,
  WidgetRef ref,
  Bid bid,
) {
  final cachedLoads = ref.read(truckNotifierProvider).loads;
  final matchedCached = bid.loadDetails ??
      cachedLoads.where((l) {
        if (l.id == bid.loadId) return true;
        return bid.loadTitle.isNotEmpty && l.loadCode == bid.loadTitle;
      }).firstOrNull;

  final Future<_BidStatusSheetData> detailsFuture =
      _loadBidStatusSheetData(ref, bid, matchedCached);

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.88,
        ),
        decoration: const BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
        child: FutureBuilder<_BidStatusSheetData>(
          future: detailsFuture,
          initialData: _BidStatusSheetData(load: matchedCached),
          builder: (ctx, snapshot) {
            final bidDetails = snapshot.data?.bidDetails;
            final resolvedLoad = snapshot.data?.load ?? matchedCached;
            final isWaiting =
                snapshot.connectionState == ConnectionState.waiting &&
                    bidDetails == null &&
                    resolvedLoad == null;
            final (statusLabel, badgeType) = _resolveStatusPresentation(
              bid,
              overrideRawStatus:
                  bidDetails?.status.trim().isNotEmpty == true
                      ? bidDetails!.status
                      : null,
            );

            final pickupText = bidDetails?.pickupLocation.trim().isNotEmpty == true
                ? bidDetails!.pickupLocation.trim()
                : (resolvedLoad?.pickupFullAddress?.trim().isNotEmpty == true
                    ? resolvedLoad!.pickupFullAddress!.trim()
                    : (resolvedLoad?.pickup.address.trim().isNotEmpty == true
                        ? resolvedLoad!.pickup.address.trim()
                        : (resolvedLoad?.pickup.title.trim().isNotEmpty == true
                            ? resolvedLoad!.pickup.title.trim()
                            : '—')));
            final dropText = bidDetails?.dropLocation.trim().isNotEmpty == true
                ? bidDetails!.dropLocation.trim()
                : (resolvedLoad?.dropFullAddress?.trim().isNotEmpty == true
                    ? resolvedLoad!.dropFullAddress!.trim()
                    : (resolvedLoad?.destination.address.trim().isNotEmpty ==
                            true
                        ? resolvedLoad!.destination.address.trim()
                        : (resolvedLoad?.destination.title.trim().isNotEmpty ==
                                true
                            ? resolvedLoad!.destination.title.trim()
                            : '—')));
            final materialText =
                bidDetails?.materialType.trim().isNotEmpty == true
                    ? bidDetails!.materialType.trim()
                    : (resolvedLoad?.material.trim().isNotEmpty == true
                        ? resolvedLoad!.material.trim()
                        : '—');
            final weightText =
                bidDetails?.loadWeight.trim().isNotEmpty == true
                    ? bidDetails!.loadWeight.trim()
                    : (resolvedLoad?.weightDescription.trim().isNotEmpty == true
                        ? resolvedLoad!.weightDescription.trim()
                        : '—');
            final truckTypeText =
                bidDetails?.truckType.trim().isNotEmpty == true
                    ? bidDetails!.truckType.trim()
                    : (resolvedLoad?.vehicleRequired.trim().isNotEmpty == true
                        ? resolvedLoad!.vehicleRequired.trim()
                        : (bid.truckType != null &&
                                bid.truckType!.trim().isNotEmpty
                            ? _formatSnakeLabel(bid.truckType!)
                            : '—'));
            final pickupDateTimeText = _formatPickupDateTime(
              bidDetails: bidDetails,
              load: resolvedLoad,
            );
            final fareBudgetText = _formatAmount(
              bidDetails: bidDetails,
              load: resolvedLoad,
              bid: bid,
            );
            final paymentMethodText = bidDetails != null
                ? (bidDetails.paymentMethod ?? '—')
                : (resolvedLoad?.paymentMethod?.trim().isNotEmpty == true
                    ? resolvedLoad!.paymentMethod!.trim()
                    : '—');

            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: AppColors.cardBorder,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Bid Status Details',
                          style: AppTextStyles.titleMedium.copyWith(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      StatusBadge(label: statusLabel, type: badgeType),
                    ],
                  ),
                  if (isWaiting) ...[
                    const SizedBox(height: 10),
                    const LinearProgressIndicator(minHeight: 2),
                  ],
                  const SizedBox(height: 14),
                  _buildRequirementInfoCard(
                    icon: Icons.location_on_outlined,
                    label: 'Pickup Location',
                    value: pickupText,
                  ),
                  _buildRequirementInfoCard(
                    icon: Icons.location_on_outlined,
                    label: 'Drop Location',
                    value: dropText,
                  ),
                  _buildRequirementInfoCard(
                    icon: Icons.inventory_2_outlined,
                    label: 'Material Type',
                    value: materialText,
                  ),
                  _buildRequirementInfoCard(
                    icon: Icons.scale_outlined,
                    label: 'Load Weight / Quantity',
                    value: weightText,
                  ),
                  _buildRequirementInfoCard(
                    icon: Icons.local_shipping_outlined,
                    label: 'Truck Type',
                    value: truckTypeText,
                  ),
                  _buildRequirementInfoCard(
                    icon: Icons.calendar_today_outlined,
                    label: 'Pickup Date & Time',
                    value: pickupDateTimeText,
                  ),
                  _buildRequirementInfoCard(
                    icon: Icons.currency_rupee_rounded,
                    label: 'Amount',
                    value: fareBudgetText,
                  ),
                  _buildRequirementInfoCard(
                    icon: Icons.payments_outlined,
                    label: 'Payment Method',
                    value: paymentMethodText,
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    child: CooliSecondaryButton(
                      label: 'CLOSE',
                      height: 44,
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    ),
  );
}
