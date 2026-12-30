import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import '../repositories/api/driver_api_repository.dart';

class BookingDismissalEvent {
  final Set<String> candidateIds;
  final String reason;
  final bool isCancelled;
  final bool isTaken;

  const BookingDismissalEvent({
    required this.candidateIds,
    this.reason = '',
    this.isCancelled = false,
    this.isTaken = false,
  });

  String get displayMessage {
    if (reason.trim().isNotEmpty) {
      return reason.trim();
    }
    if (isTaken) {
      return 'Booking was accepted by another driver.';
    }
    return 'Ride booking cancelled';
  }
}

class FcmService {
  FcmService._();

  static final FcmService instance = FcmService._();

  final StreamController<BookingDismissalEvent> _dismissalController =
      StreamController<BookingDismissalEvent>.broadcast();
  final StreamController<Set<String>> _newBookingController =
      StreamController<Set<String>>.broadcast();

  Stream<BookingDismissalEvent> get dismissalStream =>
      _dismissalController.stream;
  Stream<Set<String>> get newBookingStream => _newBookingController.stream;

  bool _initialized = false;
  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<RemoteMessage>? _onMessageSub;
  StreamSubscription<RemoteMessage>? _onMessageOpenedSub;

  Future<void> initialize(DriverApiRepository apiRepository) async {
    if (_initialized) return;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      if (Firebase.apps.isEmpty) return;
      _initialized = true;

      unawaited(apiRepository.syncFcmToken());

      _tokenRefreshSub ??=
          FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
        unawaited(apiRepository.syncFcmToken(token: newToken));
      });

      _onMessageSub ??= FirebaseMessaging.onMessage.listen((message) {
        handleMessageData(message.data);
      });

      _onMessageOpenedSub ??=
          FirebaseMessaging.onMessageOpenedApp.listen((message) {
        handleMessageData(message.data);
      });
    } catch (_) {}
  }

  void handleMessageData(Map<String, dynamic> data) {
    debugPrint('[FCM] message data: $data');
    final newBookingIds = parseNewBookingIds(data);
    if (newBookingIds.isNotEmpty) {
      _newBookingController.add(newBookingIds);
      return;
    }
    final event = parseDismissalMessage(data);
    if (event != null) {
      _dismissalController.add(event);
    }
  }

  static Set<String> parseNewBookingIds(Map<String, dynamic> data) {
    if (data.isEmpty) return const {};
    final type = data['type']?.toString().trim().toLowerCase() ?? '';
    final event = data['event']?.toString().trim().toLowerCase() ?? '';
    final action = data['action']?.toString().trim().toLowerCase() ?? '';
    final isNewBooking = type == 'new_booking' ||
        event == 'new_booking' ||
        action == 'show_booking_request';
    if (!isNewBooking) return const {};

    final ids = <String>{};
    for (final key in const [
      'booking_id',
      'local_booking_id',
      'external_booking_id',
      'id',
    ]) {
      final raw = data[key]?.toString().trim() ?? '';
      if (raw.isEmpty || raw.toLowerCase() == 'null') continue;
      ids.add(raw);
      final digits = raw.replaceAll(RegExp(r'^[^\d]+'), '');
      if (digits.isNotEmpty) ids.add(digits);
    }
    return ids;
  }

  static BookingDismissalEvent? parseDismissalMessage(
    Map<String, dynamic> data,
  ) {
    if (data.isEmpty) return null;
    final type = data['type']?.toString().trim().toLowerCase() ?? '';
    final event = data['event']?.toString().trim().toLowerCase() ?? '';
    final action = data['action']?.toString().trim().toLowerCase() ?? '';
    final status = data['status']?.toString().trim().toLowerCase() ?? '';
    final isCancelledFlag =
        data['is_cancelled']?.toString().trim().toLowerCase() == 'true' ||
            data['is_cancelled'] == true;

    final isDismissal = action == 'dismiss_booking_request' ||
        type == 'booking_cancelled' ||
        type == 'booking_taken' ||
        event == 'booking_cancelled' ||
        event == 'booking_taken' ||
        isCancelledFlag ||
        status == 'cancelled' ||
        status == 'canceled' ||
        status == 'driver_assigned' ||
        status == 'expired';

    if (!isDismissal) return null;

    final ids = <String>{};
    for (final key in const [
      'booking_id',
      'local_booking_id',
      'external_booking_id',
      'id',
    ]) {
      final raw = data[key]?.toString().trim() ?? '';
      if (raw.isEmpty || raw.toLowerCase() == 'null') continue;
      ids.add(raw);
      final digits = raw.replaceAll(RegExp(r'^[^\d]+'), '');
      if (digits.isNotEmpty) ids.add(digits);
    }

    if (ids.isEmpty) return null;

    return BookingDismissalEvent(
      candidateIds: ids,
      reason: (data['message'] ??
              data['cancellation_message'] ??
              data['reason'] ??
              '')
          .toString(),
      isCancelled: isCancelledFlag ||
          type == 'booking_cancelled' ||
          event == 'booking_cancelled' ||
          status == 'cancelled' ||
          status == 'canceled',
      isTaken: type == 'booking_taken' || event == 'booking_taken',
    );
  }

  void dispose() {
    _tokenRefreshSub?.cancel();
    _onMessageSub?.cancel();
    _onMessageOpenedSub?.cancel();
    _tokenRefreshSub = null;
    _onMessageSub = null;
    _onMessageOpenedSub = null;
    _initialized = false;
  }
}
