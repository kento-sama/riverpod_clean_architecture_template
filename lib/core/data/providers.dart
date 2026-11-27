import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:clean_riverpod/core/config/app_config.dart';
import 'package:clean_riverpod/core/data/token_storage.dart';
import 'package:clean_riverpod/core/data/token_refresh_interceptor.dart';

final tokenStorageProvider = Provider<TokenStorage>(
  // Provider<T> is a lazily-created, replaceable dependency container.
  (ref) => const TokenStorage(FlutterSecureStorage()),
);

/// Shares configured HTTP clients across features and owns their lifecycle.
final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.baseUrl,
      headers: const {'Accept': 'application/json'},
      contentType: Headers.jsonContentType,
    ),
  );
  final refreshDio = Dio(
    BaseOptions(
      baseUrl: AppConfig.baseUrl,
      headers: const {'Accept': 'application/json'},
      contentType: Headers.jsonContentType,
    ),
  );
  dio.interceptors.add(
    // The main client adds auth headers; a separate client refreshes tokens
    // without recursively invoking this same interceptor.
    TokenRefreshInterceptor(
      dio: dio,
      refreshDio: refreshDio,
      tokens: ref.watch(tokenStorageProvider),
    ),
  );
  ref.onDispose(() {
    dio.close(force: true);
    refreshDio.close(force: true);
  });
  return dio;
});
