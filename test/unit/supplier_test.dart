import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cooli_partner/models/models.dart';
import 'package:cooli_partner/repositories/supplier_repository.dart';
import 'package:cooli_partner/repositories/vehicle_repository.dart';
import 'package:cooli_partner/providers/supplier_provider.dart';
import 'package:cooli_partner/providers/partner_provider.dart';
import 'package:cooli_partner/services/mock_data.dart';

void main() {
  group('Supplier Repository & Wholesale Order Flow Tests', () {
    late SupplierRepository supplierRepo;

    setUp(() {
      supplierRepo = MockSupplierRepository();
    });

    test('Loads preloaded wholesale orders for Supplier CP60120', () async {
      final orders = await supplierRepo.getOrders(supplierId: 'CP60120');
      expect(orders.isNotEmpty, isTrue);
      expect(orders.length, 5);

      final orderIds = orders.map((o) => o.id).toList();
      expect(orderIds, containsAll(['ORD-9011', 'ORD-9012', 'ORD-9013', 'ORD-9014', 'ORD-9015']));
    });

    test('Supplier can confirm pending order with inventory notes', () async {
      // ORD-9011 starts in pendingSupplierConfirmation
      final initialOrder = await supplierRepo.getOrderById('ORD-9011');
      expect(initialOrder, isNotNull);
      expect(initialOrder!.status, SupplierOrderStatus.pendingSupplierConfirmation);
      expect(initialOrder.canConfirmBySupplier, isTrue);
      expect(initialOrder.canApproveByAdmin, isFalse);

      // Supplier confirms order
      final confirmed = await supplierRepo.confirmOrderBySupplier(
        orderId: 'ORD-9011',
        note: 'Ready for loading at Bay 3 warehouse',
      );

      expect(confirmed.status, SupplierOrderStatus.confirmedBySupplier);
      expect(confirmed.supplierNote, 'Ready for loading at Bay 3 warehouse');
      expect(confirmed.supplierConfirmedAt, isNotNull);
      expect(confirmed.canConfirmBySupplier, isFalse);
      expect(confirmed.canApproveByAdmin, isTrue);
    });

    test('Admin can approve confirmed order with approval remarks', () async {
      // First confirm order
      await supplierRepo.confirmOrderBySupplier(
        orderId: 'ORD-9011',
        note: 'Stock verified',
      );

      // Admin approves order
      final approved = await supplierRepo.approveOrderByAdmin(
        orderId: 'ORD-9011',
        adminNote: 'Credit approved, commercial e-way bill generated',
        approvedBy: 'Admin Team',
      );

      expect(approved.status, SupplierOrderStatus.approvedByAdmin);
      expect(approved.adminNote, 'Credit approved, commercial e-way bill generated');
      expect(approved.adminApprovedAt, isNotNull);
      expect(approved.canApproveByAdmin, isFalse);
      expect(approved.canDispatch, isTrue);
    });

    test('Admin can reject order with audit notes', () async {
      final rejected = await supplierRepo.rejectOrderByAdmin(
        orderId: 'ORD-9012',
        reason: 'GSTIN tax registration verification mismatch',
      );

      expect(rejected.status, SupplierOrderStatus.rejectedByAdmin);
      expect(rejected.adminNote, contains('GSTIN tax registration verification mismatch'));
    });

    test('Supplier can dispatch order after admin approval', () async {
      // ORD-9013 starts as approvedByAdmin
      final order = await supplierRepo.getOrderById('ORD-9013');
      expect(order!.status, SupplierOrderStatus.approvedByAdmin);
      expect(order.canDispatch, isTrue);

      final dispatched = await supplierRepo.markDispatched(orderId: 'ORD-9013');
      expect(dispatched.status, SupplierOrderStatus.dispatched);
    });

    test('Supplier order item calculations and grand totals', () {
      final items = [
        const SupplierOrderItem(
          id: 'ITEM-1',
          itemName: 'UltraTech Super Cement (50kg)',
          quantity: 100,
          unit: 'Bags',
          unitPrice: 380.0,
          totalPrice: 38000.0,
        ),
        const SupplierOrderItem(
          id: 'ITEM-2',
          itemName: 'Fe 550D TMT Rebar (12mm)',
          quantity: 2000,
          unit: 'Kg',
          unitPrice: 62.0,
          totalPrice: 124000.0,
        ),
      ];

      final totalItemsPrice = items.fold<double>(0.0, (sum, i) => sum + i.totalPrice);
      expect(totalItemsPrice, 162000.0);

      final tax = totalItemsPrice * 0.18;
      final grandTotal = totalItemsPrice + tax;
      expect(grandTotal, 191160.0);
    });
  });

  group('SupplierNotifier State & Admin Mode Tests', () {
    late ProviderContainer container;

    setUp(() async {
      container = ProviderContainer();
      // Switch active partner to Demo Supplier CP60120
      await container.read(partnerNotifierProvider.notifier).switchPartner(MockData.supplierPartner);
      await container.read(supplierNotifierProvider.notifier).loadOrders();
    });

    tearDown(() {
      container.dispose();
    });

    test('SupplierNotifier loads orders for active supplier on init', () {
      final state = container.read(supplierNotifierProvider);
      expect(state.isLoading, isFalse);
      expect(state.orders.isNotEmpty, isTrue);
      expect(state.pendingConfirmationCount, greaterThanOrEqualTo(1));
      expect(state.awaitingAdminCount, greaterThanOrEqualTo(1));
      expect(state.approvedCount, greaterThanOrEqualTo(1));
    });

    test('Admin mode toggle enables and disables admin approval option', () {
      final notifier = container.read(supplierNotifierProvider.notifier);
      expect(container.read(supplierNotifierProvider).isAdminMode, isFalse);

      notifier.toggleAdminMode();
      expect(container.read(supplierNotifierProvider).isAdminMode, isTrue);

      notifier.setAdminMode(false);
      expect(container.read(supplierNotifierProvider).isAdminMode, isFalse);
    });

    test('Confirming order via notifier updates state and counts', () async {
      final notifier = container.read(supplierNotifierProvider.notifier);

      final initialPending = container.read(supplierNotifierProvider).pendingConfirmationCount;
      final initialAwaiting = container.read(supplierNotifierProvider).awaitingAdminCount;

      final result = await notifier.confirmOrderBySupplier('ORD-9011', note: 'Inventory allocated');
      expect(result, isTrue);

      final updatedState = container.read(supplierNotifierProvider);
      final updatedOrder = updatedState.orders.firstWhere((o) => o.id == 'ORD-9011');
      expect(updatedOrder.status, SupplierOrderStatus.confirmedBySupplier);
      expect(updatedState.pendingConfirmationCount, initialPending - 1);
      expect(updatedState.awaitingAdminCount, initialAwaiting + 1);
    });

    test('Approving order via notifier updates admin approval status', () async {
      final notifier = container.read(supplierNotifierProvider.notifier);

      // ORD-9012 is initially confirmedBySupplier (Awaiting Admin)
      final initialAwaiting = container.read(supplierNotifierProvider).awaitingAdminCount;
      final initialApproved = container.read(supplierNotifierProvider).approvedCount;

      final result = await notifier.approveOrderByAdmin('ORD-9012', adminNote: 'Verified by central audit desk');
      expect(result, isTrue);

      final updatedState = container.read(supplierNotifierProvider);
      final updatedOrder = updatedState.orders.firstWhere((o) => o.id == 'ORD-9012');
      expect(updatedOrder.status, SupplierOrderStatus.approvedByAdmin);
      expect(updatedState.awaitingAdminCount, initialAwaiting - 1);
      expect(updatedState.approvedCount, initialApproved + 1);
    });
  });

  group('Supplier Depots & Hub Logistics Image Upload Tests', () {
    late VehicleRepository vehicleRepo;

    setUp(() {
      vehicleRepo = MockVehicleRepository();
    });

    test('Supplier retrieves wholesale depots instead of freight trucks', () async {
      final partner = MockData.supplierPartner;
      final depots = await vehicleRepo.getVehicles(partner: partner);

      expect(depots.isNotEmpty, isTrue);
      for (final depot in depots) {
        expect(depot.id.startsWith('depot-') || depot.partnerId == partner.id, isTrue);
        expect(depot.fuelType, equals('Logistics Depot'));
      }
    });

    test('Supplier can upload depot photo bytes and update depot profile', () async {
      final partner = MockData.supplierPartner;
      final depots = await vehicleRepo.getVehicles(partner: partner);
      final firstDepot = depots.first;

      // Mock image bytes (sample 1x1 JPEG)
      const samplePhotoBytes = [0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46];
      final updatedWithPhoto = firstDepot.copyWith(
        depotImageBytes: samplePhotoBytes,
        depotImageUrl: 'https://images.unsplash.com/photo-depot-test.jpg',
      );

      final success = await vehicleRepo.updateVehicle(updatedWithPhoto);
      expect(success, isTrue);

      final reloadedDepots = await vehicleRepo.getVehicles(partner: partner);
      final reloaded = reloadedDepots.firstWhere((d) => d.id == firstDepot.id);

      expect(reloaded.depotImageBytes, equals(samplePhotoBytes));
      expect(reloaded.depotImageUrl, equals('https://images.unsplash.com/photo-depot-test.jpg'));
    });
  });
}
