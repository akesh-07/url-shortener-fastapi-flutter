import 'dart:io' show Platform;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Host reachable from the Flutter app for local API development.
String get apiBaseUrl {
  if (kIsWeb) {
    return 'http://127.0.0.1:8000';
  }
  if (Platform.isAndroid) {
    // Android emulator maps 10.0.2.2 to the host machine's localhost.
    return 'http://10.0.2.2:8000';
  }
  return 'http://127.0.0.1:8000';
}

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: apiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      headers: {'Content-Type': 'application/json'},
    ),
  );

  dio.interceptors.add(
    InterceptorsWrapper(
      onError: (error, handler) {
        handler.next(error);
      },
    ),
  );

  return dio;
});
