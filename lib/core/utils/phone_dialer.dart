import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Launches the platform native dialer using the `tel:` URI scheme.
class PhoneDialer {
  PhoneDialer._();

  static final RegExp _validPhoneRegex = RegExp(r'^\+?[0-9]{7,15}$');

  /// Normalizes and validates [rawPhone] before opening the native dialer.
  /// Shows `"Passenger phone number is unavailable."` if missing or invalid.
  static Future<void> callPassenger(
    BuildContext context,
    String? rawPhone, {
    String unavailableMessage = 'Passenger phone number is unavailable.',
  }) async {
    final cleaned = (rawPhone ?? '')
        .trim()
        .replaceAll(RegExp(r'[\s\-\(\)]'), '');

    if (cleaned.isEmpty || !_validPhoneRegex.hasMatch(cleaned)) {
      _showUnavailable(context, unavailableMessage);
      return;
    }

    final telUri = Uri(scheme: 'tel', path: cleaned);
    try {
      final launched = await launchUrl(
        telUri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        _showUnavailable(context, unavailableMessage);
      }
    } catch (_) {
      if (context.mounted) {
        _showUnavailable(context, unavailableMessage);
      }
    }
  }

  static void _showUnavailable(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
