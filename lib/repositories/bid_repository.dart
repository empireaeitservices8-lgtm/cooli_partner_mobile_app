import '../models/models.dart';
import '../models/api/api_models.dart';
import 'api/driver_api_repository.dart';

abstract class BidRepository {
  Future<List<Bid>> getBids({
    BidStatus? statusFilter,
    bool isFleetOwner = false,
  });
  Future<Bid> submitBid({
    required String loadId,
    required String loadTitle,
    required String routeSummary,
    required double customerOfferedPrice,
    required double yourBidAmount,
    String? driverName,
    String? driverPhone,
    String? vehicleNumber,
    String? truckType,
    int? etaHours,
    String? vehicleId,
    String? transporterName,
    bool useLoadBidEndpoint = false,
    bool useFleetLoadBidEndpoint = false,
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

  String _formatFieldLabel(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    return trimmed
        .split('_')
        .where((part) => part.isNotEmpty)
        .map((part) => '${part[0].toUpperCase()}${part.substring(1).toLowerCase()}')
        .join(' ');
  }

  @override
  Future<List<Bid>> getBids({
    BidStatus? statusFilter,
    bool isFleetOwner = false,
  }) async {
    try {
      final List<Bid> bids;
      if (isFleetOwner) {
        final myBids = await _api.getMyLoadBids();
        bids = myBids.map((b) {
          final routeParts = <String>[
            if (b.truckType.trim().isNotEmpty) _formatFieldLabel(b.truckType),
            if (b.etaHours > 0) 'ETA ${b.etaHours}h',
            if (b.loadStatus.trim().isNotEmpty)
              'Load: ${_formatFieldLabel(b.loadStatus)}',
          ];
          return Bid(
            id: b.id?.toString() ?? '',
            loadId: b.load?.toString() ?? '',
            partnerId: '',
            driverName: b.driverName.trim().isNotEmpty ? b.driverName : null,
            driverPhone: b.driverMobileNumber.trim().isNotEmpty
                ? b.driverMobileNumber
                : null,
            vehicleNumber:
                b.truckNumber.trim().isNotEmpty ? b.truckNumber : null,
            fleetOwnerId: b.transporter?.toString(),
            fleetName: (b.transporterName != null &&
                    b.transporterName!.trim().isNotEmpty)
                ? b.transporterName!.trim()
                : null,
            loadTitle: b.loadCode.trim().isNotEmpty
                ? b.loadCode
                : 'Load #${b.load ?? ''}',
            routeSummary: routeParts.join(' • '),
            customerOfferedPrice: b.bidAmount,
            yourBidAmount: b.bidAmount,
            status: _mapStatus(b.status),
            submittedAt: DateTime.tryParse(b.createdAt ?? '') ?? DateTime.now(),
            respondedAt: DateTime.tryParse(b.updatedAt ?? ''),
            loadStatus:
                b.loadStatus.trim().isNotEmpty ? b.loadStatus.trim() : null,
            truckType:
                b.truckType.trim().isNotEmpty ? b.truckType.trim() : null,
            etaHours: b.etaHours > 0 ? b.etaHours : null,
            bidderType:
                b.bidderType.trim().isNotEmpty ? b.bidderType.trim() : null,
            rawStatus: b.status.trim().isNotEmpty ? b.status.trim() : null,
            loadDetails: b.loadDetails?.toTruckLoad(),
          );
        }).toList();
      } else {
        final quotations = await _api.getQuotations();
        bids = quotations.map((q) {
          final cleanCode = q.loadCode?.trim();
          return Bid(
            id: q.id?.toString() ?? '',
            loadId: q.loadId?.toString() ?? '',
            partnerId: '',
            loadTitle: (cleanCode != null && cleanCode.isNotEmpty)
                ? cleanCode
                : 'Load #${q.loadId ?? ''}',
            routeSummary: '',
            customerOfferedPrice: q.quotedPrice,
            yourBidAmount: q.quotedPrice,
            status: _mapStatus(q.status),
            submittedAt: DateTime.tryParse(q.createdAt ?? '') ?? DateTime.now(),
            rawStatus: q.status.trim().isNotEmpty ? q.status.trim() : null,
          );
        }).toList();
      }

      if (statusFilter == null) return bids;
      return bids.where((b) => b.status == statusFilter).toList();
    } catch (_) {
      return [];
    }
  }

  Bid _mapLoadBidResponseToBid(
    LoadBidResponse res, {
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
  }) {
    final bid = res.bid;
    return Bid(
      id: bid?.id?.toString() ?? '',
      loadId: bid?.load?.toString() ?? loadId,
      partnerId: '',
      driverName: (bid?.driverName != null && bid!.driverName.isNotEmpty)
          ? bid.driverName
          : driverName,
      driverPhone: (bid?.driverMobileNumber != null &&
              bid!.driverMobileNumber.isNotEmpty)
          ? bid.driverMobileNumber
          : driverPhone,
      vehicleNumber: (bid?.truckNumber != null && bid!.truckNumber.isNotEmpty)
          ? bid.truckNumber
          : vehicleNumber,
      fleetOwnerId: fleetOwnerId,
      fleetName: (bid?.transporterName != null &&
              bid!.transporterName!.isNotEmpty)
          ? bid.transporterName
          : fleetName,
      loadTitle: loadTitle,
      routeSummary: routeSummary,
      customerOfferedPrice: customerOfferedPrice,
      yourBidAmount: (bid?.bidAmount ?? 0) > 0 ? bid!.bidAmount : yourBidAmount,
      status: status ?? _mapStatus(bid?.status ?? 'pending'),
      submittedAt: DateTime.tryParse(bid?.createdAt ?? '') ?? DateTime.now(),
      fleetApprovalNote:
          res.message.isNotEmpty ? res.message : fleetApprovalNote,
    );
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
    String? truckType,
    int? etaHours,
    String? vehicleId,
    String? transporterName,
    bool useLoadBidEndpoint = false,
    bool useFleetLoadBidEndpoint = false,
    String? fleetOwnerId,
    String? fleetName,
    BidStatus? status,
    String? fleetApprovalNote,
  }) async {
    final parsedLoadId = int.tryParse(loadId) ?? loadId;
    if (useFleetLoadBidEndpoint) {
      final res = await _api.submitFleetLoadBid(
        loadId: parsedLoadId,
        bidAmount: yourBidAmount.toStringAsFixed(2),
        etaHours: etaHours ?? 20,
        vehicleId: vehicleId,
        transporterName: transporterName ?? '',
      );
      return _mapLoadBidResponseToBid(
        res,
        loadId: loadId,
        loadTitle: loadTitle,
        routeSummary: routeSummary,
        customerOfferedPrice: customerOfferedPrice,
        yourBidAmount: yourBidAmount,
        driverName: driverName,
        driverPhone: driverPhone,
        vehicleNumber: vehicleNumber,
        fleetOwnerId: fleetOwnerId,
        fleetName: fleetName ?? transporterName,
        status: status,
        fleetApprovalNote: fleetApprovalNote,
      );
    }

    if (useLoadBidEndpoint) {
      final cleanDigits = (driverPhone ?? '').replaceAll(RegExp(r'\D'), '');
      final formattedMobile = cleanDigits.length > 10
          ? cleanDigits.substring(cleanDigits.length - 10)
          : cleanDigits;
      final formattedBidAmount =
          yourBidAmount == yourBidAmount.roundToDouble()
              ? yourBidAmount.toInt()
              : yourBidAmount;
      final res = await _api.submitLoadBid(
        loadId: parsedLoadId,
        driverMobileNumber: formattedMobile,
        driverName: driverName ?? '',
        truckNumber: vehicleNumber ?? '',
        truckType: truckType ?? '',
        bidAmount: formattedBidAmount,
        etaHours: etaHours ?? 18,
      );
      return _mapLoadBidResponseToBid(
        res,
        loadId: loadId,
        loadTitle: loadTitle,
        routeSummary: routeSummary,
        customerOfferedPrice: customerOfferedPrice,
        yourBidAmount: yourBidAmount,
        driverName: driverName,
        driverPhone: driverPhone,
        vehicleNumber: vehicleNumber,
        fleetOwnerId: fleetOwnerId,
        fleetName: fleetName,
        status: status,
        fleetApprovalNote: fleetApprovalNote,
      );
    }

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
