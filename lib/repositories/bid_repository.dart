import '../models/models.dart';
import 'api/driver_api_repository.dart';

abstract class BidRepository {
  Future<List<Bid>> getBids({BidStatus? statusFilter});
  Future<Bid> submitBid({
    required String loadId,
    required String loadTitle,
    required String routeSummary,
    required double customerOfferedPrice,
    required double yourBidAmount,
    String? driverName,
    String? driverPhone,
    String? vehicleNumber,
    String? fleetOwnerId,
    String? fleetName,
    BidStatus? status,
    String? fleetApprovalNote,
  });
  Future<bool> approveBid(String bidId);
  Future<bool> rejectBid(String bidId, {String? reason});
  Future<bool> acceptCounterOffer(String bidId);
  Future<bool> rejectCounterOffer(String bidId);
  Future<bool> counterAgain(String bidId, double newBidAmount);
}

class ApiBidRepository implements BidRepository {
  final DriverApiRepository _api;

  ApiBidRepository(this._api);

  BidStatus _mapStatus(String status) {
    return switch (status.toLowerCase()) {
      'accepted' || 'approved' => BidStatus.accepted,
      'rejected' || 'declined' => BidStatus.rejected,
      'expired' => BidStatus.expired,
      'counter' || 'counter_offer' || 'countered' => BidStatus.counterOfferReceived,
      'pending_fleet_approval' => BidStatus.pendingFleetApproval,
      _ => BidStatus.active,
    };
  }

  @override
  Future<List<Bid>> getBids({BidStatus? statusFilter}) async {
    try {
      final quotations = await _api.getQuotations();
      final bids = quotations.map((q) {
        return Bid(
          id: q.id?.toString() ?? '',
          loadId: q.loadId?.toString() ?? '',
          partnerId: '',
          loadTitle: 'Load #${q.loadId ?? ''}',
          routeSummary: '',
          customerOfferedPrice: q.quotedPrice,
          yourBidAmount: q.quotedPrice,
          status: _mapStatus(q.status),
          submittedAt: DateTime.tryParse(q.createdAt ?? '') ?? DateTime.now(),
        );
      }).toList();

      if (statusFilter == null) return bids;
      return bids.where((b) => b.status == statusFilter).toList();
    } catch (_) {
      return [];
    }
  }

  @override
  Future<Bid> submitBid({
    required String loadId,
    required String loadTitle,
    required String routeSummary,
    required double customerOfferedPrice,
    required double yourBidAmount,
    String? driverName,
    String? driverPhone,
    String? vehicleNumber,
    String? fleetOwnerId,
    String? fleetName,
    BidStatus? status,
    String? fleetApprovalNote,
  }) async {
    final parsedLoadId = int.tryParse(loadId) ?? loadId;
    final res = await _api.submitQuotation(
      loadId: parsedLoadId,
      quotedPrice: yourBidAmount,
    );
    return Bid(
      id: res.id?.toString() ?? '',
      loadId: res.loadId?.toString() ?? loadId,
      partnerId: '',
      driverName: driverName,
      driverPhone: driverPhone,
      vehicleNumber: vehicleNumber,
      fleetOwnerId: fleetOwnerId,
      fleetName: fleetName,
      loadTitle: loadTitle,
      routeSummary: routeSummary,
      customerOfferedPrice: customerOfferedPrice,
      yourBidAmount: res.quotedPrice > 0 ? res.quotedPrice : yourBidAmount,
      status: status ?? _mapStatus(res.status),
      submittedAt: DateTime.tryParse(res.createdAt ?? '') ?? DateTime.now(),
      fleetApprovalNote: fleetApprovalNote,
    );
  }

  @override
  Future<bool> approveBid(String bidId) async {
    final parsedId = int.tryParse(bidId) ?? bidId;
    try {
      return await _api.acceptQuotation(parsedId);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> rejectBid(String bidId, {String? reason}) async {
    return false;
  }

  @override
  Future<bool> acceptCounterOffer(String bidId) async {
    final parsedId = int.tryParse(bidId) ?? bidId;
    try {
      return await _api.acceptQuotation(parsedId);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> rejectCounterOffer(String bidId) async {
    return false;
  }

  @override
  Future<bool> counterAgain(String bidId, double newBidAmount) async {
    return false;
  }
}
