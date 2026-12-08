import 'package:dio/dio.dart';

/// Wraps a raw [Response] and exposes one, user-safe error message.
///
/// All network failures, validation errors and server errors are translated
/// here so screens never show raw JSON, HTML pages or HTTP jargon.
class ApiResponse {
  final Response response;

  ApiResponse(this.response);

  dynamic get data => response.data;

  int? get statusCode => response.statusCode;

  bool get isSuccess {
    final code = response.statusCode ?? 500;
    return code >= 200 && code < 300;
  }

  /// Friendly, user-facing explanation for a failed request.
  String get errorMessage => ApiErrorMapper.message(
        statusCode: statusCode,
        data: response.data,
        statusMessage: response.statusMessage,
      );
}

/// Central mapping of HTTP status codes and API error bodies to copy that can
/// be shown directly to a user.
class ApiErrorMapper {
  static const String _genericMessage =
      'Something went wrong. Please try again.';
  static const String _unavailableMessage =
      'bitSave is temporarily unavailable. Please try again in a moment.';

  /// Returns the best available message for [data], falling back to a
  /// status-based message. A server message is preferred for client errors
  /// (4xx) because it usually explains what the user must change. Server
  /// errors (5xx) use our own copy unless the API returned something safe and
  /// non-technical.
  static String message({
    required int? statusCode,
    dynamic data,
    String? statusMessage,
  }) {
    final serverMessage = _extractMessage(data);

    if (serverMessage != null) {
      final isClientError = statusCode != null && statusCode < 500;
      final isSafeServerMessage =
          statusCode != null && statusCode >= 500 && _isSafeCopy(serverMessage);
      if (isClientError || isSafeServerMessage) {
        return _clamp(serverMessage);
      }
    }

    return _fallbackMessage(statusCode);
  }

  static String _fallbackMessage(int? statusCode) {
    switch (statusCode) {
      case 400:
        return 'Please check the details you entered and try again.';
      case 401:
        return 'Your session has expired. Please sign in again.';
      case 403:
        return 'You do not have permission to do that.';
      case 404:
        return 'We could not find what you were looking for.';
      case 408:
      case 504:
        return 'The request timed out. Check your connection and try again.';
      case 409:
        return 'That action conflicts with your current data. Refresh and try again.';
      case 422:
        return 'Some of the details are invalid. Please review and try again.';
      case 429:
        return 'Too many attempts. Please wait a moment and try again.';
      case 499:
        return 'The request was cancelled.';
      case 500:
        return 'Something went wrong on our side. Please try again.';
      case 502:
      case 503:
        return _unavailableMessage;
      default:
        return _genericMessage;
    }
  }

  /// Pulls a readable message out of the common API error shapes:
  /// `{message}`, `{error}`, `{detail}`, `{'error': {'message'}}`,
  /// `{errors: {field: [message]}}`, plain strings and lists.
  static String? _extractMessage(dynamic data) {
    if (data == null) return null;

    if (data is String) {
      final text = data.trim();
      if (text.isEmpty || _isMarkup(text)) return null;
      return text;
    }

    if (data is List) {
      for (final item in data) {
        final message = _extractMessage(item);
        if (message != null) return message;
      }
      return null;
    }

    if (data is Map) {
      for (final key in const ['message', 'error', 'detail', 'description']) {
        final message = _extractValue(data[key]);
        if (message != null) return message;
      }

      final errors = data['errors'];
      if (errors != null) {
        final message = _extractValidationErrors(errors);
        if (message != null) return message;
      }
    }

    return null;
  }

  static String? _extractValue(dynamic value) {
    if (value == null) return null;
    if (value is String) {
      final text = value.trim();
      if (text.isEmpty || _isMarkup(text)) return null;
      return text;
    }
    if (value is Map) {
      for (final key in const ['message', 'error', 'detail', 'description']) {
        final message = _extractValue(value[key]);
        if (message != null) return message;
      }
      return null;
    }
    if (value is List) {
      for (final item in value) {
        final message = _extractValue(item);
        if (message != null) return message;
      }
    }
    return null;
  }

  /// `{"errors": {"email": ["Invalid email"]}}` → `"Email: Invalid email"`.
  static String? _extractValidationErrors(dynamic errors) {
    if (errors is String) {
      final text = errors.trim();
      return text.isEmpty ? null : text;
    }
    if (errors is Map && errors.isNotEmpty) {
      for (final entry in errors.entries) {
        final fieldMessage = _extractValue(entry.value);
        if (fieldMessage == null) continue;
        final field = _humanizeField(entry.key.toString());
        return field.isEmpty ? fieldMessage : '$field: $fieldMessage';
      }
      return null;
    }
    if (errors is List && errors.isNotEmpty) {
      return _extractValue(errors);
    }
    return null;
  }

  static String _humanizeField(String key) {
    if (key.isEmpty) return '';
    final spaced = key.replaceAll('_', ' ').trim();
    return spaced[0].toUpperCase() + spaced.substring(1);
  }

  /// Rejects HTML/XML error pages and JSON fragments so raw payloads never
  /// reach the user.
  static bool _isMarkup(String text) {
    final lower = text.toLowerCase();
    return text.startsWith('<') ||
        lower.contains('<html') ||
        lower.contains('<!doctype') ||
        lower.contains('</');
  }

  /// 5xx messages are only surfaced when they look like short, human copy.
  static bool _isSafeCopy(String message) {
    if (message.length > 160) return false;
    final lower = message.toLowerCase();
    const technicalMarkers = [
      'exception',
      'traceback',
      'stack trace',
      'stacktrace',
      'sql',
      'errno',
      'undefined index',
      'typeerror',
      'null pointer',
      'render server',
    ];
    return !technicalMarkers.any(lower.contains);
  }

  static String _clamp(String message) {
    const maxLength = 220;
    if (message.length <= maxLength) return message;
    return '${message.substring(0, maxLength).trimRight()}…';
  }
}
