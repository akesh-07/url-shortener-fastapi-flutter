import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api_client.dart';
import 'link_item.dart';

class ShortenerApiException implements Exception {
  ShortenerApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ShortenerApi {
  ShortenerApi(this._dio);

  final Dio _dio;

  static String normalizeLongUrl(String longUrl) {
    final trimmed = longUrl.trim();
    if (trimmed.isEmpty) {
      return trimmed;
    }
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    return 'https://$trimmed';
  }

  Future<String> shortenUrl(String longUrl, String firebaseToken) async {
    final normalized = normalizeLongUrl(longUrl);
    if (normalized.isEmpty) {
      throw ShortenerApiException('Please enter a URL to shorten.');
    }

    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/shorten',
        data: {'long_url': normalized},
        options: Options(
          headers: {'Authorization': 'Bearer $firebaseToken'},
        ),
      );

      final shortUrl = response.data?['short_url'] as String?;
      if (shortUrl == null || shortUrl.isEmpty) {
        throw ShortenerApiException('Server returned an invalid short URL.');
      }
      return shortUrl;
    } on DioException catch (e) {
      throw ShortenerApiException(_messageFromDio(e));
    }
  }

  Future<List<LinkItem>> fetchLinks(String firebaseToken) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/api/v1/links',
        options: Options(
          headers: {'Authorization': 'Bearer $firebaseToken'},
        ),
      );

      final linksRaw = (response.data?['links'] as List<dynamic>? ?? []);
      return linksRaw
          .map((item) => LinkItem.fromJson(item as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ShortenerApiException(_messageFromDio(e));
    }
  }

  String _messageFromDio(DioException error) {
    final response = error.response;
    final status = response?.statusCode;
    final detail = response?.data;

    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      return 'Request timed out. Is the backend running at $apiBaseUrl?';
    }

    if (error.type == DioExceptionType.connectionError) {
      return 'Cannot reach the API at $apiBaseUrl. Start the backend with uvicorn.';
    }

    if (status == 401) {
      return 'Session expired. Sign out and sign in again.';
    }

    if (status == 422) {
      return 'Enter a valid URL (for example https://example.com).';
    }

    if (detail is Map<String, dynamic>) {
      final message = detail['detail'];
      if (message is String && message.isNotEmpty) {
        return message;
      }
      if (message is List && message.isNotEmpty) {
        final first = message.first;
        if (first is Map && first['msg'] is String) {
          return first['msg'] as String;
        }
      }
    }

    if (status != null) {
      return 'Request failed (HTTP $status). Please try again.';
    }

    return 'Network error. Please try again.';
  }
}

final shortenerApiProvider = Provider<ShortenerApi>((ref) {
  return ShortenerApi(ref.watch(dioProvider));
});
