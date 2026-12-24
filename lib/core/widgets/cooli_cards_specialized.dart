import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../../models/models.dart';
import 'cooli_card.dart';
import 'cooli_buttons.dart';
import 'status_badge.dart';
import 'info_rows.dart';
import 'illustrations.dart';
import 'selection_widgets.dart';

/// Interactive Job Card on Feed and Dashboard
class CooliJobCard extends StatefulWidget {
  final Job job;
  final dynamic Function()? onAccept;
  final dynamic Function()? onDecline;
  final VoidCallback? onDetails;
  final VoidCallback? onTap;
  final String? acceptLabel;
  final IconData? acceptIcon;
  final String? declineLabel;
  final String? detailsLabel;
  final bool? isAccepting;
  final bool? isDeclining;
  final bool isCompact;

  const CooliJobCard({
    super.key,
    required this.job,
    this.onAccept,
    this.onDecline,
    this.onDetails,
    this.onTap,
    this.acceptLabel,
    this.acceptIcon,
    this.declineLabel,
    this.detailsLabel,
    this.isAccepting,
    this.isDeclining,
    this.isCompact = false,
  });

  @override
  State<CooliJobCard> createState() => _CooliJobCardState();
}

class _CooliJobCardState extends State<CooliJobCard> {
  bool _internalAccepting = false;
  bool _internalDeclining = false;

  bool get _isAccepting => widget.isAccepting ?? _internalAccepting;
  bool get _isDeclining => widget.isDeclining ?? _internalDeclining;

  Future<void> _handleAccept() async {
    if (widget.onAccept == null || _isAccepting || _isDeclining) return;
    HapticFeedback.lightImpact();
    setState(() => _internalAccepting = true);
    try {
      final res = widget.onAccept!();
      if (res is Future) {
        await res;
      }
    } finally {
      if (mounted) {
        setState(() => _internalAccepting = false);
      }
    }
  }

