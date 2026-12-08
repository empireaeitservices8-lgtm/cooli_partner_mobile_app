import '../models/models.dart';
import 'api/driver_api_repository.dart';

abstract class NotificationRepository {
  Future<List<AppNotification>> getNotifications();
  Future<void> markAsRead(String notificationId);
  Future<void> markAllAsRead();
}

class ApiNotificationRepository implements NotificationRepository {
  final DriverApiRepository _api;

  ApiNotificationRepository(this._api);

  NotificationCategory _inferCategory(String title, String message) {
    final text = '$title $message'.toLowerCase();
    if (text.contains('pay') || text.contains('wallet') || text.contains('withdraw') || text.contains('earn')) {
      return NotificationCategory.payments;
    }
    if (text.contains('doc') || text.contains('kyc') || text.contains('licen') || text.contains('approv')) {
      return NotificationCategory.documents;
    }
    if (text.contains('offer') || text.contains('bonus') || text.contains('promo')) {
      return NotificationCategory.promotions;
    }
    if (text.contains('ride') || text.contains('trip') || text.contains('book') || text.contains('load') || text.contains('job')) {
      return NotificationCategory.jobs;
    }
    return NotificationCategory.system;
  }

  @override
  Future<List<AppNotification>> getNotifications() async {
    try {
      final apiItems = await _api.getNotifications();
      return apiItems.map((n) {
        return AppNotification(
          id: n.id?.toString() ?? '',
          title: n.title,
          message: n.message,
          category: _inferCategory(n.title, n.message),
          timestamp: DateTime.tryParse(n.createdAt ?? '') ?? DateTime.now(),
          isRead: n.isRead,
        );
      }).toList();
    } catch (_) {
      return [];
    }
  }

  @override
  Future<void> markAsRead(String notificationId) async {
    final id = int.tryParse(notificationId) ?? notificationId;
    try {
      await _api.markNotificationRead(id);
    } catch (_) {}
  }

  @override
  Future<void> markAllAsRead() async {
    try {
      await _api.markAllNotificationsRead();
    } catch (_) {}
  }
}
