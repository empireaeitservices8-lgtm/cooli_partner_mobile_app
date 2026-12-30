import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Representation of a single logged API call event
class ApiLogEntry {
  final String id;
  final DateTime timestamp;
  final String type; // 'REQUEST', 'RESPONSE', 'ERROR'
  final String method;
  final String url;
  final int? statusCode;
  final int? durationMs;
  final dynamic headers;
  final dynamic body;
  final String? errorMessage;

  ApiLogEntry({
    required this.id,
    required this.timestamp,
    required this.type,
    required this.method,
    required this.url,
    this.statusCode,
    this.durationMs,
    this.headers,
    this.body,
    this.errorMessage,
  });

  bool get isSuccess =>
      statusCode != null && statusCode! >= 200 && statusCode! < 300;
  bool get isError =>
      type == 'ERROR' || (statusCode != null && statusCode! >= 400);
}

/// Global stream/list of in-memory logs so the app UI can display them live
class ApiLogBuffer {
  static final List<ApiLogEntry> _logs = [];
  static final ValueNotifier<List<ApiLogEntry>> logsNotifier =
      ValueNotifier<List<ApiLogEntry>>([]);

  static List<ApiLogEntry> get logs => List.unmodifiable(_logs);

  static void addLog(ApiLogEntry entry) {
    _logs.insert(0, entry);
    if (_logs.length > 200) {
      _logs.removeLast();
    }
    logsNotifier.value = List.from(_logs);
  }

  static void clear() {
    _logs.clear();
    logsNotifier.value = [];
  }
}

/// A comprehensive, high-visibility Dio Console Logger Interceptor
/// Formats and logs all API calls, responses, timings, and errors to the console
class ApiConsoleLogger extends Interceptor {
  final bool enableConsoleLog;

  static bool isFleetMode = false;
  static bool isBlackbuckMode = false;
  static bool isRiderMode = false;
  static bool isPorterMode = false;

  ApiConsoleLogger({this.enableConsoleLog = true});

  static const List<String> _fleetPrefixes = [
    '/api/fleet/',
    '/driver/',
    '/vehicles/',
  ];

  String? _consoleApiLabel(RequestOptions options) {
    if (!enableConsoleLog) return null;
    final path = options.uri.path.toLowerCase();
    for (final prefix in _fleetPrefixes) {
      if (path.startsWith(prefix)) {
        return 'FLEET';
      }
    }
    if (isFleetMode) {
      return 'FLEET';
    }
    if (path.startsWith('/api/rider/') ||
        path.startsWith('/api/rider-bookings/') ||
        isRiderMode) {
      return 'RIDER';
    }
    if (path.startsWith('/api/porter/') ||
        path.startsWith('/api/parcel-bookings/') ||
        path.startsWith('/api/goods/') ||
        path.startsWith('/api/driver/goods/') ||
        isPorterMode) {
      return 'PORTER';
    }
    return null;
  }

  static const String _lineSeparator =
      '──────────────────────────────────────────────────────────────────────────────';

  String _formatJson(dynamic data) {
    if (data == null) return 'null';
    try {
      if (data is FormData) {
        final formatted = <String, dynamic>{
          'fields': {
            for (final entry in data.fields) entry.key: entry.value,
          },
          'files': data.files
              .map((entry) => {
                    'field': entry.key,
                    'filename': entry.value.filename,
                    'length': entry.value.length,
                  })
              .toList(),
        };
        return const JsonEncoder.withIndent('  ').convert(formatted);
      }
      if (data is String) {
        final parsed = jsonDecode(data);
        return const JsonEncoder.withIndent('  ').convert(parsed);
      }
      return const JsonEncoder.withIndent('  ').convert(data);
    } catch (_) {
      return data.toString();
    }
  }

  dynamic _loggedBody(RequestOptions options, dynamic body) {
    return body;
  }

