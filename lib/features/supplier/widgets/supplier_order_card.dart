import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/cooli_card.dart';
import '../../../models/models.dart';
import '../../../providers/supplier_provider.dart';

class SupplierOrderCard extends ConsumerWidget {
  final SupplierOrder order;
  final VoidCallback onTap;
  final bool isAdminMode;

  const SupplierOrderCard({
    super.key,
    required this.order,
    required this.onTap,
    this.isAdminMode = false,
  });

  void _showSupplierConfirmDialog(BuildContext context, WidgetRef ref) {
    final noteController = TextEditingController(
      text: 'Stock verified and reserved at warehouse. Ready for Admin dispatch approval.',
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Color(0xFF0D9488)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Confirm Order ${order.id}',
                style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Confirming this order locks the inventory for ${order.customerBusinessName}. It will then be forwarded to COOLI Admin for final logistics & invoice approval.',
              style: AppTextStyles.bodySmall,
            ),
            const SizedBox(height: 14),
            Text('Supplier Note / Warehouse Depot:',
                style: AppTextStyles.captionBold.copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: 6),
            TextField(
              controller: noteController,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: 'Enter dispatch readiness or stock notes...',
                hintStyle: AppTextStyles.caption,
                filled: true,
                fillColor: AppColors.surfaceMuted,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppColors.cardBorder),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0D9488),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () async {
              Navigator.of(ctx).pop();
              final success = await ref
                  .read(supplierNotifierProvider.notifier)
                  .confirmOrderBySupplier(order.id, note: noteController.text.trim());
              if (success && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('✓ Order ${order.id} confirmed by Supplier! Forwarded to Admin for approval.'),
                    backgroundColor: const Color(0xFF0D9488),
                  ),
                );
              }
            },
            child: const Text('CONFIRM ORDER',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showAdminApproveDialog(BuildContext context, WidgetRef ref) {
    final noteController = TextEditingController(
      text: 'Commercial credit and GST invoice audit passed. Authorized for freight dispatch.',
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.verified_user_rounded, color: Color(0xFF059669)),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Admin Approval Option',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF059669).withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF059669).withOpacity(0.2)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.admin_panel_settings_rounded, color: Color(0xFF059669), size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Admin Authorization: Approves bulk supply release and schedules Cooli commercial truck carrier.',
                      style: TextStyle(fontSize: 11.5, color: Color(0xFF065F46), fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text('Admin Authorization Note:',
                style: AppTextStyles.captionBold.copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: 6),
            TextField(
              controller: noteController,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: 'Enter Admin authorization remarks...',
                hintStyle: AppTextStyles.caption,
                filled: true,
                fillColor: AppColors.surfaceMuted,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppColors.cardBorder),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF059669),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () async {
              Navigator.of(ctx).pop();
              final success = await ref
                  .read(supplierNotifierProvider.notifier)
                  .approveOrderByAdmin(
                    order.id,
                    adminNote: noteController.text.trim(),
                    approvedBy: 'Admin Operations HQ (Audit Verified)',
                  );
              if (success && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('✓ Order ${order.id} APPROVED by Admin! Ready for truck dispatch.'),
                    backgroundColor: const Color(0xFF059669),
                  ),
                );
              }
            },
            child: const Text('APPROVE AS ADMIN',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currency = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);
    final dateStr = DateFormat('dd MMM, hh:mm a').format(order.createdAt);

    return CooliCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Order Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0D9488).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.storefront_rounded, color: Color(0xFF0D9488), size: 18),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    order.id,
                    style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.w900, fontSize: 16),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: order.status.backgroundColor,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: order.status.color.withOpacity(0.4)),
                ),
                child: Text(
                  order.status.label.toUpperCase(),
                  style: TextStyle(
                    color: order.status.color,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Customer and Business details
          Row(
            children: [
              const Icon(Icons.business_rounded, size: 16, color: AppColors.textSecondary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  order.customerBusinessName,
                  style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w800),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              const Icon(Icons.person_outline_rounded, size: 16, color: AppColors.textTertiary),
              const SizedBox(width: 6),
              Text(
                '${order.customerName} • ${order.customerPhone}',
                style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 6),

          // Delivery Location
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.location_on_outlined, size: 16, color: AppColors.primaryBlue),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  order.deliveryAddress,
                  style: AppTextStyles.caption.copyWith(color: AppColors.textPrimary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Order Items Summary List
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.cardBorder.withOpacity(0.5)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${order.items.length} Order Item${order.items.length > 1 ? 's' : ''}:',
                      style: AppTextStyles.captionBold.copyWith(color: AppColors.textSecondary, fontSize: 11),
                    ),
                    Text(
                      order.paymentTerms,
                      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.primaryBlue),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ...order.items.take(2).map((item) => Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              '• ${item.quantity} ${item.unit} ${item.itemName}',
                              style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w600, fontSize: 11.5),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            currency.format(item.totalPrice),
                            style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w700, fontSize: 11.5),
                          ),
                        ],
                      ),
                    )),
                if (order.items.length > 2)
                  Text(
                    '+ ${order.items.length - 2} more items...',
                    style: AppTextStyles.caption.copyWith(color: AppColors.textTertiary, fontSize: 10.5),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Pricing & Urgency Bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Total Value (incl. GST):',
                      style: AppTextStyles.caption.copyWith(fontSize: 10, color: AppColors.textTertiary)),
                  Text(
                    currency.format(order.totalAmount),
                    style: AppTextStyles.titleMedium.copyWith(
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFF0D9488),
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  const Icon(Icons.access_time_rounded, size: 14, color: AppColors.textTertiary),
                  const SizedBox(width: 4),
                  Text(dateStr, style: AppTextStyles.caption.copyWith(fontSize: 11, color: AppColors.textTertiary)),
                ],
              ),
            ],
          ),

          // Dynamic Status / Action Section
          if (order.status == SupplierOrderStatus.pendingSupplierConfirmation) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.notification_important_rounded, size: 16, color: Color(0xFFB45309)),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Action Required: Supplier confirmation needed to reserve stock.',
                      style: TextStyle(fontSize: 11, color: Color(0xFF92400E), fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.check_circle_rounded, size: 18, color: Colors.white),
                    label: const Text('CONFIRM ORDER',
                        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: Colors.white)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0D9488),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () => _showSupplierConfirmDialog(context, ref),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.error),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                  ),
                  onPressed: () {
                    ref.read(supplierNotifierProvider.notifier).rejectOrderBySupplier(
                          order.id,
                          reason: 'Out of stock at supplier warehouse',
                        );
                  },
                  child: const Text('DECLINE', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                ),
              ],
            ),
          ] else if (order.status == SupplierOrderStatus.confirmedBySupplier) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFEDE9FE),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFC4B5FD)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.hourglass_top_rounded, size: 16, color: Color(0xFF6D28D9)),
                      SizedBox(width: 6),
                      Text(
                        'AWAITING ADMIN APPROVAL',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFF6D28D9)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    order.supplierNote ?? 'Stock reserved. Forwarded to Admin for commercial dispatch audit.',
                    style: const TextStyle(fontSize: 11, color: Color(0xFF5B21B6)),
                  ),
                ],
              ),
            ),
            if (isAdminMode) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.verified_user_rounded, size: 18, color: Colors.white),
                      label: const Text(
                        'APPROVE ORDER (ADMIN)',
                        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, color: Colors.white),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF059669),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                      ),
                      onPressed: () => _showAdminApproveDialog(context, ref),
                    ),
                  ),
                ],
              ),
            ],
          ] else if (order.status == SupplierOrderStatus.approvedByAdmin) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFD1FAE5),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF6EE7B7)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.check_circle_rounded, size: 16, color: Color(0xFF065F46)),
                          SizedBox(width: 6),
                          Text('ADMIN APPROVED ✓',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFF065F46))),
                        ],
                      ),
                      Text(order.adminApprovedBy ?? 'HQ Admin',
                          style: const TextStyle(fontSize: 9.5, color: Color(0xFF065F46))),
                    ],
                  ),
                  if (order.adminNote != null) ...[
                    const SizedBox(height: 4),
                    Text(order.adminNote!, style: const TextStyle(fontSize: 11, color: Color(0xFF047857))),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.local_shipping_rounded, size: 18, color: Colors.white),
                label: const Text('DISPATCH ORDER / TRUCK PICKUP',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                ),
                onPressed: () async {
                  await ref.read(supplierNotifierProvider.notifier).markDispatched(order.id);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('✓ Order ${order.id} marked as Dispatched!'),
                        backgroundColor: AppColors.primaryBlue,
                      ),
                    );
                  }
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

