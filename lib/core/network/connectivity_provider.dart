import 'dart:async';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'api_endpoints.dart';

/// Tracks transient network drops / slow connections without forcing
/// an active partner offline or killing ongoing trip sessions.
class ConnectivityMonitor extends ChangeNotifier {
  ConnectivityMonitor._();
  static final ConnectivityMonitor instance = ConnectivityMonitor._();

  bool _isReconnecting = false;
  bool get isReconnecting => _isReconnecting;

  Timer? _probeTimer;
  bool _isProbing = false;

  void reportConnectionIssue() {
    if (!_isReconnecting) {
      _isReconnecting = true;
      notifyListeners();
    }
    _startProbeTimer();
  }

  void reportConnected() {
    _probeTimer?.cancel();
    _probeTimer = null;
    if (_isReconnecting) {
      _isReconnecting = false;
      notifyListeners();
    }
  }

  void _startProbeTimer() {
    _probeTimer ??= Timer.periodic(const Duration(seconds: 4), (_) {
      checkNow();
    });
  }

  Future<bool> checkNow() async {
    if (_isProbing) return !_isReconnecting;
    _isProbing = true;
    try {
      final host = Uri.parse(ApiEndpoints.baseUrl).host;
      final result = await InternetAddress.lookup(host)
          .timeout(const Duration(seconds: 2));
      if (result.isNotEmpty && result.first.rawAddress.isNotEmpty) {
        reportConnected();
        return true;
      }
    } catch (_) {
      if (!_isReconnecting) {
        _isReconnecting = true;
        notifyListeners();
      }
    } finally {
      _isProbing = false;
    }
    return false;
  }

  @override
  void dispose() {
    _probeTimer?.cancel();
    super.dispose();
  }
}

/// Dio interceptor that updates [ConnectivityMonitor] on network/timeout errors
/// and clears the banner as soon as any request succeeds.
class ConnectivityInterceptor extends Interceptor {
  final ConnectivityMonitor _monitor;

  ConnectivityInterceptor({ConnectivityMonitor? monitor})
      : _monitor = monitor ?? ConnectivityMonitor.instance;

  static bool isConnectivityError(DioException err) {
    if (err.type == DioExceptionType.connectionError ||
        err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.sendTimeout) {
      return true;
    }
    if (err.type == DioExceptionType.unknown && err.error is SocketException) {
      return true;
    }
    return false;
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    _monitor.reportConnected();
    super.onResponse(response, handler);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (isConnectivityError(err)) {
      _monitor.reportConnectionIssue();
    }
    super.onError(err, handler);
  }
}

class ConnectivityNotifier extends StateNotifier<bool> {
  final ConnectivityMonitor _monitor;

  ConnectivityNotifier(this._monitor) : super(_monitor.isReconnecting) {
    _monitor.addListener(_onChanged);
  }

  void _onChanged() {
    if (state != _monitor.isReconnecting) {
      state = _monitor.isReconnecting;
    }
  }

  @override
  void dispose() {
    _monitor.removeListener(_onChanged);
    super.dispose();
  }
}

/// Emits `true` when the app is experiencing a dropped or slow connection.
final connectivityProvider =
    StateNotifierProvider<ConnectivityNotifier, bool>((ref) {
  return ConnectivityNotifier(ConnectivityMonitor.instance);
});
