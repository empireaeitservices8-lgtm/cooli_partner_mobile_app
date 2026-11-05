import 'package:flutter/material.dart';

enum SupplierOrderStatus {
  pendingSupplierConfirmation,
  confirmedBySupplier,
  rejectedBySupplier,
  approvedByAdmin,
  rejectedByAdmin,
  dispatched,
  completed;

  String get label {
    switch (this) {
      case SupplierOrderStatus.pendingSupplierConfirmation:
        return 'Incoming (Action Needed)';
      case SupplierOrderStatus.confirmedBySupplier:
        return 'Confirmed • Awaiting Admin';
      case SupplierOrderStatus.rejectedBySupplier:
        return 'Declined by Supplier';
      case SupplierOrderStatus.approvedByAdmin:
        return 'Admin Approved ✓';
      case SupplierOrderStatus.rejectedByAdmin:
        return 'Declined by Admin';
      case SupplierOrderStatus.dispatched:
        return 'Dispatched / In Transit';
      case SupplierOrderStatus.completed:
        return 'Delivered';
    }
  }

  Color get color {
    switch (this) {
      case SupplierOrderStatus.pendingSupplierConfirmation:
        return const Color(0xFFD97706); // Amber
      case SupplierOrderStatus.confirmedBySupplier:
        return const Color(0xFF7C3AED); // Purple
      case SupplierOrderStatus.rejectedBySupplier:
      case SupplierOrderStatus.rejectedByAdmin:
        return const Color(0xFFDC2626); // Red
      case SupplierOrderStatus.approvedByAdmin:
        return const Color(0xFF059669); // Emerald Green
      case SupplierOrderStatus.dispatched:
        return const Color(0xFF0284C7); // Sky Blue
      case SupplierOrderStatus.completed:
        return const Color(0xFF10B981); // Green
    }
  }

  Color get backgroundColor {
    return color.withOpacity(0.12);
  }
}

class SupplierOrderItem {
  final String id;
  final String itemName;
  final int quantity;
  final String unit; // Bags, Bundles, Barrels, Drums, Pieces
  final double unitPrice;
  final double totalPrice;
  final String? sku;

  const SupplierOrderItem({
    required this.id,
    required this.itemName,
    required this.quantity,
    required this.unit,
    required this.unitPrice,
    required this.totalPrice,
    this.sku,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'item_name': itemName,
        'quantity': quantity,
        'unit': unit,
        'unit_price': unitPrice,
        'total_price': totalPrice,
        if (sku != null) 'sku': sku,
      };

  factory SupplierOrderItem.fromJson(Map<String, dynamic> json) =>
      SupplierOrderItem(
        id: json['id'] as String,
        itemName: json['item_name'] as String,
        quantity: json['quantity'] as int,
        unit: json['unit'] as String? ?? 'Units',
        unitPrice: (json['unit_price'] as num).toDouble(),
        totalPrice: (json['total_price'] as num).toDouble(),
        sku: json['sku'] as String?,
      );
}

class SupplierOrder {
  final String id;
  final String supplierId;
  final String supplierName;
  final String customerName;
  final String customerPhone;
  final String customerBusinessName;
  final String? customerGstin;
  final String deliveryAddress;
  final List<SupplierOrderItem> items;
  final double subtotal;
  final double taxAmount;
  final double totalAmount;
  final SupplierOrderStatus status;
  final DateTime createdAt;
  final DateTime? supplierConfirmedAt;
  final DateTime? adminApprovedAt;
  final String? supplierNote;
  final String? adminNote;
  final String? adminApprovedBy;
  final String paymentTerms;
  final String urgency;
  final String? assignedFreightType;

  const SupplierOrder({
    required this.id,
    required this.supplierId,
    required this.supplierName,
    required this.customerName,
    required this.customerPhone,
    required this.customerBusinessName,
    this.customerGstin,
    required this.deliveryAddress,
    required this.items,
    required this.subtotal,
    required this.taxAmount,
    required this.totalAmount,
    required this.status,
    required this.createdAt,
    this.supplierConfirmedAt,
    this.adminApprovedAt,
    this.supplierNote,
    this.adminNote,
    this.adminApprovedBy,
    this.paymentTerms = 'Net 30 Days Credit',
    this.urgency = 'Standard Delivery',
    this.assignedFreightType,
  });

  SupplierOrder copyWith({
    String? id,
    String? supplierId,
    String? supplierName,
    String? customerName,
    String? customerPhone,
    String? customerBusinessName,
    String? customerGstin,
    String? deliveryAddress,
    List<SupplierOrderItem>? items,
    double? subtotal,
    double? taxAmount,
    double? totalAmount,
    SupplierOrderStatus? status,
    DateTime? createdAt,
    DateTime? supplierConfirmedAt,
    DateTime? adminApprovedAt,
    String? supplierNote,
    String? adminNote,
    String? adminApprovedBy,
    String? paymentTerms,
    String? urgency,
    String? assignedFreightType,
  }) {
    return SupplierOrder(
      id: id ?? this.id,
      supplierId: supplierId ?? this.supplierId,
      supplierName: supplierName ?? this.supplierName,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      customerBusinessName:
          customerBusinessName ?? this.customerBusinessName,
      customerGstin: customerGstin ?? this.customerGstin,
      deliveryAddress: deliveryAddress ?? this.deliveryAddress,
      items: items ?? this.items,
      subtotal: subtotal ?? this.subtotal,
      taxAmount: taxAmount ?? this.taxAmount,
      totalAmount: totalAmount ?? this.totalAmount,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      supplierConfirmedAt: supplierConfirmedAt ?? this.supplierConfirmedAt,
      adminApprovedAt: adminApprovedAt ?? this.adminApprovedAt,
      supplierNote: supplierNote ?? this.supplierNote,
      adminNote: adminNote ?? this.adminNote,
      adminApprovedBy: adminApprovedBy ?? this.adminApprovedBy,
      paymentTerms: paymentTerms ?? this.paymentTerms,
      urgency: urgency ?? this.urgency,
      assignedFreightType: assignedFreightType ?? this.assignedFreightType,
    );
  }

  bool get canConfirmBySupplier =>
      status == SupplierOrderStatus.pendingSupplierConfirmation;
  bool get canApproveByAdmin =>
      status == SupplierOrderStatus.confirmedBySupplier;
  bool get canDispatch =>
      status == SupplierOrderStatus.approvedByAdmin;
}
