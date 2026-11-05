import '../models/models.dart';

abstract class SupplierRepository {
  Future<List<SupplierOrder>> getOrders({
    String? supplierId,
    SupplierOrderStatus? status,
  });

  Future<SupplierOrder?> getOrderById(String orderId);

  Future<SupplierOrder> confirmOrderBySupplier({
    required String orderId,
    String? note,
  });

  Future<SupplierOrder> rejectOrderBySupplier({
    required String orderId,
    required String reason,
  });

  Future<SupplierOrder> approveOrderByAdmin({
    required String orderId,
    String? adminNote,
    String? approvedBy,
  });

  Future<SupplierOrder> rejectOrderByAdmin({
    required String orderId,
    required String reason,
  });

  Future<SupplierOrder> markDispatched({
    required String orderId,
  });

  Future<SupplierOrder> createOrder(SupplierOrder order);
}

class MockSupplierRepository implements SupplierRepository {
  final List<SupplierOrder> _orders = [
    SupplierOrder(
      id: 'ORD-9011',
      supplierId: 'CP60120',
      supplierName: 'K.V. Industrial & Building Supplies',
      customerName: 'Coastal Builders & Developers Ltd.',
      customerPhone: '+91 94471 22334',
      customerBusinessName: 'Coastal Infra Projects (Kochi)',
      customerGstin: '32AABCC4412K1Z9',
      deliveryAddress: 'Site Phase 3, Marine Drive Waterfront, Kochi',
      items: const [
        SupplierOrderItem(
          id: 'item-101',
          itemName: 'UltraTech Super Cement (50kg)',
          quantity: 120,
          unit: 'Bags',
          unitPrice: 410.0,
          totalPrice: 49200.0,
          sku: 'CEM-UT-50',
        ),
        SupplierOrderItem(
          id: 'item-102',
          itemName: 'TMT Steel Rebars Fe550 (12mm)',
          quantity: 40,
          unit: 'Bundles',
          unitPrice: 820.0,
          totalPrice: 32800.0,
          sku: 'STL-TMT-12',
        ),
        SupplierOrderItem(
          id: 'item-103',
          itemName: 'Asian Paints Apex Weatherproof (20L)',
          quantity: 15,
          unit: 'Barrels',
          unitPrice: 3400.0,
          totalPrice: 51000.0,
          sku: 'PNT-APX-20',
        ),
      ],
      subtotal: 133000.0,
      taxAmount: 23940.0,
      totalAmount: 156940.0,
      status: SupplierOrderStatus.pendingSupplierConfirmation,
      createdAt: DateTime.now().subtract(const Duration(minutes: 35)),
      paymentTerms: 'Net 30 Days Credit',
      urgency: 'High Priority Dispatch',
      assignedFreightType: 'Heavy Commercial Truck (16T Freight)',
    ),
    SupplierOrder(
      id: 'ORD-9012',
      supplierId: 'CP60120',
      supplierName: 'K.V. Industrial & Building Supplies',
      customerName: 'Kochi Metro Rail Package 2 Contractors',
      customerPhone: '+91 98950 44556',
      customerBusinessName: 'Afcons - KMRL Joint Venture',
      customerGstin: '32AAACA9921B1Z2',
      deliveryAddress: 'Metro Maintenance Yard, Muttom, Aluva',
      items: const [
        SupplierOrderItem(
          id: 'item-201',
          itemName: 'Heavy Portland Slag Cement (50kg)',
          quantity: 200,
          unit: 'Bags',
          unitPrice: 390.0,
          totalPrice: 78000.0,
          sku: 'CEM-PSC-50',
        ),
        SupplierOrderItem(
          id: 'item-202',
          itemName: 'High-Tensile Structural Steel Rods',
          quantity: 80,
          unit: 'Bundles',
          unitPrice: 950.0,
          totalPrice: 76000.0,
          sku: 'STL-HTS-16',
        ),
      ],
      subtotal: 154000.0,
      taxAmount: 27720.0,
      totalAmount: 181720.0,
      status: SupplierOrderStatus.confirmedBySupplier,
      createdAt: DateTime.now().subtract(const Duration(hours: 3)),
      supplierConfirmedAt: DateTime.now().subtract(const Duration(hours: 1)),
      supplierNote:
          'Stock verified at Ernakulam Central Depot A. 28T freight carrier required for pickup.',
      paymentTerms: 'Commercial Net 15',
      urgency: 'Scheduled Morning Dispatch',
      assignedFreightType: 'BharatBenz 28T Multi-Axle',
    ),
    SupplierOrder(
      id: 'ORD-9013',
      supplierId: 'CP60120',
      supplierName: 'K.V. Industrial & Building Supplies',
      customerName: 'Greenfield Industrial Park Developers',
      customerPhone: '+91 97455 88990',
      customerBusinessName: 'Greenfield Warehousing Infra Ltd.',
      customerGstin: '32AABCG7712M1Z0',
      deliveryAddress: 'Plot 14, Kinfra Industrial Park, Kalamassery',
      items: const [
        SupplierOrderItem(
          id: 'item-301',
          itemName: 'Industrial Epoxy Floor Primer (20L)',
          quantity: 50,
          unit: 'Drums',
          unitPrice: 2800.0,
          totalPrice: 140000.0,
          sku: 'CHM-EPX-20',
        ),
        SupplierOrderItem(
          id: 'item-302',
          itemName: 'Heavy Galvanized Conduit Pipes (3m)',
          quantity: 300,
          unit: 'Pieces',
          unitPrice: 350.0,
          totalPrice: 105000.0,
          sku: 'PIP-GI-3M',
        ),
      ],
      subtotal: 245000.0,
      taxAmount: 44100.0,
      totalAmount: 289100.0,
      status: SupplierOrderStatus.approvedByAdmin,
      createdAt: DateTime.now().subtract(const Duration(hours: 7)),
      supplierConfirmedAt: DateTime.now().subtract(const Duration(hours: 5)),
      adminApprovedAt: DateTime.now().subtract(const Duration(hours: 2)),
      supplierNote: 'Inventory allocated from Warehouse Hub 1.',
      adminApprovedBy: 'Admin Operations HQ (Audit Verified)',
      adminNote:
          'Commercial credit and GST invoice approved. Dispatched under Cooli Freight Truck KL 08 TR 9012.',
      paymentTerms: 'Commercial Net 30',
      urgency: 'Standard Delivery',
      assignedFreightType: 'Ashok Leyland 16T Heavy Freight',
    ),
    SupplierOrder(
      id: 'ORD-9014',
      supplierId: 'CP60120',
      supplierName: 'K.V. Industrial & Building Supplies',
      customerName: 'Malabar Electrical & Sanitary Supplies',
      customerPhone: '+91 98471 99112',
      customerBusinessName: 'Malabar Hardware & Plumbing Traders',
      deliveryAddress: 'Hub 2, Vyttila Mobility Corridor, Kochi',
      items: const [
        SupplierOrderItem(
          id: 'item-401',
          itemName: 'Heavy CPVC Pressure Pipes 2" (Class 1)',
          quantity: 150,
          unit: 'Pieces',
          unitPrice: 420.0,
          totalPrice: 63000.0,
          sku: 'PIP-CPVC-2',
        ),
        SupplierOrderItem(
          id: 'item-402',
          itemName: 'Solid Brass Gate Valves & Couplers',
          quantity: 50,
          unit: 'Boxes',
          unitPrice: 1100.0,
          totalPrice: 55000.0,
          sku: 'VAL-BRS-50',
        ),
      ],
      subtotal: 118000.0,
      taxAmount: 21240.0,
      totalAmount: 139240.0,
      status: SupplierOrderStatus.pendingSupplierConfirmation,
      createdAt: DateTime.now().subtract(const Duration(minutes: 15)),
      paymentTerms: 'Prepaid Bank Transfer (UTR Attached)',
      urgency: 'Immediate Dispatch',
      assignedFreightType: 'Eicher 19T Container Carrier',
    ),
    SupplierOrder(
      id: 'ORD-9015',
      supplierId: 'CP60120',
      supplierName: 'K.V. Industrial & Building Supplies',
      customerName: 'Trinity High-Rise Construction Ltd.',
      customerPhone: '+91 94470 33445',
      customerBusinessName: 'Trinity Towers Developers',
      customerGstin: '32AABCT3311P1Z4',
      deliveryAddress: 'Tower 2 Site, Edappally Bypass, Kochi',
      items: const [
        SupplierOrderItem(
          id: 'item-501',
          itemName: 'ACC Suraksha Power Cement (50kg)',
          quantity: 300,
          unit: 'Bags',
          unitPrice: 405.0,
          totalPrice: 121500.0,
          sku: 'CEM-ACC-50',
        ),
      ],
      subtotal: 121500.0,
      taxAmount: 21870.0,
      totalAmount: 143370.0,
      status: SupplierOrderStatus.dispatched,
      createdAt: DateTime.now().subtract(const Duration(days: 1, hours: 4)),
      supplierConfirmedAt:
          DateTime.now().subtract(const Duration(days: 1, hours: 2)),
      adminApprovedAt: DateTime.now().subtract(const Duration(days: 1)),
      supplierNote: 'Loaded onto carrier truck.',
      adminApprovedBy: 'Admin Desk (Audit Completed)',
      adminNote: 'Gate pass GP-8910 generated.',
      paymentTerms: 'Net 30 Days Credit',
      urgency: 'Bulk Freight Dispatch',
      assignedFreightType: 'BharatBenz 28T Multi-Axle',
    ),
  ];

