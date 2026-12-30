import 'package:dio/dio.dart';

/// Standardized API Exception for COOLI Partner
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final dynamic data;
  final String? endpoint;

  ApiException({
    required String message,
    this.statusCode,
    this.data,
    this.endpoint,
  }) : message = sanitizeMessage(message, statusCode: statusCode);

  static bool looksLikeHtmlOrTechnical(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return false;
    final lower = trimmed.toLowerCase();
    if (lower.contains('<!doctype') ||
        lower.contains('<html') ||
        lower.contains('<head') ||
        lower.contains('<body') ||
        lower.contains('<title') ||
        lower.contains('<div') ||
        lower.contains('<h1') ||
        lower.contains('<h2') ||
        lower.contains('<p>') ||
        lower.contains('<pre') ||
        lower.contains('<script') ||
        lower.contains('<style') ||
        lower.contains('traceback (most recent call last)') ||
        lower.contains('exception value:') ||
        lower.contains('operationalerror') ||
        lower.contains('programmingerror') ||
        lower.contains('syntaxerror')) {
      return true;
    }
    return false;
  }

  static String sanitizeMessage(String raw, {int? statusCode}) {
    if (statusCode != null && statusCode >= 500 && statusCode <= 599) {
      return 'Server issue. Please try again later.';
    }
    final cleaned = raw.trim();
    if (cleaned.isEmpty || looksLikeHtmlOrTechnical(cleaned)) {
      if (statusCode == 401) {
        return 'Unauthorized. Please login again.';
      }
      if (statusCode == 403) {
        return 'You do not have permission for this action.';
      }
      return 'Something went wrong. Please try again.';
    }
    return cleaned;
  }

  factory ApiException.fromDioError(DioException dioError) {
    final endpoint = dioError.requestOptions.path;
    final statusCode = dioError.response?.statusCode;
    final responseData = dioError.response?.data;

    String extractMessage(dynamic data) {
      if (data == null) return '';
      if (data is String) return data;
      if (data is Map) {
        if (data.containsKey('detail')) return data['detail'].toString();
        if (data.containsKey('message')) return data['message'].toString();
        if (data.containsKey('error')) return data['error'].toString();
        // Check for field-level errors (e.g., {"mobile": ["Invalid phone number"]})
        final buffer = StringBuffer();
        data.forEach((key, value) {
          if (value is List) {
            buffer.writeln('$key: ${value.join(', ')}');
          } else {
            buffer.writeln('$key: $value');
          }
        });
        final joined = buffer.toString().trim();
        if (joined.isNotEmpty) return joined;
      }
      return data.toString();
    }

    final backendMsg = extractMessage(responseData);

    switch (dioError.type) {
      case DioExceptionType.connectionTimeout:
        return ApiException(
          message: 'Connection timeout with the server. Please check your internet connection.',
          statusCode: statusCode,
          endpoint: endpoint,
          data: responseData,
        );
      case DioExceptionType.sendTimeout:
        return ApiException(
          message: 'Send timeout. Failed to transmit data within time limit.',
          statusCode: statusCode,
          endpoint: endpoint,
          data: responseData,
        );
      case DioExceptionType.receiveTimeout:
        return ApiException(
          message: 'Receive timeout. Server took too long to respond.',
          statusCode: statusCode,
          endpoint: endpoint,
          data: responseData,
        );
      case DioExceptionType.badResponse:
        final status = statusCode ?? 0;
        if (status >= 500 && status <= 599) {
          return ApiException(
            message: 'Server issue. Please try again later.',
            statusCode: status,
            endpoint: endpoint,
            data: responseData,
          );
        }
        if (backendMsg.isNotEmpty && !looksLikeHtmlOrTechnical(backendMsg)) {
          return ApiException(
            message: backendMsg,
            statusCode: status,
            endpoint: endpoint,
            data: responseData,
          );
        }
        if (status == 401) {
          return ApiException(
            message: 'Unauthorized. Please login again.',
            statusCode: status,
            endpoint: endpoint,
            data: responseData,
          );
        } else if (status == 403) {
          return ApiException(
            message: 'You do not have permission for this action.',
            statusCode: status,
            endpoint: endpoint,
            data: responseData,
          );
        }
        return ApiException(
          message: 'Something went wrong. Please try again.',
          statusCode: status,
          endpoint: endpoint,
          data: responseData,
        );
      case DioExceptionType.cancel:
        return ApiException(
          message: 'Request was cancelled.',
          statusCode: statusCode,
          endpoint: endpoint,
        );
      case DioExceptionType.connectionError:
        return ApiException(
          message: 'Network connection error. Check your internet connection.',
          statusCode: statusCode,
          endpoint: endpoint,
        );
      case DioExceptionType.unknown:
      default:
        final fallback = (backendMsg.isNotEmpty &&
                !looksLikeHtmlOrTechnical(backendMsg))
            ? backendMsg
            : 'Something went wrong. Please try again.';
        return ApiException(
          message: fallback,
          statusCode: statusCode,
          endpoint: endpoint,
          data: responseData,
        );
    }
  }

  @override
  String toString() => message;
}
