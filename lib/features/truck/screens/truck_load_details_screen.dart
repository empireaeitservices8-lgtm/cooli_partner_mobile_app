import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/cooli_buttons.dart';
import '../../../core/widgets/cooli_card.dart';
import '../../../core/widgets/info_rows.dart';
import '../../../core/widgets/partner_map.dart';
import '../../../core/widgets/illustrations.dart';
import '../../../core/widgets/selection_widgets.dart';
import '../../../models/models.dart';
import '../../../providers/providers.dart';

class TruckLoadDetailsScreen extends ConsumerStatefulWidget {
  final TruckLoad load;

  const TruckLoadDetailsScreen({super.key, required this.load});

  @override
  ConsumerState<TruckLoadDetailsScreen> createState() =>
      _TruckLoadDetailsScreenState();
}

class _TruckLoadDetailsScreenState
    extends ConsumerState<TruckLoadDetailsScreen> {
  late bool _isAccepted;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _isAccepted = widget.load.status == TruckLoadStatus.booked ||
        widget.load.status == TruckLoadStatus.inTransit ||
        widget.load.status == TruckLoadStatus.delivered;
  }

  @override
  Widget build(BuildContext context) {
    final load = widget.load;
    final priceStr = load.customerOfferedPrice.toStringAsFixed(0);

    return AppScaffold(
      header: BackHeader(
        title: _isAccepted ? 'Accepted Freight Load' : 'Freight Load Specs',
        onBack: () => context.pop(),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Real Cargo Load Hero Photo
            Container(
              height: 180,
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                boxShadow: AppColors.cardShadow,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      load.material.toLowerCase().contains('apple')
                          ? 'assets/images/load_apples.jpg'
                          : 'assets/images/load_electronics.jpg',
                      fit: BoxFit.cover,
                    ),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withOpacity(0.65),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 12,
                      left: 14,
                      right: 14,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              load.material,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: _isAccepted
                                  ? AppColors.success
                                  : AppColors.primaryBlue,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _isAccepted ? 'ACCEPTED ✓' : load.weightDescription,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Hero Cargo Card
            CooliCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RealCargoImage(
                          materialName: load.material, width: 72, height: 72),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              load.material,
                              style: AppTextStyles.titleMedium.copyWith(
                                  fontWeight: FontWeight.w800, fontSize: 18),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                AppChip(
                                    label: load.weightDescription,
                                    icon: Icons.scale_rounded),
                                AppChip(
                                    label: load.vehicleRequired,
                                    icon: Icons.local_shipping_rounded),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24),

                  // Pricing Highlights
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _isAccepted ? 'Confirmed Load Price' : 'Shipper Offer',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.caption,
                            ),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                '₹$priceStr',
                                style: AppTextStyles.priceLarge.copyWith(fontSize: 24),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'Fair Market Rate',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.caption,
                            ),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text(
                                '₹${load.suggestedPrice.toStringAsFixed(0)}',
                                style: AppTextStyles.titleMedium.copyWith(
                                  color: AppColors.accentOrangeDark,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Route Map Preview
            PartnerMap(
              height: 180,
              pickup: load.pickup,
              destination: load.destination,
              distanceKm: load.distanceKm,
            ),
            const SizedBox(height: 16),

            // Specification Matrix
            CooliCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Transit Specifications',
                    style: AppTextStyles.titleMedium
                        .copyWith(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                  const SizedBox(height: 12),
                  InfoRow(
                      label: 'Distance',
                      value: '${load.distanceKm} km',
                      icon: Icons.straighten_rounded),
                  InfoRow(
                      label: 'Loading Facility',
                      value: load.loadingType,
                      icon: Icons.inventory_2_rounded),
                  InfoRow(
                    label: 'Target Delivery',
                    value: DateFormat('hh:mm a, dd MMM')
                        .format(load.deliveryDeadline),
                    icon: Icons.access_time_rounded,
                  ),
                  InfoRow(
                      label: 'Shipper',
                      value: load.shipperName,
                      icon: Icons.business_rounded),
                  if (load.notes != null) ...[
                    const Divider(height: 16),
                    Text('Shipper Handling Instructions:',
                        style: AppTextStyles.captionBold),
                    const SizedBox(height: 4),
                    Text(load.notes!, style: AppTextStyles.bodySmall),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Decision Buttons (ACCEPT vs BID) or Confirmed Dispatch Button
            if (_isAccepted)
              CooliPrimaryButton(
                label: 'ACCEPTED AT ₹$priceStr ✓ (READY FOR DISPATCH)',
                icon: Icons.check_circle_rounded,
                backgroundColor: AppColors.success,
                height: 52,
                onPressed: () => context.go('/home'),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: CooliSecondaryButton(
                      label: ref
                              .watch(truckNotifierProvider.notifier)
                              .hasBidForLoad(load)
                          ? 'BID SUBMITTED'
                          : 'PLACE BID',
                      icon: Icons.gavel_rounded,
                      height: 52,
                      onPressed: (_isSubmitting ||
                              ref
                                  .watch(truckNotifierProvider.notifier)
                                  .hasBidForLoad(load))
                          ? null
                          : () => context.push('/truck/bid', extra: load),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: CooliPrimaryButton(
                      label: 'ACCEPT (₹$priceStr)',
                      height: 52,
                      isLoading: _isSubmitting,
                      onPressed: _isSubmitting
                          ? null
                          : () async {
                              setState(() => _isSubmitting = true);
                              final res = await ref
                                  .read(truckNotifierProvider.notifier)
                                  .acceptLoad(load);
                              if (context.mounted) {
                                if (!res.success) {
                                  setState(() => _isSubmitting = false);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(res.message ??
                                          'Could not accept load. Please try again.'),
                                      backgroundColor: AppColors.error,
                                    ),
                                  );
                                  return;
                                }
                                setState(() {
                                  _isSubmitting = false;
                                  _isAccepted = true;
                                });
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      (res.message != null &&
                                              res.message!.isNotEmpty)
                                          ? res.message!
                                          : '✓ Accepted load at ₹$priceStr! Ready for dispatch.',
                                    ),
                                    backgroundColor: AppColors.success,
                                  ),
                                );
                              }
                            },
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
