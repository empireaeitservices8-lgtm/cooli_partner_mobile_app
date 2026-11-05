import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../repositories/supplier_repository.dart';
import 'partner_provider.dart';

final supplierRepositoryProvider = Provider<SupplierRepository>((ref) {
  return MockSupplierRepository();
});

class SupplierState {
  final List<SupplierOrder> orders;
  final bool isLoading;
  final String? error;
  final String selectedTab; // 'all', 'incoming', 'awaitingAdmin', 'approved'
  final bool isAdminMode; // Interactive option enabling Admin approval controls
  final String searchQuery;

  const SupplierState({
    this.orders = const [],
    this.isLoading = false,
    this.error,
    this.selectedTab = 'all',
    this.isAdminMode = false,
    this.searchQuery = '',
  });

  SupplierState copyWith({
    List<SupplierOrder>? orders,
    bool? isLoading,
    String? error,
    String? selectedTab,
    bool? isAdminMode,
    String? searchQuery,
    bool clearError = false,
  }) {
    return SupplierState(
      orders: orders ?? this.orders,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      selectedTab: selectedTab ?? this.selectedTab,
      isAdminMode: isAdminMode ?? this.isAdminMode,
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }

  List<SupplierOrder> get filteredOrders {
    var list = orders;
    switch (selectedTab) {
      case 'incoming':
        list = list
            .where((o) =>
                o.status == SupplierOrderStatus.pendingSupplierConfirmation)
            .toList();
        break;
      case 'awaitingAdmin':
        list = list
            .where((o) => o.status == SupplierOrderStatus.confirmedBySupplier)
            .toList();
        break;
      case 'approved':
        list = list
            .where((o) =>
                o.status == SupplierOrderStatus.approvedByAdmin ||
                o.status == SupplierOrderStatus.dispatched ||
                o.status == SupplierOrderStatus.completed)
            .toList();
        break;
      default:
        break;
    }

    if (searchQuery.isNotEmpty) {
      final q = searchQuery.toLowerCase();
      list = list.where((o) {
        return o.id.toLowerCase().contains(q) ||
            o.customerName.toLowerCase().contains(q) ||
            o.customerBusinessName.toLowerCase().contains(q) ||
            o.deliveryAddress.toLowerCase().contains(q) ||
            o.items.any((i) => i.itemName.toLowerCase().contains(q));
      }).toList();
    }

    return list;
  }

  int get pendingConfirmationCount => orders
      .where((o) => o.status == SupplierOrderStatus.pendingSupplierConfirmation)
      .length;

  int get awaitingAdminCount => orders
      .where((o) => o.status == SupplierOrderStatus.confirmedBySupplier)
      .length;

  int get approvedCount => orders
      .where((o) =>
          o.status == SupplierOrderStatus.approvedByAdmin ||
          o.status == SupplierOrderStatus.dispatched ||
          o.status == SupplierOrderStatus.completed)
      .length;
}

class SupplierNotifier extends StateNotifier<SupplierState> {
  final Ref ref;

  SupplierNotifier(this.ref) : super(const SupplierState()) {
    loadOrders();
  }

  Future<void> loadOrders() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final repo = ref.read(supplierRepositoryProvider);
      final partner = ref.read(partnerNotifierProvider).partner;
      final supplierId =
          partner.role == PartnerRole.supplier ? partner.id : null;
      final list = await repo.getOrders(supplierId: supplierId);
      state = state.copyWith(orders: list, isLoading: false);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load supplier orders: $e',
      );
    }
  }

  void setTab(String tab) {
    state = state.copyWith(selectedTab: tab);
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void toggleAdminMode() {
    state = state.copyWith(isAdminMode: !state.isAdminMode);
  }

  void setAdminMode(bool enabled) {
    state = state.copyWith(isAdminMode: enabled);
  }

  /// 1. Supplier confirms incoming order
  Future<bool> confirmOrderBySupplier(
    String orderId, {
    String? note,
  }) async {
    try {
      final repo = ref.read(supplierRepositoryProvider);
      final updated = await repo.confirmOrderBySupplier(
        orderId: orderId,
        note: note,
      );

      final list = state.orders.map((o) => o.id == orderId ? updated : o).toList();
      state = state.copyWith(orders: list);
      return true;
    } catch (e) {
      state = state.copyWith(error: 'Failed to confirm order: $e');
      return false;
    }
  }

  /// Supplier rejects order
  Future<bool> rejectOrderBySupplier(
    String orderId, {
    required String reason,
  }) async {
    try {
      final repo = ref.read(supplierRepositoryProvider);
      final updated = await repo.rejectOrderBySupplier(
        orderId: orderId,
        reason: reason,
      );

      final list = state.orders.map((o) => o.id == orderId ? updated : o).toList();
      state = state.copyWith(orders: list);
      return true;
    } catch (e) {
      state = state.copyWith(error: 'Failed to decline order: $e');
      return false;
    }
  }

  /// 2. Admin approves confirmed order
  Future<bool> approveOrderByAdmin(
    String orderId, {
    String? adminNote,
    String? approvedBy,
  }) async {
    try {
      final repo = ref.read(supplierRepositoryProvider);
      final updated = await repo.approveOrderByAdmin(
        orderId: orderId,
        adminNote: adminNote,
        approvedBy: approvedBy,
      );

      final list = state.orders.map((o) => o.id == orderId ? updated : o).toList();
      state = state.copyWith(orders: list);
      return true;
    } catch (e) {
      state = state.copyWith(error: 'Failed to approve order: $e');
      return false;
    }
  }

  /// Admin rejects order
  Future<bool> rejectOrderByAdmin(
    String orderId, {
    required String reason,
  }) async {
    try {
      final repo = ref.read(supplierRepositoryProvider);
      final updated = await repo.rejectOrderByAdmin(
        orderId: orderId,
        reason: reason,
      );

      final list = state.orders.map((o) => o.id == orderId ? updated : o).toList();
      state = state.copyWith(orders: list);
      return true;
    } catch (e) {
      state = state.copyWith(error: 'Failed to reject order by admin: $e');
      return false;
    }
  }

  /// Mark order as dispatched
  Future<bool> markDispatched(String orderId) async {
    try {
      final repo = ref.read(supplierRepositoryProvider);
      final updated = await repo.markDispatched(orderId: orderId);

      final list = state.orders.map((o) => o.id == orderId ? updated : o).toList();
      state = state.copyWith(orders: list);
      return true;
    } catch (e) {
      state = state.copyWith(error: 'Failed to dispatch order: $e');
      return false;
    }
  }
}

final supplierNotifierProvider =
    StateNotifierProvider<SupplierNotifier, SupplierState>((ref) {
  return SupplierNotifier(ref);
});

