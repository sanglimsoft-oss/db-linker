import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dblinker/services/api_error_handler.dart';

void main() {
  group('handleDioError', () {
    DioException makeDioError(int? statusCode, {dynamic data}) {
      return DioException(
        requestOptions: RequestOptions(path: '/test'),
        response: statusCode != null
            ? Response(
                statusCode: statusCode,
                data: data,
                requestOptions: RequestOptions(path: '/test'),
              )
            : null,
        type: statusCode != null
            ? DioExceptionType.badResponse
            : DioExceptionType.connectionTimeout,
      );
    }

    test('returns rate limit message for 429', () {
      final error = handleDioError(makeDioError(429));
      expect(error.message, contains('rate limit'));
    });

    test('returns invalid key message for 401', () {
      final error = handleDioError(makeDioError(401));
      expect(error.message, contains('Invalid API key'));
    });

    test('returns quota message for 402', () {
      final error = handleDioError(makeDioError(402));
      expect(error.message, contains('quota'));
    });

    test('returns quota message for insufficient_quota error type', () {
      final error = handleDioError(
        makeDioError(
          400,
          data: {
            'error': {
              'type': 'insufficient_quota',
              'message': 'You exceeded your quota',
            },
          },
        ),
      );
      expect(error.message, contains('quota'));
    });

    test('returns loading message for 503', () {
      final error = handleDioError(makeDioError(503));
      expect(error.message, contains('loading'));
    });

    test('extracts API error message from response body', () {
      final error = handleDioError(
        makeDioError(
          500,
          data: {
            'error': {'message': 'Internal server error details'},
          },
        ),
      );
      expect(error.message, 'Internal server error details');
    });

    test('returns server error for 500 with no API error body', () {
      final error = handleDioError(
        makeDioError(500, data: 'plain text'),
        serviceName: 'Embedding',
      );
      expect(error.message, contains('Server error'));
    });

    test('uses service name in fallback for non-500 unknown status', () {
      final error = handleDioError(
        makeDioError(418, data: 'plain text'),
        serviceName: 'Embedding',
      );
      expect(error.message, contains('Embedding'));
    });
  });

  group('ApiError', () {
    test('toString returns message', () {
      final error = ApiError('test error');
      expect(error.toString(), 'test error');
    });

    test('implements Exception', () {
      expect(ApiError('test'), isA<Exception>());
    });
  });
}
