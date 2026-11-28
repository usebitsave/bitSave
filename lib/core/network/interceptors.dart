import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';
import 'package:stacked_services/stacked_services.dart';

import '../../app/app.locator.dart';
import '../../ui/views/auth/session_expired_view.dart';
import '../services/secure_storage_service.dart';

bool _isHandlingUnauthorized = false;

const _unauthenticatedAuthPaths = <String>[
  '/auth/login',
  '/auth/register',
  '/auth/forgotpassword',
  '/auth/resetpassword',
  '/auth/verify-reset',
];

bool _isAuthCredentialRequest(String path) {
  final lower = path.toLowerCase();
  return _unauthenticatedAuthPaths.any((p) => lower.contains(p));
}

Future<void> _handleSessionExpired() async {
  if (_isHandlingUnauthorized) return;
  _isHandlingUnauthorized = true;

  try {
    await locator<SecureStorageService>().clearAuth();
  } catch (e) {
    if (kDebugMode) {
      debugPrint('[401 Handler] Failed to clear auth storage: $e');
    }
  }

  final navState = StackedService.navigatorKey?.currentState;
  if (navState != null) {
    navState.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const SessionExpiredView()),
      (route) => false,
    );
  }

  Future.delayed(const Duration(seconds: 2), () {
    _isHandlingUnauthorized = false;
  });
}

final logInterceptor = PrettyDioLogger(
  requestHeader: true,
  requestBody: true,
  responseBody: true,
  responseHeader: false,
  error: true,
  compact: true,
  maxWidth: 90,
);

final requestInterceptors = InterceptorsWrapper(
  onRequest: (RequestOptions options, RequestInterceptorHandler handler) {
    handler.next(options);
  },
  onResponse: (Response response, ResponseInterceptorHandler handler) {
    handler.next(response);
  },
  onError: (DioError dioError, ErrorInterceptorHandler handler) async {
    final statusCode = dioError.response?.statusCode;
    if (kDebugMode) {
      debugPrint(
          '[API Error] ${dioError.requestOptions.path} -> $statusCode: ${dioError.response?.data}');
    }
    if (statusCode == 401 &&
        !_isAuthCredentialRequest(dioError.requestOptions.path)) {
      await _handleSessionExpired();
    }
    // Always pass to caller so ViewModels can handle their own states
    handler.next(dioError);
  },
);