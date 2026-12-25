import 'package:dio/dio.dart';

/// Common API error class used across all services.
class ApiError implements Exception {
  final String message;
  ApiError(this.message);
  @override
  String toString() => message;
}

/// Centralized Dio error handler for all API services.
/// Converts common HTTP errors to user-friendly messages.
ApiError handleDioError(DioException e, {String serviceName = 'API'}) {
  // Handle timeout errors
  if (e.type == DioExceptionType.connectionTimeout) {
    return ApiError('Connection timed out. Check your network and try again.');
  }
  if (e.type == DioExceptionType.receiveTimeout) {
    return ApiError('Request timed out. The server took too long to respond.');
  }
  if (e.type == DioExceptionType.sendTimeout) {
    return ApiError('Send timed out. Check your network connection.');
  }
  if (e.type == DioExceptionType.connectionError) {
    return ApiError('Connection failed. Check your internet connection.');
  }

  final status = e.response?.statusCode;
  final body = e.response?.data;

  if (status == 429) {
    return ApiError('API rate limit exceeded. Please try again later.');
  } else if (status == 401) {
    return ApiError('Invalid API key. Check your API key in Settings.');
  } else if (status == 402 ||
      (body is Map &&
          (body['error'] is Map) &&
          body['error']['type'] == 'insufficient_quota')) {
    return ApiError('API quota exceeded. Check your billing.');
  } else if (status == 503) {
    return ApiError('Model is loading. Please try again in a moment.');
  } else if (status == 404) {
    return ApiError(
      '$serviceName endpoint not found. Check your configuration.',
    );
  }

  // Extract API error message from response body
  final errorMap = body is Map ? body['error'] : null;
  final apiMsg = errorMap is Map ? errorMap['message']?.toString() : null;
  if (apiMsg != null) return ApiError(apiMsg);

  if (status == 500) {
    return ApiError('Server error. Please try again later.');
  }

  return ApiError('$serviceName request failed (HTTP $status)');
}
