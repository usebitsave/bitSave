import 'package:dio/dio.dart';

class ApiResponse {
  final Response response;

  ApiResponse(this.response);

  dynamic get data => response.data;

  int? get statusCode => response.statusCode;

  bool get isSuccess {
    final code = response.statusCode ?? 500;
    return code >= 200 && code < 300;
  }

  String get errorMessage {
    if (response.statusCode == 503) {
      return 'Backend service unavailable (503). The Render server failed to wake up (hibernate-wake-error).';
    }
    if (response.statusCode == 502) {
      return 'Bad gateway (502). The backend server is down or restarting.';
    }
    if (response.statusCode == 504) {
      return 'Gateway timeout (504). The server took too long to respond.';
    }
    if (response.data != null) {
      if (response.data is Map) {
        final map = response.data as Map;
        if (map.containsKey('error') && map['error'] != null) {
          return map['error'].toString();
        }
        if (map.containsKey('message') && map['message'] != null) {
          return map['message'].toString();
        }
      } else if (response.data is String && (response.data as String).isNotEmpty) {
        return response.data as String;
      }
    }
    return response.statusMessage ?? 'An unexpected error occurred';
  }
}