  void _debugPrintBody(String label, dynamic body) {
    debugPrint('│ $label:');
    final formatted = _formatJson(body);
    for (final line in formatted.split('\n')) {
      if (line.length <= 800) {
        debugPrint('│   $line');
      } else {
        for (var i = 0; i < line.length; i += 800) {
          final end = (i + 800 < line.length) ? i + 800 : line.length;
          debugPrint('│   ${line.substring(i, end)}');
        }
      }
    }
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra['request_start_time'] = DateTime.now().millisecondsSinceEpoch;
    final loggedBody = _loggedBody(options, options.data);

    final url = options.uri.toString();
    final method = options.method.toUpperCase();

    // Store in live buffer
    ApiLogBuffer.addLog(
      ApiLogEntry(
        id: '${options.extra['request_start_time']}_req',
        timestamp: DateTime.now(),
        type: 'REQUEST',
        method: method,
        url: url,
        headers: options.headers,
        body: loggedBody,
      ),
    );

    final apiLabel = _consoleApiLabel(options);
    if (apiLabel != null) {
      final authHeader = options.headers['Authorization']?.toString();
      debugPrint('\n┌$_lineSeparator');
      debugPrint('│ 🚀 [$apiLabel API] ── $method $url');
      debugPrint('│ 🔑 Authorization: ${authHeader ?? '<NONE>'}');
      if (loggedBody != null) {
        debugPrint('├$_lineSeparator');
        _debugPrintBody('📤 Request Body', loggedBody);
      }
      debugPrint('└$_lineSeparator\n');
    }

    super.onRequest(options, handler);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final startTime =
        response.requestOptions.extra['request_start_time'] as int?;
    final durationMs = startTime != null
        ? DateTime.now().millisecondsSinceEpoch - startTime
        : null;

    final method = response.requestOptions.method.toUpperCase();
    final url = response.requestOptions.uri.toString();
    final statusCode = response.statusCode ?? 200;
    final loggedBody = _loggedBody(response.requestOptions, response.data);

    // Store in live buffer
    ApiLogBuffer.addLog(
      ApiLogEntry(
        id: '${DateTime.now().millisecondsSinceEpoch}_res',
        timestamp: DateTime.now(),
        type: 'RESPONSE',
        method: method,
        url: url,
        statusCode: statusCode,
        durationMs: durationMs,
        body: loggedBody,
      ),
    );

    final apiLabel = _consoleApiLabel(response.requestOptions);
    if (apiLabel != null) {
      final statusIcon = (statusCode >= 200 && statusCode < 300) ? '✅' : '⚠️';

      debugPrint('\n┌$_lineSeparator');
      debugPrint(
        '│ $statusIcon [$apiLabel RESPONSE: $statusCode] ── $method $url (${durationMs ?? '?'} ms)',
      );
      debugPrint('├$_lineSeparator');

      if (loggedBody != null) {
        _debugPrintBody('📥 Response Body', loggedBody);
      } else {
        debugPrint('│ 📥 Response Body: <EMPTY>');
      }

      debugPrint('└$_lineSeparator\n');
    }

    super.onResponse(response, handler);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final startTime = err.requestOptions.extra['request_start_time'] as int?;
    final durationMs = startTime != null
        ? DateTime.now().millisecondsSinceEpoch - startTime
        : null;

    final method = err.requestOptions.method.toUpperCase();
    final url = err.requestOptions.uri.toString();
    final statusCode = err.response?.statusCode;
    final loggedBody = _loggedBody(err.requestOptions, err.response?.data);

    // Store in live buffer
    ApiLogBuffer.addLog(
      ApiLogEntry(
        id: '${DateTime.now().millisecondsSinceEpoch}_err',
        timestamp: DateTime.now(),
        type: 'ERROR',
        method: method,
        url: url,
        statusCode: statusCode,
        durationMs: durationMs,
        body: loggedBody,
        errorMessage: err.message,
      ),
    );

    final apiLabel = _consoleApiLabel(err.requestOptions);
    if (apiLabel != null) {
      debugPrint('\n┌$_lineSeparator');
      debugPrint(
        '│ ❌ [$apiLabel API ERROR: ${statusCode ?? 'NETWORK/TIMEOUT'}] ── $method $url (${durationMs ?? '?'} ms)',
      );
      debugPrint('├$_lineSeparator');
      debugPrint('│ ❗ Error Type: ${err.type}');
      debugPrint('│ ❗ Message   : ${err.message}');

      if (err.response?.data != null) {
        final dataStr = err.response!.data.toString().trim();
        final isHtml = dataStr.startsWith('<!DOCTYPE') ||
            dataStr.startsWith('<html') ||
            dataStr.contains('</html>');
        debugPrint('│ 📥 Error Response:');
        if (isHtml) {
          debugPrint(
              '│   [HTML ${statusCode ?? 404} Page - Endpoint route not registered in Django backend URLconf]');
        } else {
          debugPrint(
              '│   ${_formatJson(err.response?.data).replaceAll('\n', '\n│   ')}');
        }
      }

      debugPrint('└$_lineSeparator\n');
    }

    super.onError(err, handler);
  }
}
