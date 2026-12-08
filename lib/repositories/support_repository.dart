import '../models/models.dart';
import 'api/driver_api_repository.dart';

abstract class SupportRepository {
  Future<List<SupportTicket>> getTickets();
  Future<SupportTicket> createTicket(
      String subject, SupportCategory category, String message);
  Future<SupportTicket> replyToTicket(String ticketId, String message);
}

class ApiSupportRepository implements SupportRepository {
  final DriverApiRepository _api;

  ApiSupportRepository(this._api);

  SupportCategory _mapCategory(String? raw) {
    return switch (raw?.toLowerCase()) {
      'account' => SupportCategory.account,
      'jobs' || 'booking' || 'trip' => SupportCategory.jobs,
      'payments' || 'payment' || 'wallet' => SupportCategory.payments,
      'vehicle' => SupportCategory.vehicle,
      'documents' || 'document' => SupportCategory.documents,
      _ => SupportCategory.technical,
    };
  }

  SupportTicketStatus _mapStatus(String? raw) {
    return switch (raw?.toLowerCase()) {
      'in_progress' || 'inprogress' || 'pending' => SupportTicketStatus.inProgress,
      'resolved' => SupportTicketStatus.resolved,
      'closed' => SupportTicketStatus.closed,
      _ => SupportTicketStatus.open,
    };
  }

  SupportTicket _mapTicket(Map<String, dynamic> raw) {
    final id = raw['id']?.toString() ?? '';
    final createdAt =
        DateTime.tryParse(raw['created_at']?.toString() ?? '') ?? DateTime.now();
    final updatedAt =
        DateTime.tryParse(raw['updated_at']?.toString() ?? '') ?? createdAt;
    final List<SupportMessage> messages = [];

    if (raw['messages'] is List) {
      for (final m in raw['messages'] as List) {
        if (m is Map) {
          messages.add(SupportMessage(
            id: m['id']?.toString() ?? '',
            sender: (m['sender'] ?? 'user').toString(),
            text: (m['text'] ?? m['message'] ?? '').toString(),
            timestamp: DateTime.tryParse(m['created_at']?.toString() ?? '') ??
                updatedAt,
          ));
        }
      }
    } else if (raw['description'] != null || raw['message'] != null) {
      messages.add(SupportMessage(
        id: 'msg-$id',
        sender: 'user',
        text: (raw['description'] ?? raw['message'] ?? '').toString(),
        timestamp: createdAt,
      ));
    }

    return SupportTicket(
      id: id,
      ticketNumber: (raw['ticket_number'] ?? 'TCK-$id').toString(),
      subject: (raw['subject'] ?? raw['title'] ?? 'Support Ticket').toString(),
      category: _mapCategory(raw['category']?.toString()),
      status: _mapStatus(raw['status']?.toString()),
      messages: messages,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  @override
  Future<List<SupportTicket>> getTickets() async {
    try {
      final rawList = await _api.getSupportTickets();
      return rawList.map(_mapTicket).toList();
    } catch (_) {
      return [];
    }
  }

  @override
  Future<SupportTicket> createTicket(
      String subject, SupportCategory category, String message) async {
    final res = await _api.createSupportTicket({
      'subject': subject,
      'category': category.name,
      'description': message,
      'message': message,
    });
    return _mapTicket(res);
  }

  @override
  Future<SupportTicket> replyToTicket(String ticketId, String message) async {
    final id = int.tryParse(ticketId) ?? ticketId;
    final res = await _api.replySupportTicket(id, {'message': message});
    return _mapTicket(res);
  }
}