  Future<void> _handleDecline() async {
    if (widget.onDecline == null || _isAccepting || _isDeclining) return;
    HapticFeedback.lightImpact();
    setState(() => _internalDeclining = true);
    try {
      final res = widget.onDecline!();
      if (res is Future) {
        await res;
      }
    } finally {
      if (mounted) {
        setState(() => _internalDeclining = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final job = widget.job;
    Color typeBg;
    Color typeFg;
    IconData typeIcon;

    switch (job.type) {
      case JobType.ride:
        typeBg = AppColors.infoLight;
        typeFg = AppColors.primaryBlue;
        typeIcon = Icons.local_taxi_rounded;
        break;
      case JobType.porter:
        typeBg = const Color(0xFFFEF3C7);
        typeFg = const Color(0xFFB45309);
        typeIcon = Icons.inventory_2_rounded;
        break;
      case JobType.truck:
        typeBg = const Color(0xFFDCFCE7);
        typeFg = AppColors.success;
        typeIcon = Icons.local_shipping_rounded;
        break;
    }

    final isCompactCard = widget.isCompact;
    final buttonHeight = isCompactCard ? 38.0 : 44.0;

    return CooliCard(
      onTap: widget.onTap,
      padding: EdgeInsets.all(isCompactCard ? 12 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Type Badge + Gross Fare
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: isCompactCard ? 8 : 10,
                    vertical: isCompactCard ? 3 : 4,
                  ),
                  decoration: BoxDecoration(
                    color: typeBg,
                    borderRadius: BorderRadius.circular(isCompactCard ? 8 : 10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(typeIcon, size: isCompactCard ? 12.5 : 14, color: typeFg),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          job.typeLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.captionBold.copyWith(
                            color: typeFg,
                            fontSize: isCompactCard ? 10.5 : 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Row(
                children: [
                  Text(
                    '₹${job.displayPrice.toStringAsFixed(0)}',
                    style: AppTextStyles.priceLarge.copyWith(
                      fontSize: isCompactCard ? 17.5 : 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Earn',
                    style: AppTextStyles.caption.copyWith(
                      fontSize: isCompactCard ? 11 : null,
                      color: AppColors.success,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: isCompactCard ? 10 : 14),

          // Route row (Pickup to Destination)
          RouteRow(
            pickup: job.pickup.title.split(',').first,
            destination: job.destination.title.split(',').first,
            distanceText: '${job.distanceKm} km',
            etaText: '${job.estimatedMinutes} min',
            isCompact: isCompactCard,
          ),

          if (job.packageDetails != null) ...[
            SizedBox(height: isCompactCard ? 8 : 12),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: isCompactCard ? 8 : 10,
                vertical: isCompactCard ? 4 : 6,
              ),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(isCompactCard ? 8 : 10),
              ),
              child: Text(
                job.packageDetails!,
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textPrimary,
                  fontSize: isCompactCard ? 11.5 : null,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],

          if (widget.onAccept != null ||
              widget.onDecline != null ||
              widget.onDetails != null) ...[
            SizedBox(height: isCompactCard ? 10 : 16),
            // Responsive Action Buttons
            LayoutBuilder(
              builder: (context, constraints) {
                final isCompact = constraints.maxWidth < 280;

                final acceptBtn = widget.onAccept != null
                    ? CooliPrimaryButton(
                        label: widget.acceptLabel ?? 'ACCEPT',
                        height: buttonHeight,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        icon: widget.acceptIcon ??
                            Icons.check_circle_outline_rounded,
                        isLoading: _isAccepting,
                        onPressed:
                            (_isAccepting || _isDeclining) ? null : _handleAccept,
                      )
                    : null;

                if (widget.onDecline == null && widget.onDetails == null) {
                  return SizedBox(
                    width: double.infinity,
                    child: acceptBtn!,
                  );
                }

                final secondaryBtn = widget.onDetails != null
                    ? CooliSecondaryButton(
                        label: widget.detailsLabel ?? 'DETAILS',
                        height: buttonHeight,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        icon: Icons.info_outline_rounded,
                        textColor: AppColors.primaryBlue,
                        onPressed: widget.onDetails,
                      )
                    : CooliSecondaryButton(
                        label: widget.declineLabel ?? 'DECLINE',
                        height: buttonHeight,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        textColor: AppColors.textSecondary,
                        isLoading: _isDeclining,
                        onPressed: (_isAccepting || _isDeclining)
                            ? null
                            : _handleDecline,
                      );

                if (acceptBtn == null) {
                  return SizedBox(
                    width: double.infinity,
                    child: secondaryBtn,
                  );
                }

                if (isCompact) {
                  // Stack vertically on narrow cards so buttons remain comfortable and responsive
                  return Column(
                    children: [
                      SizedBox(width: double.infinity, child: acceptBtn),
                      const SizedBox(height: 8),
                      SizedBox(width: double.infinity, child: secondaryBtn),
                    ],
                  );
                }

                return Row(
                  children: [
                    Expanded(
                      flex: 1,
                      child: secondaryBtn,
                    ),
                    SizedBox(width: isCompactCard ? 8 : 10),
                    Expanded(
                      flex: 1,
                      child: acceptBtn,
                    ),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

/// Large Earnings Card with Hero Gradient
class CooliEarningsCard extends StatelessWidget {
  final double totalEarnings;
  final double todayEarnings;
  final int completedTrips;
  final double onlineHours;
  final VoidCallback? onPayout;

  const CooliEarningsCard({
    super.key,
    required this.totalEarnings,
    required this.todayEarnings,
    required this.completedTrips,
    required this.onlineHours,
    this.onPayout,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "TODAY'S EARNINGS",
                style: AppTextStyles.captionBold.copyWith(
                  color: Colors.white.withOpacity(0.8),
                  letterSpacing: 1.0,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.trending_up_rounded, color: Color(0xFF6EE7B7), size: 14),
                    SizedBox(width: 4),
                    Text(
                      '+14% vs yesterday',
                      style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '₹${todayEarnings.toStringAsFixed(0)}',
            style: AppTextStyles.numberDisplayLarge.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildSubMetric('$completedTrips', 'Trips Completed'),
                Container(height: 24, width: 1, color: Colors.white.withOpacity(0.2)),
                _buildSubMetric('${onlineHours.toStringAsFixed(1)}h', 'Online Hours'),
                Container(height: 24, width: 1, color: Colors.white.withOpacity(0.2)),
                _buildSubMetric('₹${totalEarnings.toStringAsFixed(0)}', 'Total Balance'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubMetric(String val, String title) {
    return Column(
      children: [
        Text(
          val,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16),
        ),
        const SizedBox(height: 2),
        Text(
          title,
          style: TextStyle(color: Colors.white.withOpacity(0.75), fontSize: 11),
        ),
      ],
    );
  }
}

/// Bid Card for Truck Marketplace and History
class CooliBidCard extends StatelessWidget {
  final Bid bid;
  final bool isFleetOwner;
  final bool isTruckDriver;
  final VoidCallback? onApproveBid;
  final VoidCallback? onRejectBid;
  final VoidCallback? onAdjustBid;
  final VoidCallback? onAcceptCounter;
  final VoidCallback? onRejectCounter;
  final VoidCallback? onCounterAgain;
  final VoidCallback? onViewBidStatus;

  const CooliBidCard({
    super.key,
    required this.bid,
    this.isFleetOwner = false,
    this.isTruckDriver = false,
    this.onApproveBid,
    this.onRejectBid,
    this.onAdjustBid,
    this.onAcceptCounter,
    this.onRejectCounter,
    this.onCounterAgain,
    this.onViewBidStatus,
  });

  @override
  Widget build(BuildContext context) {
    return CooliCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  bid.loadTitle,
                  style: AppTextStyles.titleMedium.copyWith(fontSize: 16, fontWeight: FontWeight.w800),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              _buildBidBadge(bid.status),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            bid.routeSummary,
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary, fontSize: 13),
          ),

          // Driver & Vehicle Details (if bid was submitted by driver under fleet)
          if (bid.driverName != null || bid.vehicleNumber != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.person_pin_rounded, size: 16, color: AppColors.primaryBlue),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${bid.driverName ?? 'Driver'} • ${bid.vehicleNumber ?? 'Fleet Truck'}',
                      style: AppTextStyles.captionBold.copyWith(fontSize: 11.5, color: const Color(0xFF334155)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (bid.fleetName != null)
                    Text(
                      bid.fleetName!,
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF64748B)),
                    ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Customer Offer', style: AppTextStyles.caption),
                    const SizedBox(height: 2),
                    Text(
                      '₹${bid.customerOfferedPrice.toStringAsFixed(0)}',
                      style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      isFleetOwner && bid.status == BidStatus.pendingFleetApproval
                          ? 'Driver Proposed Bid'
                          : 'Your Bid',
                      style: AppTextStyles.caption,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '₹${bid.yourBidAmount.toStringAsFixed(0)}',
                      style: AppTextStyles.priceMedium.copyWith(
                        fontWeight: FontWeight.w900,
                        color: bid.status == BidStatus.pendingFleetApproval
                            ? const Color(0xFFD97706)
                            : AppColors.primaryBlue,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // PENDING FLEET APPROVAL STATE
          if (bid.status == BidStatus.pendingFleetApproval) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFF59E0B)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.shield_outlined, size: 18, color: Color(0xFFB45309)),
                      const SizedBox(width: 8),
                      Text(
                        isFleetOwner ? 'Driver Proposed Bid — Approval Required' : 'Awaiting Fleet Owner Approval',
                        style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF92400E), fontSize: 13),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isFleetOwner
                        ? 'Driver ${bid.driverName ?? 'Partner'} proposed ₹${bid.yourBidAmount.toStringAsFixed(0)}. As Fleet Owner, you can approve to submit to shipper or adjust rate.'
                        : 'Your bid of ₹${bid.yourBidAmount.toStringAsFixed(0)} is waiting for Fleet Owner review. Truck drivers can only make bids; only your Fleet Owner can confirm.',
                    style: const TextStyle(color: Color(0xFF78350F), fontSize: 12),
                  ),
                ],
              ),
            ),
            // Actions for Fleet Owner only!
            if (isFleetOwner) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: CooliSecondaryButton(
                      label: 'REJECT',
                      height: 40,
                      textColor: AppColors.error,
                      borderColor: AppColors.errorLight,
                      onPressed: onRejectBid,
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (onAdjustBid != null) ...[
                    Expanded(
                      child: CooliSecondaryButton(
                        label: 'ADJUST',
                        height: 40,
                        textColor: AppColors.primaryBlue,
                        onPressed: onAdjustBid,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    flex: onAdjustBid != null ? 1 : 2,
                    child: CooliPrimaryButton(
                      label: 'APPROVE BID',
                      height: 40,
                      backgroundColor: AppColors.success,
                      onPressed: onApproveBid,
                    ),
                  ),
                ],
              ),
            ],
          ],

          // COUNTER OFFER STATE
          if (bid.status == BidStatus.counterOfferReceived && bid.counterOfferAmount != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.accentOrange.withOpacity(0.5)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Shipper Counter Offer:',
                        style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF92400E)),
                      ),
                      Text(
                        '₹${bid.counterOfferAmount!.toStringAsFixed(0)}',
                        style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF92400E), fontSize: 17),
                      ),
                    ],
                  ),
                  if (bid.counterNote != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      bid.counterNote!,
                      style: const TextStyle(color: Color(0xFF78350F), fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            // Actions: Only Fleet Owner can confirm, counter, or reject!
            if (isFleetOwner || (!isTruckDriver && !isFleetOwner)) ...[
              Row(
                children: [
                  Expanded(
                    child: CooliSecondaryButton(
                      label: 'REJECT',
                      height: 40,
                      textColor: AppColors.error,
                      borderColor: AppColors.errorLight,
                      onPressed: onRejectCounter,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: CooliSecondaryButton(
                      label: 'COUNTER',
                      height: 40,
                      textColor: AppColors.primaryBlue,
                      onPressed: onCounterAgain,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: CooliPrimaryButton(
                      label: 'ACCEPT & CONFIRM',
                      height: 40,
                      backgroundColor: AppColors.success,
                      onPressed: onAcceptCounter,
                    ),
                  ),
                ],
              ),
            ] else if (isTruckDriver) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDE9FE),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFC4B5FD)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.lock_clock_rounded, size: 16, color: Color(0xFF6D28D9)),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Shipper sent a counter offer. Only Fleet Owner has authorization to accept or counter.',
                        style: TextStyle(color: Color(0xFF5B21B6), fontSize: 11.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],

          // ACTIVE CONFIRMED NOTICE
          if (bid.status == BidStatus.active) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.send_rounded, size: 14, color: AppColors.primaryBlue),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    bid.fleetApprovalNote ?? 'Submitted to shipper. Waiting for shipper confirmation.',
                    style: AppTextStyles.caption.copyWith(color: AppColors.primaryBlue, fontSize: 11.5),
                  ),
                ),
              ],
            ),
          ],

          // ACCEPTED NOTICE
          if (bid.status == BidStatus.accepted) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.check_circle_rounded, size: 14, color: AppColors.success),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    ' Accepted! Load booked for your vehicle.',
                    style: AppTextStyles.captionBold.copyWith(color: AppColors.success, fontSize: 11.5),
                  ),
                ),
              ],
            ),
          ],
          if (onViewBidStatus != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: CooliSecondaryButton(
                label: 'VIEW BID STATUS',
                height: 40,
                icon: Icons.visibility_outlined,
                onPressed: onViewBidStatus,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBidBadge(BidStatus status) {
    switch (status) {
      case BidStatus.pendingFleetApproval:
        return StatusBadge(
          label: isFleetOwner ? 'Approval Needed' : 'Pending Fleet',
          type: BadgeType.warning,
        );
      case BidStatus.active:
        return StatusBadge(label: 'Active with Shipper', type: BadgeType.info);
      case BidStatus.counterOfferReceived:
        return StatusBadge(label: 'Counter Offer', type: BadgeType.warning);
      case BidStatus.accepted:
        return StatusBadge.verified('Accepted');
      case BidStatus.rejected:
        return StatusBadge.rejected('Rejected');
      case BidStatus.expired:
        return StatusBadge.expired('Expired');
    }
  }
}

/// Vehicle Card (Tata Ace, Bolero, etc.)
class CooliVehicleCard extends StatelessWidget {
  final Vehicle vehicle;
  final VoidCallback onViewDetails;
  final VoidCallback? onSetActive;
  final bool isFleetView;
  final VoidCallback? onAssignDriver;
  final VoidCallback? onDelete;

  const CooliVehicleCard({
    super.key,
    required this.vehicle,
    required this.onViewDetails,
    this.onSetActive,
    this.isFleetView = false,
    this.onAssignDriver,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return CooliCard(
      onTap: onViewDetails,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              VehicleIllustration(type: vehicle.type, size: 70),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            vehicle.makeModel,
                            style: AppTextStyles.titleMedium.copyWith(fontSize: 16, fontWeight: FontWeight.w800),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (vehicle.isActive)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.successLight,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'ACTIVE',
                                  style: AppTextStyles.captionBold.copyWith(
                                    color: AppColors.success,
                                    fontSize: 10,
                                  ),
                                ),
                              ),
                            if (onDelete != null) ...[
                              const SizedBox(width: 6),
                              InkWell(
                                onTap: onDelete,
                                borderRadius: BorderRadius.circular(8),
                                child: Container(
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    color: AppColors.error.withOpacity(0.08),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 15,
                                    color: AppColors.error,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      vehicle.registrationNumber,
                      style: AppTextStyles.captionBold.copyWith(
                        color: AppColors.primaryBlue,
                        fontSize: 13,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        AppChip(
                          label: vehicle.capacity,
                          icon: Icons.fitness_center_rounded,
                        ),
                        AppChip(
                          label: vehicle.fuelType,
                          icon: Icons.local_gas_station_rounded,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          StatusBadge.verified(
                            vehicle.verificationState == VehicleVerificationState.verified
                                ? 'Verified'
                                : 'Pending Review',
                            true,
                          ),
                          GestureDetector(
                            onTap: onViewDetails,
                            child: Text(
                              'VIEW DETAILS →',
                              style: AppTextStyles.captionBold.copyWith(
                                color: AppColors.primaryBlue,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Fleet Driver Assignment Section
          if (vehicle.assignedDriverName != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.account_circle_rounded, size: 18, color: AppColors.primaryBlue),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Driver: ${vehicle.assignedDriverName}',
                          style: AppTextStyles.captionBold.copyWith(fontSize: 12, color: const Color(0xFF1E293B)),
                        ),
                        if (vehicle.assignedDriverPhone != null || vehicle.driverStatus != null)
                          Text(
                            '${vehicle.assignedDriverPhone ?? ''} • ${vehicle.driverStatus ?? 'Active'}',
                            style: AppTextStyles.caption.copyWith(fontSize: 10.5, color: const Color(0xFF64748B)),
                          ),
                      ],
                    ),
                  ),
                  if (isFleetView && onAssignDriver != null)
                    GestureDetector(
                      onTap: onAssignDriver,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlue.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'Change',
                          style: TextStyle(
                            color: AppColors.primaryBlue,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ] else if (isFleetView) ...[
            const SizedBox(height: 12),
            // GestureDetector(
            //   onTap: onAssignDriver,
            //   child: Container(
            //     padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            //     decoration: BoxDecoration(
            //       color: const Color(0xFFFFFBEB),
            //       borderRadius: BorderRadius.circular(10),
            //       border: Border.all(color: const Color(0xFFFCD34D)),
            //     ),
            //     child: Row(
            //       children: [
            //         const Icon(Icons.person_add_rounded, size: 18, color: Color(0xFFD97706)),
            //         const SizedBox(width: 8),
            //         const Expanded(
            //           child: Text(
            //             'No Driver Assigned — Unassigned Fleet Vehicle',
            //             style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF92400E)),
            //           ),
            //         ),
            //         if (onAssignDriver != null)
            //           Container(
            //             padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            //             decoration: BoxDecoration(
            //               color: const Color(0xFFD97706),
            //               borderRadius: BorderRadius.circular(6),
            //             ),
            //             child: const Text(
            //               '+ Assign',
            //               style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
            //             ),
            //           ),
            //       ],
            //     ),
            //   ),
            // ),
          ],
        ],
      ),
    );
  }
}

/// Document Card (DL, RC, Insurance, etc.)
class CooliDocumentCard extends StatelessWidget {
  final PartnerDocument document;
  final VoidCallback onUploadOrView;

  const CooliDocumentCard({
    super.key,
    required this.document,
    required this.onUploadOrView,
  });

  @override
  Widget build(BuildContext context) {
    return CooliCard(
      onTap: onUploadOrView,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.infoLight,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.description_outlined, color: AppColors.primaryBlue, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  document.title,
                  style: AppTextStyles.titleMedium.copyWith(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                if (document.documentNumber.trim().isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    'No: ${document.documentNumber}',
                    style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                  ),
                ],
                if (document.expiryDate != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Expires: ${DateFormat('dd MMM yyyy').format(document.expiryDate!)}',
                    style: AppTextStyles.caption.copyWith(fontSize: 11, color: AppColors.textTertiary),
                  ),
                ],
              ],
            ),
          ),
          _buildStatus(document.status),
        ],
      ),
    );
  }

  Widget _buildStatus(DocumentStatus status) {
    switch (status) {
      case DocumentStatus.verified:
        return StatusBadge.verified();
      case DocumentStatus.pending:
        return StatusBadge.pending();
      case DocumentStatus.expired:
        return StatusBadge.expired();
      case DocumentStatus.rejected:
        return StatusBadge.rejected();
    }
  }
}