  @override
  Future<List<SupplierOrder>> getOrders({
    String? supplierId,
    SupplierOrderStatus? status,
  }) async {
    await Future.delayed(const Duration(milliseconds: 200));
    var list = List<SupplierOrder>.from(_orders);
    if (supplierId != null && supplierId.isNotEmpty) {
      list = list.where((o) => o.supplierId == supplierId).toList();
    }
    if (status != null) {
      list = list.where((o) => o.status == status).toList();
    }
    return list;
  }

  @override
  Future<SupplierOrder?> getOrderById(String orderId) async {
    await Future.delayed(const Duration(milliseconds: 150));
    try {
      return _orders.firstWhere((o) => o.id == orderId);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<SupplierOrder> confirmOrderBySupplier({
    required String orderId,
    String? note,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index == -1) {
      throw Exception('Supplier Order not found: $orderId');
    }

    final updated = _orders[index].copyWith(
      status: SupplierOrderStatus.confirmedBySupplier,
      supplierConfirmedAt: DateTime.now(),
      supplierNote: note ?? 'Stock verified and reserved. Ready for Admin dispatch approval.',
    );
    _orders[index] = updated;
    return updated;
  }

  @override
  Future<SupplierOrder> rejectOrderBySupplier({
    required String orderId,
    required String reason,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index == -1) {
      throw Exception('Supplier Order not found: $orderId');
    }

    final updated = _orders[index].copyWith(
      status: SupplierOrderStatus.rejectedBySupplier,
      supplierNote: 'Declined by Supplier: $reason',
    );
    _orders[index] = updated;
    return updated;
  }

  @override
  Future<SupplierOrder> approveOrderByAdmin({
    required String orderId,
    String? adminNote,
    String? approvedBy,
  }) async {
    await Future.delayed(const Duration(milliseconds: 350));
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index == -1) {
      throw Exception('Supplier Order not found: $orderId');
    }

    final updated = _orders[index].copyWith(
      status: SupplierOrderStatus.approvedByAdmin,
      adminApprovedAt: DateTime.now(),
      adminApprovedBy: approvedBy ?? 'Admin Operations HQ (Audit Verified)',
      adminNote: adminNote ?? 'Order verified and authorized for logistics dispatch.',
    );
    _orders[index] = updated;
    return updated;
  }

  @override
  Future<SupplierOrder> rejectOrderByAdmin({
    required String orderId,
    required String reason,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index == -1) {
      throw Exception('Supplier Order not found: $orderId');
    }

    final updated = _orders[index].copyWith(
      status: SupplierOrderStatus.rejectedByAdmin,
      adminNote: 'Declined by Admin: $reason',
      adminApprovedBy: 'Admin Operations HQ',
    );
    _orders[index] = updated;
    return updated;
  }

  @override
  Future<SupplierOrder> markDispatched({
    required String orderId,
  }) async {
    await Future.delayed(const Duration(milliseconds: 250));
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index == -1) {
      throw Exception('Supplier Order not found: $orderId');
    }

    final updated = _orders[index].copyWith(
      status: SupplierOrderStatus.dispatched,
    );
    _orders[index] = updated;
    return updated;
  }

  @override
  Future<SupplierOrder> createOrder(SupplierOrder order) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _orders.insert(0, order);
    return order;
  }
}

