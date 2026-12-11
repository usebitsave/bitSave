import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../app/app.locator.dart';
import '../../app/app.logger.dart';
import '../config/app_config.dart';
import '../services/secure_storage_service.dart';
import 'api_response.dart';
import 'interceptors.dart';

enum HttpMethod { get, post, postRefresh, patch, put, delete }

class ApiService {
  final log = getLogger('ApiService');

  late final Dio dio;

  ApiService() {
    dio = _createDio();
  }

  static const int _timeout = 45000;

  static final Map<String, String> _requestHeaders = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  Dio _createDio() {
    final options = BaseOptions(
      baseUrl: AppConfig.baseUrl,
      headers: _requestHeaders,
      connectTimeout: _timeout,
      receiveTimeout: _timeout,
      sendTimeout: _timeout,
    );

    final dioInstance = Dio(options);
    if (!kReleaseMode) {
      dioInstance.interceptors.add(logInterceptor);
    }
    dioInstance.interceptors.add(requestInterceptors);
    return dioInstance;
  }

  /// Ensure baseUrl matches current AppConfig
  void updateBaseUrl() {
    dio.options.baseUrl = AppConfig.baseUrl;
  }

  Future<ApiResponse> call({
    required HttpMethod method,
    required String endpoint,
    Map<String, dynamic>? reqBody,
    Map<String, dynamic>? reqParams,
    Map<String, dynamic>? customHeaders,
    FormData? formData,
    bool protected = true,
    bool useFormData = false,
  }) async {
    // Keep baseUrl synchronized with AppConfig
    dio.options.baseUrl = AppConfig.baseUrl;

    // Normalize endpoint slashes
    final formattedEndpoint = endpoint.startsWith('http')
        ? endpoint
        : (endpoint.startsWith('/') ? endpoint : '/$endpoint');

    // TEMPORARY UI-phase disconnect: local stub responses, no network.
    // See AppConfig.backendEnabled.
    if (!AppConfig.backendEnabled) {
      return _stubResponse(method, formattedEndpoint);
    }

    final headers = <String, dynamic>{
      ..._requestHeaders,
      if (customHeaders != null) ...customHeaders,
    };

    if (protected) {
      final token = await _getToken();
      if (token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    final options = Options(headers: headers);

    try {
      Response response;
      switch (method) {
        case HttpMethod.post:
        case HttpMethod.postRefresh:
          response = await dio.post(
            formattedEndpoint,
            queryParameters: reqParams,
            data: useFormData ? formData : reqBody,
            options: options,
          );
          break;

        case HttpMethod.get:
          response = await dio.get(
            formattedEndpoint,
            queryParameters: reqParams,
            options: options,
          );
          break;

        case HttpMethod.patch:
          response = await dio.patch(
            formattedEndpoint,
            data: useFormData ? formData : reqBody,
            options: options,
          );
          break;

        case HttpMethod.put:
          response = await dio.put(
            formattedEndpoint,
            data: useFormData ? formData : reqBody,
            options: options,
          );
          break;

        case HttpMethod.delete:
          response = await dio.delete(
            formattedEndpoint,
            data: useFormData ? formData : reqBody,
            options: options,
          );
          break;
      }

      return ApiResponse(response);
    } on DioError catch (e) {
      log.e("DioError on $formattedEndpoint: ${e.message}");

      if (e.response != null) {
        return ApiResponse(e.response!);
      }

      String message;
      int statusCode;
      switch (e.type) {
        case DioErrorType.connectTimeout:
          statusCode = 504;
          message = "Connection timed out. Check your network and try again.";
          break;
        case DioErrorType.receiveTimeout:
          statusCode = 504;
          message = "The server took too long to respond. Please try again.";
          break;
        case DioErrorType.sendTimeout:
          statusCode = 504;
          message = "Upload timed out. Check your connection and try again.";
          break;
        case DioErrorType.cancel:
          statusCode = 499;
          message = "The request was cancelled.";
          break;
        default:
          statusCode = 503;
          message =
              "Unable to connect. Check your internet connection and try again.";
          break;
      }

      return ApiResponse(
        Response(
          statusCode: statusCode,
          data: {"error": message},
          requestOptions: e.requestOptions,
        ),
      );
    } catch (e) {
      log.e("Unexpected error calling $formattedEndpoint: $e");
      return ApiResponse(
        Response(
          statusCode: 500,
          data: {"error": "Something went wrong. Please try again."},
          requestOptions: RequestOptions(path: formattedEndpoint),
        ),
      );
    }
  }

  /// Local success responses used while [AppConfig.backendEnabled] is false.
  /// Shapes mirror the real endpoints: auth → `{token}`, profile → user map,
  /// list GETs → `[]`, everything else → `{status: ok}`.
  Future<ApiResponse> _stubResponse(HttpMethod method, String endpoint) async {
    await Future.delayed(const Duration(milliseconds: 500));
    debugPrint('[backend disabled] stubbed ${method.name} $endpoint');

    final dynamic data;
    if (endpoint.contains(AppConfig.loginEndpoint) ||
        endpoint.contains(AppConfig.registerEndpoint)) {
      data = {'token': 'ui-preview-token'};
    } else if (endpoint.contains(AppConfig.forgotPasswordEndpoint)) {
      data = {
        'status': 'ok',
        'message':
            'If an account exists for this email, a reset code has been sent.',
      };
    } else if (endpoint.contains(AppConfig.verifyResetEndpoint)) {
      data = {
        'status': 'ok',
        'message':
            'Password reset successful. Please sign in with your new password.',
      };
    } else if (endpoint.contains(AppConfig.userMeEndpoint)) {
      final now = DateTime.now().toUtc().toIso8601String();
      data = {
        'id': 'local-ui-user',
        'email': 'demo@bitsave.io',
        'created_at': now,
        'updated_at': now,
      };
    } else if (method == HttpMethod.get &&
        (endpoint == AppConfig.walletsEndpoint ||
            endpoint == AppConfig.goalsEndpoint ||
            endpoint == AppConfig.transactionsEndpoint)) {
      data = <dynamic>[];
    } else {
      data = {'status': 'ok'};
    }

    return ApiResponse(
      Response(
        statusCode: 200,
        data: data,
        requestOptions: RequestOptions(path: endpoint),
      ),
    );
  }

  Future<String> _getToken() async {
    try {
      final secureStorage = locator<SecureStorageService>();
      final token = await secureStorage.getToken();
      return token ?? "";
    } catch (e) {
      log.w("Failed to read token from secure storage: $e");
      return "";
    }
  }
}
