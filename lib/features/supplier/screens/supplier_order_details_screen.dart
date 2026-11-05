import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/cooli_card.dart';
import '../../../core/widgets/info_rows.dart';
import '../../../models/models.dart';
import '../../../providers/supplier_provider.dart';

class SupplierOrderDetailsScreen extends ConsumerStatefulWidget {
  final SupplierOrder order;

  const SupplierOrderDetailsScreen({super.key, required this.order});

  @override
  ConsumerState<SupplierOrderDetailsScreen> createState() =>
      _SupplierOrderDetailsScreenState();
}

class _SupplierOrderDetailsScreenState
    extends ConsumerState<SupplierOrderDetailsScreen> {
  late SupplierOrder _currentOrder;

  @override
  void initState() {
    super.initState();
    _currentOrder = widget.order;
  }

  void _syncOrder(List<SupplierOrder> orders) {
    try {
      final found = orders.firstWhere((o) => o.id == _currentOrder.id);
      _currentOrder = found;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final supplierState = ref.watch(supplierNotifierProvider);
    _syncOrder(supplierState.orders);

    final currency =
        NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);
    final dateStr =
        DateFormat('dd MMM yyyy, hh:mm a').format(_currentOrder.createdAt);

    return AppScaffold(
      header: BackHeader(
        title: 'Order ${_currentOrder.id}',
        onBack: () => context.pop(),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status and ID Banner Card
            CooliCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _currentOrder.id,
                        style: AppTextStyles.titleMedium
                            .copyWith(fontWeight: FontWeight.w900, fontSize: 20),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: _currentOrder.status.backgroundColor,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: _currentOrder.status.color.withOpacity(0.4)),
                        ),
                        child: Text(
                          _currentOrder.status.label.toUpperCase(),
                          style: TextStyle(
                            color: _currentOrder.status.color,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text('Placed on: $dateStr',
                      style: AppTextStyles.caption
                          .copyWith(color: AppColors.textSecondary)),
                  const SizedBox(height: 14),

                  // Lifecycle Tracking Timeline
                  _buildOrderTimeline(),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Buyer & Delivery Card
            CooliCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Buyer & Delivery Details',
                    style: AppTextStyles.titleMedium
                        .copyWith(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                  const SizedBox(height: 12),
                  InfoRow(
                      label: 'Business Name',
                      value: _currentOrder.customerBusinessName),
                  if (_currentOrder.customerGstin != null)
                    InfoRow(
                        label: 'Buyer GSTIN',
                        value: _currentOrder.customerGstin!),
                  InfoRow(
                      label: 'Contact Person',
                      value: _currentOrder.customerName),
                  InfoRow(
                      label: 'Contact Mobile',
                      value: _currentOrder.customerPhone),
                  InfoRow(
                      label: 'Delivery Site',
                      value: _currentOrder.deliveryAddress),
                  InfoRow(
                      label: 'Assigned Carrier',
                      value: _currentOrder.assignedFreightType ??
                          'Heavy Commercial Truck'),
                  InfoRow(
                      label: 'Payment Terms',
                      value: _currentOrder.paymentTerms),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Material Items List
            CooliCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Ordered Materials (${_currentOrder.items.length})',
                        style: AppTextStyles.titleMedium
                            .copyWith(fontWeight: FontWeight.w800, fontSize: 16),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0D9488).withOpacity(0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text('WHOLESALE CATALOG',
                            style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0D9488))),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _currentOrder.items.length,
                    separatorBuilder: (_, __) => const Divider(height: 16),
                    itemBuilder: (context, index) {
                      final item = _currentOrder.items[index];
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceMuted,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.inventory_2_rounded,
                                size: 18, color: Color(0xFF0D9488)),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.itemName,
                                  style: AppTextStyles.bodyMedium
                                      .copyWith(fontWeight: FontWeight.w700),
                                ),
                                if (item.sku != null)
                                  Text(
                                    'SKU: ${item.sku}',
                                    style: AppTextStyles.caption.copyWith(
                                        color: AppColors.textTertiary,
                                        fontSize: 11),
                                  ),
                                Text(
                                  '${item.quantity} ${item.unit} × ${currency.format(item.unitPrice)}',
                                  style: AppTextStyles.caption.copyWith(
                                      color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            currency.format(item.totalPrice),
                            style: AppTextStyles.bodyMedium
                                .copyWith(fontWeight: FontWeight.w800),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Invoice Summary Card
            CooliCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Commercial Invoice Summary',
                    style: AppTextStyles.titleMedium
                        .copyWith(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                  const SizedBox(height: 12),
                  InfoRow(
                      label: 'Subtotal',
                      value: currency.format(_currentOrder.subtotal)),
                  InfoRow(
                      label: 'GST Tax (18% B2B Input)',
                      value: currency.format(_currentOrder.taxAmount)),
                  const Divider(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total Payable',
                        style: AppTextStyles.titleMedium
                            .copyWith(fontWeight: FontWeight.w900),
                      ),
                      Text(
                        currency.format(_currentOrder.totalAmount),
                        style: AppTextStyles.titleMedium.copyWith(
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF0D9488),
                          fontSize: 20,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Action Buttons
            if (_currentOrder.status ==
                SupplierOrderStatus.pendingSupplierConfirmation) ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.check_circle_rounded,
                      size: 20, color: Colors.white),
                  label: const Text('CONFIRM ORDER (SUPPLIER)',
                      style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                          color: Colors.white)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0D9488),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () async {
                    final success = await ref
                        .read(supplierNotifierProvider.notifier)
                        .confirmOrderBySupplier(_currentOrder.id);
                    if (success && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                              '✓ Order ${_currentOrder.id} confirmed by Supplier! Awaiting Admin approval.'),
                          backgroundColor: const Color(0xFF0D9488),
                        ),
                      );
                    }
                  },
                ),
              ),
            ] else if (_currentOrder.status ==
                SupplierOrderStatus.confirmedBySupplier) ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.verified_user_rounded,
                      size: 20, color: Colors.white),
                  label: const Text('APPROVE AS ADMIN (AUTHORIZATION)',
                      style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                          color: Colors.white)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF059669),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () async {
                    final success = await ref
                        .read(supplierNotifierProvider.notifier)
                        .approveOrderByAdmin(_currentOrder.id);
                    if (success && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                              '✓ Order ${_currentOrder.id} APPROVED by Admin! Ready for logistics dispatch.'),
                          backgroundColor: const Color(0xFF059669),
                        ),
                      );
                    }
                  },
                ),
              ),
            ] else if (_currentOrder.status ==
                SupplierOrderStatus.approvedByAdmin) ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.local_shipping_rounded,
                      size: 20, color: Colors.white),
                  label: const Text('DISPATCH ORDER / SCHEDULE TRUCK',
                      style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                          color: Colors.white)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () async {
                    final success = await ref
                        .read(supplierNotifierProvider.notifier)
                        .markDispatched(_currentOrder.id);
                    if (success && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                              '✓ Order ${_currentOrder.id} dispatched! Truck carrier notified.'),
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
      ),
    );
  }

  Widget _buildOrderTimeline() {
    final isConfirmed = _currentOrder.status !=
            SupplierOrderStatus.pendingSupplierConfirmation &&
        _currentOrder.status != SupplierOrderStatus.rejectedBySupplier;
    final isAdminApproved = _currentOrder.status ==
            SupplierOrderStatus.approvedByAdmin ||
        _currentOrder.status == SupplierOrderStatus.dispatched ||
        _currentOrder.status == SupplierOrderStatus.completed;
    final isDispatched = _currentOrder.status == SupplierOrderStatus.dispatched ||
        _currentOrder.status == SupplierOrderStatus.completed;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          _buildTimelineStep(
            title: '1. Order Received by Supplier',
            subtitle: DateFormat('dd MMM, hh:mm a').format(_currentOrder.createdAt),
            isDone: true,
            icon: Icons.add_shopping_cart_rounded,
            color: const Color(0xFF0D9488),
          ),
          const SizedBox(height: 8),
          _buildTimelineStep(
            title: '2. Supplier Inventory Confirmation',
            subtitle: isConfirmed
                ? (_currentOrder.supplierConfirmedAt != null
                    ? 'Confirmed: ${DateFormat('hh:mm a').format(_currentOrder.supplierConfirmedAt!)}'
                    : 'Stock confirmed & reserved')
                : 'Pending supplier stock review & confirmation',
            isDone: isConfirmed,
            icon: Icons.check_circle_rounded,
            color: const Color(0xFF0D9488),
          ),
          const SizedBox(height: 8),
          _buildTimelineStep(
            title: '3. COOLI Admin Audit & Approval',
            subtitle: isAdminApproved
                ? (_currentOrder.adminApprovedBy ?? 'Approved by Admin HQ')
                : (isConfirmed
                    ? 'Waiting for Admin authorization'
                    : 'Awaiting supplier confirmation first'),
            isDone: isAdminApproved,
            icon: Icons.verified_user_rounded,
            color: const Color(0xFF059669),
          ),
          const SizedBox(height: 8),
          _buildTimelineStep(
            title: '4. Commercial Truck Logistics Dispatch',
            subtitle: isDispatched
                ? 'Dispatched under Cooli Freight Truck'
                : 'Pending Admin approval for driver pickup',
            isDone: isDispatched,
            icon: Icons.local_shipping_rounded,
            color: AppColors.primaryBlue,
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineStep({
    required String title,
    required String subtitle,
    required bool isDone,
    required IconData icon,
    required Color color,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: isDone ? color : Colors.grey.shade300,
            shape: BoxShape.circle,
          ),
          child: Icon(
            isDone ? Icons.check_rounded : icon,
            size: 13,
            color: isDone ? Colors.white : Colors.grey.shade600,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isDone ? AppColors.textPrimary : AppColors.textTertiary,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 10.5,
                  color: isDone ? color : AppColors.textTertiary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

