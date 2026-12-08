import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bitSave/core/network/api_response.dart';

ApiResponse _response(int statusCode, dynamic data) {
  return ApiResponse(
    Response(
      statusCode: statusCode,
      data: data,
      requestOptions: RequestOptions(path: '/test'),
    ),
  );
}

void main() {
  group('ApiResponse.errorMessage', () {
    test('prefers a readable server message for client errors', () {
      final response = _response(409, {'message': 'Email already registered'});
      expect(response.errorMessage, 'Email already registered');
    });

    test('uses a friendly fallback when a conflict has no body', () {
      final response = _response(409, null);
      expect(
          response.errorMessage, contains('conflicts with your current data'));
    });

    test('maps 401 to a session-expired message', () {
      expect(
          _response(401, null).errorMessage, contains('session has expired'));
    });

    test('maps 429 to a rate-limit message', () {
      expect(_response(429, null).errorMessage, contains('Too many attempts'));
    });

    test('maps 504 to a timeout message', () {
      expect(_response(504, null).errorMessage, contains('timed out'));
    });

    test('does not leak technical 5xx copy', () {
      final response = _response(503, {
        'error': 'Render server failed to wake up (hibernate-wake-error)',
      });
      expect(response.errorMessage, contains('temporarily unavailable'));
      expect(response.errorMessage, isNot(contains('Render')));
    });

    test('surfaces a safe, human-readable 5xx message', () {
      final response = _response(503, {
        'message': 'We are performing scheduled maintenance.',
      });
      expect(response.errorMessage, 'We are performing scheduled maintenance.');
    });

    test('extracts nested validation errors', () {
      final response = _response(422, {
        'errors': {
          'email': ['Invalid email address'],
        },
      });
      expect(response.errorMessage, 'Email: Invalid email address');
    });

    test('extracts a nested error object', () {
      final response = _response(400, {
        'error': {'message': 'Amount must be greater than zero'},
      });
      expect(response.errorMessage, 'Amount must be greater than zero');
    });

    test('ignores HTML error pages', () {
      final response = _response(500, '<html><body>Server Error</body></html>');
      expect(
          response.errorMessage, contains('Something went wrong on our side'));
    });

    test('clamps very long messages', () {
      final response = _response(400, {'message': 'a' * 400});
      expect(response.errorMessage.length, lessThanOrEqualTo(221));
      expect(response.errorMessage, endsWith('…'));
    });

    test('falls back for unknown status codes', () {
      expect(
        _response(418, null).errorMessage,
        'Something went wrong. Please try again.',
      );
    });
  });
}
