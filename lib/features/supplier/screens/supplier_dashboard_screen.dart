import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/selection_widgets.dart';
import '../../../core/widgets/state_views.dart';
import '../../../models/models.dart';
import '../../../providers/partner_provider.dart';
import '../../../providers/supplier_provider.dart';
import '../widgets/supplier_order_card.dart';

class SupplierDashboardScreen extends ConsumerStatefulWidget {
  final String? initialTab;

  const SupplierDashboardScreen({super.key, this.initialTab});

  @override
  ConsumerState<SupplierDashboardScreen> createState() =>
      _SupplierDashboardScreenState();
}

class _SupplierDashboardScreenState
    extends ConsumerState<SupplierDashboardScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.initialTab != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(supplierNotifierProvider.notifier).setTab(widget.initialTab!);
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showSimulateNewOrderDialog(BuildContext context) {
    final clientController =
        TextEditingController(text: 'Sobha City Projects Ltd.');
    final itemController =
        TextEditingController(text: '200 Bags Birla Super Cement');
    final valController = TextEditingController(text: '88000');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.add_shopping_cart_rounded, color: Color(0xFF0D9488)),
            SizedBox(width: 8),
            Text('Simulate New Buyer Order',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Simulate an incoming wholesale order from a customer to test supplier confirmation & admin approval.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: clientController,
              decoration: const InputDecoration(
                labelText: 'Customer / Buyer Business Name',
                prefixIcon: Icon(Icons.business_rounded),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: itemController,
              decoration: const InputDecoration(
                labelText: 'Material Order Items',
                prefixIcon: Icon(Icons.inventory_2_outlined),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: valController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Order Subtotal (₹)',
                prefixIcon: Icon(Icons.currency_rupee_rounded),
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
            ),
            onPressed: () {
              final subtotal = double.tryParse(valController.text) ?? 50000.0;
              final tax = subtotal * 0.18;
              final newOrder = SupplierOrder(
                id: 'ORD-${DateTime.now().millisecondsSinceEpoch % 10000}',
                supplierId: 'CP60120',
                supplierName: 'K.V. Industrial & Building Supplies',
                customerName: 'Engineering Site Manager',
                customerPhone: '+91 98460 77112',
                customerBusinessName: clientController.text.trim(),
                deliveryAddress: 'Plot 8, Seaport-Airport Road, Kochi',
                items: [
                  SupplierOrderItem(
                    id: 'itm-new-1',
                    itemName: itemController.text.trim(),
                    quantity: 200,
                    unit: 'Units',
                    unitPrice: subtotal / 200,
                    totalPrice: subtotal,
                  ),
                ],
                subtotal: subtotal,
                taxAmount: tax,
                totalAmount: subtotal + tax,
                status: SupplierOrderStatus.pendingSupplierConfirmation,
                createdAt: DateTime.now(),
              );

              ref.read(supplierRepositoryProvider).createOrder(newOrder);
              ref.read(supplierNotifierProvider.notifier).loadOrders();
              Navigator.of(ctx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('✓ Incoming order ${newOrder.id} received for Supplier!'),
                  backgroundColor: const Color(0xFF0D9488),
                ),
              );
            },
            child: const Text('CREATE ORDER',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final supplierState = ref.watch(supplierNotifierProvider);
    final partner = ref.watch(partnerNotifierProvider).partner;
    final orders = supplierState.filteredOrders;

    return AppScaffold(
      body: RefreshIndicator(
        onRefresh: () =>
            ref.read(supplierNotifierProvider.notifier).loadOrders(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Screen Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Supplier Orders Hub',
                        style: AppTextStyles.headline
                            .copyWith(fontWeight: FontWeight.w900),
                      ),
                      Container(
                        margin: const EdgeInsets.only(top: 2),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0D9488).withOpacity(0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'REGISTERED: SUPPLIER (WHOLESALE)',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0D9488),
                          ),
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.add_shopping_cart_rounded,
                        color: Color(0xFF0D9488), size: 26),
                    tooltip: 'Simulate Buyer Order',
                    onPressed: () => _showSimulateNewOrderDialog(context),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Receive bulk purchase orders, confirm inventory, and forward for Admin dispatch approval.',
                style: AppTextStyles.bodyMedium.copyWith(fontSize: 13),
              ),
              const SizedBox(height: 14),

              // Supplier Business Overview Card
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF115E59), Color(0xFF0D9488)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0D9488).withOpacity(0.2),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.storefront_rounded,
                                  color: Colors.white, size: 20),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  partner.role == PartnerRole.supplier
                                      ? partner.name
                                      : 'K.V. Industrial & Building Supplies',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 14.5,
                                  ),
                                ),
                                const Text(
                                  'Hub: Kalamassery Industrial Belt • GSTIN: 32AABCK9012F1Z4',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 10.5,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Column(
                            children: [
                              Text(
                                '${supplierState.orders.length}',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900),
                              ),
                              const Text('Total Orders',
                                  style: TextStyle(
                                      color: Colors.white70, fontSize: 10)),
                            ],
                          ),
                          Container(width: 1, height: 24, color: Colors.white24),
                          Column(
                            children: [
                              Text(
                                '${supplierState.pendingConfirmationCount}',
                                style: TextStyle(
                                    color: supplierState.pendingConfirmationCount > 0
                                        ? const Color(0xFFFDE68A)
                                        : Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900),
                              ),
                              const Text('Incoming (Confirm)',
                                  style: TextStyle(
                                      color: Colors.white70, fontSize: 10)),
                            ],
                          ),
                          Container(width: 1, height: 24, color: Colors.white24),
                          Column(
                            children: [
                              Text(
                                '${supplierState.awaitingAdminCount}',
                                style: const TextStyle(
                                    color: Color(0xFFDDD6FE),
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900),
                              ),
                              const Text('Awaiting Admin',
                                  style: TextStyle(
                                      color: Colors.white70, fontSize: 10)),
                            ],
                          ),
                          Container(width: 1, height: 24, color: Colors.white24),
                          Column(
                            children: [
                              Text(
                                '${supplierState.approvedCount}',
                                style: const TextStyle(
                                    color: Color(0xFF6EE7B7),
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900),
                              ),
                              const Text('Approved ✓',
                                  style: TextStyle(
                                      color: Colors.white70, fontSize: 10)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Filter Tabs
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    FilterChipWidget(
                      label: 'All Orders (${supplierState.orders.length})',
                      isSelected: supplierState.selectedTab == 'all',
                      onTap: () => ref
                          .read(supplierNotifierProvider.notifier)
                          .setTab('all'),
                    ),
                    const SizedBox(width: 8),
                    FilterChipWidget(
                      label:
                          'Incoming Confirm (${supplierState.pendingConfirmationCount})',
                      isSelected: supplierState.selectedTab == 'incoming',
                      onTap: () => ref
                          .read(supplierNotifierProvider.notifier)
                          .setTab('incoming'),
                    ),
                    const SizedBox(width: 8),
                    FilterChipWidget(
                      label:
                          'Awaiting Admin (${supplierState.awaitingAdminCount})',
                      isSelected: supplierState.selectedTab == 'awaitingAdmin',
                      onTap: () => ref
                          .read(supplierNotifierProvider.notifier)
                          .setTab('awaitingAdmin'),
                    ),
                    const SizedBox(width: 8),
                    FilterChipWidget(
                      label: 'Admin Approved (${supplierState.approvedCount})',
                      isSelected: supplierState.selectedTab == 'approved',
                      onTap: () => ref
                          .read(supplierNotifierProvider.notifier)
                          .setTab('approved'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Orders List
              if (supplierState.isLoading)
                const LoadingState(message: 'Loading supplier orders...')
              else if (orders.isEmpty)
                Container(
                  padding: const EdgeInsets.all(32),
                  alignment: Alignment.center,
                  child: Column(
                    children: [
                      const Icon(Icons.inbox_rounded,
                          size: 48, color: AppColors.textTertiary),
                      const SizedBox(height: 12),
                      Text('No Orders Found', style: AppTextStyles.titleMedium),
                      const SizedBox(height: 6),
                      Text(
                        'Tap the "+" icon above to simulate an incoming buyer order.',
                        style: AppTextStyles.bodySmall
                            .copyWith(color: AppColors.textSecondary),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: orders.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 14),
                  itemBuilder: (context, index) {
                    final order = orders[index];
                    return SupplierOrderCard(
                      order: order,
                      isAdminMode: supplierState.isAdminMode,
                      onTap: () {
                        context.push('/supplier/details', extra: order);
                      },
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