/// Notification Item Card
class CooliNotificationCard extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback onTap;

  const CooliNotificationCard({
    super.key,
    required this.notification,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return CooliCard(
      onTap: onTap,
      backgroundColor: notification.isRead ? Colors.white : const Color(0xFFF0F7FF),
      border: Border.all(
        color: notification.isRead ? AppColors.cardBorder : AppColors.primaryBlue.withOpacity(0.3),
        width: 1,
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _getCategoryBg(notification.category),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              _getCategoryIcon(notification.category),
              size: 20,
              color: _getCategoryFg(notification.category),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        notification.title,
                        style: AppTextStyles.body.copyWith(
                          fontWeight: notification.isRead ? FontWeight.w600 : FontWeight.w800,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (!notification.isRead)
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.primaryBlue,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  notification.message,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  DateFormat('hh:mm a · dd MMM').format(notification.timestamp),
                  style: AppTextStyles.caption.copyWith(color: AppColors.textTertiary, fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getCategoryBg(NotificationCategory c) {
    switch (c) {
      case NotificationCategory.payments:
        return const Color(0xFFDCFCE7);
      case NotificationCategory.jobs:
        return AppColors.infoLight;
      case NotificationCategory.documents:
        return const Color(0xFFFEF3C7);
      case NotificationCategory.promotions:
        return const Color(0xFFF3E8FF);
      case NotificationCategory.system:
        return AppColors.surfaceMuted;
    }
  }

  Color _getCategoryFg(NotificationCategory c) {
    switch (c) {
      case NotificationCategory.payments:
        return AppColors.success;
      case NotificationCategory.jobs:
        return AppColors.primaryBlue;
      case NotificationCategory.documents:
        return AppColors.accentOrangeDark;
      case NotificationCategory.promotions:
        return AppColors.secondaryPurple;
      case NotificationCategory.system:
        return AppColors.textSecondary;
    }
  }

  IconData _getCategoryIcon(NotificationCategory c) {
    switch (c) {
      case NotificationCategory.payments:
        return Icons.account_balance_wallet_rounded;
      case NotificationCategory.jobs:
        return Icons.local_shipping_rounded;
      case NotificationCategory.documents:
        return Icons.verified_rounded;
      case NotificationCategory.promotions:
        return Icons.campaign_rounded;
      case NotificationCategory.system:
        return Icons.info_outline_rounded;
    }
  }
}

/// Truck Load Marketplace Card
class CooliLoadCard extends StatelessWidget {
  final TruckLoad load;
  final VoidCallback? onAccept;
  final VoidCallback onBid;
  final VoidCallback? onCall;
  final VoidCallback? onTap;
  final bool showTruckType;
  final bool showNextArrow;
  final bool isCompact;

  const CooliLoadCard({
    super.key,
    required this.load,
    this.onAccept,
    required this.onBid,
    this.onCall,
    this.onTap,
    this.showTruckType = true,
    this.showNextArrow = true,
    this.isCompact = false,
  });

  String _resolveLocationLabel(LocationPoint point) {
    final addr = point.address.trim();
    if (addr.isNotEmpty) return addr;
    return point.title.trim();
  }

  String _formatPickupDateTime() {
    final dateStr = load.pickupDate?.trim() ?? '';
    final timeStr = load.pickupTime?.trim() ?? '';
    if (dateStr.isEmpty && timeStr.isEmpty) return '—';
    final combined = timeStr.isNotEmpty ? '${dateStr}T$timeStr' : dateStr;
    final parsed = DateTime.tryParse(combined);
    if (parsed != null) {
      return timeStr.isNotEmpty
          ? DateFormat('dd MMM yyyy, hh:mm a').format(parsed)
          : DateFormat('dd MMM yyyy').format(parsed);
    }
    return [dateStr, timeStr].where((s) => s.isNotEmpty).join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final hasFareRange = load.expectedFareMax != null &&
        load.expectedFareMax! > load.customerOfferedPrice;
    final hasLoadCode = load.loadCode != null && load.loadCode!.trim().isNotEmpty;
    final hasTruckType =
        showTruckType && load.vehicleRequired.trim().isNotEmpty;
    final pickupDateTimeText = _formatPickupDateTime();
    final paymentMethodText =
        (load.paymentMethod != null && load.paymentMethod!.trim().isNotEmpty)
            ? load.paymentMethod!.trim()
            : '—';

    final double sectionGap = isCompact ? 9 : 14;
    final double routeFontSize = isCompact ? 14 : 15.5;
    final double buttonHeight = isCompact ? 38 : 44;

    return CooliCard(
      onTap: onTap,
      padding: EdgeInsets.all(isCompact ? 12 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Route Timeline + Right Chevron Circle
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  SizedBox(height: isCompact ? 2 : 3),
                  _buildHollowCircle(AppColors.success),
                  _buildDashedConnector(),
                  _buildHollowCircle(AppColors.error),
                ],
              ),
              SizedBox(width: isCompact ? 10 : 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _resolveLocationLabel(load.pickup),
                      style: AppTextStyles.titleMedium.copyWith(
                        fontSize: routeFontSize,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: isCompact ? 10 : 16),
                    Text(
                      _resolveLocationLabel(load.destination),
                      style: AppTextStyles.titleMedium.copyWith(
                        fontSize: routeFontSize,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (showNextArrow) ...[
                const SizedBox(width: 10),
                InkWell(
                  onTap: onTap,
                  customBorder: const CircleBorder(),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.cardBorder, width: 1),
                    ),
                    child: const Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                ),
              ],
            ],
          ),

          SizedBox(height: sectionGap),

          // Truck Type Section (shown when backend provides a truck type)
          if (hasTruckType) ...[
            Text(
              'Truck Type',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
          ],
          Wrap(
            spacing: isCompact ? 12 : 16,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (hasTruckType)
                _buildSpecItem(
                  icon: Icons.local_shipping_outlined,
                  label: load.vehicleRequired.trim(),
                ),
              _buildSpecItem(
                icon: Icons.scale_outlined,
                label: load.weightDescription,
              ),
              _buildSpecItem(
                icon: Icons.route_outlined,
                label: '${load.distanceKm} km',
              ),
            ],
          ),

          if (isCompact) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Divider(
                height: 1,
                thickness: 0.7,
                color: AppColors.cardBorder,
              ),
            ),
          ] else
            SizedBox(height: sectionGap),

          // 2-Column Details Grid (Contents from current card)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildMetaField(
                  label: 'Material Type',
                  value: load.material,
                ),
              ),
              if (hasLoadCode) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: _buildMetaField(
                    label: 'Load ID',
                    value: load.loadCode!.trim(),
                  ),
                ),
              ],
            ],
          ),

          SizedBox(height: isCompact ? 8 : 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: _buildMetaField(
                  label: 'Pickup Date & Time',
                  value: pickupDateTimeText,
                  maxLines: 2,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: _buildMetaField(
                  label: 'Payment Method',
                  value: paymentMethodText,
                ),
              ),
            ],
          ),

          SizedBox(height: sectionGap),

          // Rate / Expected Fare Section
          if (isCompact)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Text(
                    hasFareRange ? 'Expected Fare' : 'Rate',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              '₹${load.customerOfferedPrice.toStringAsFixed(0)}',
                              style: AppTextStyles.priceLarge.copyWith(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            if (hasFareRange)
                              Text(
                                ' - ₹${load.expectedFareMax!.toStringAsFixed(0)}',
                                maxLines: 1,
                                style: AppTextStyles.body.copyWith(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            )
          else ...[
            Text(
              hasFareRange ? 'Expected Fare' : 'Rate',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 3),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  '₹${load.customerOfferedPrice.toStringAsFixed(0)}',
                  style: AppTextStyles.priceLarge.copyWith(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (hasFareRange)
                  Flexible(
                    child: Text(
                      ' - ₹${load.expectedFareMax!.toStringAsFixed(0)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.body.copyWith(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
              ],
            ),
          ],

          SizedBox(height: isCompact ? 10 : 14),

          // Existing Action Buttons
          Row(
            children: [
              if (onCall != null) ...[
                Expanded(
                  child: CooliSecondaryButton(
                    label: 'CALL',
                    height: buttonHeight,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    icon: Icons.call_rounded,
                    textColor: AppColors.success,
                    borderColor: AppColors.success.withOpacity(0.45),
                    onPressed: onCall,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: CooliSecondaryButton(
                  label: 'BID',
                  height: buttonHeight,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  icon: Icons.gavel_rounded,
                  onPressed: onBid,
                ),
              ),
              if (onAccept != null) ...[
                SizedBox(width: onCall != null ? 8 : 10),
                Expanded(
                  child: CooliPrimaryButton(
                    label: 'ACCEPT',
                    height: buttonHeight,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    icon: Icons.check_circle_outline_rounded,
                    onPressed: onAccept,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHollowCircle(Color color) {
    final size = isCompact ? 10.0 : 12.0;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: color, width: isCompact ? 2.0 : 2.5),
      ),
    );
  }

  Widget _buildDashedConnector() {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: isCompact ? 1.5 : 2),
      child: Column(
        children: List.generate(
          isCompact ? 3 : 4,
          (_) => Container(
            width: 1.5,
            height: isCompact ? 2.5 : 3,
            margin: EdgeInsets.symmetric(vertical: isCompact ? 0.9 : 1.2),
            color: AppColors.textTertiary,
          ),
        ),
      ),
    );
  }

  Widget _buildSpecItem({
    required IconData icon,
    required String label,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: isCompact ? 15 : 17,
          color: AppColors.textSecondary,
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.body.copyWith(
              fontSize: isCompact ? 12.5 : 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMetaField({
    required String label,
    required String value,
    Color? valueColor,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.caption.copyWith(
            color: AppColors.textSecondary,
            fontSize: isCompact ? 11 : 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        SizedBox(height: isCompact ? 1.5 : 3),
        Text(
          value,
          maxLines: maxLines,
          overflow:
              maxLines > 1 ? TextOverflow.visible : TextOverflow.ellipsis,
          style: AppTextStyles.body.copyWith(
            fontSize: isCompact ? 12.5 : 14,
            fontWeight: FontWeight.w700,
            color: valueColor ?? AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
