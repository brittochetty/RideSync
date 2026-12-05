import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../storage/app_storage.dart';
import '../error/failures.dart';

/// Central HTTP Network Client.
/// Configured with security timeouts, bearer token injection, and typed error mapping.
class ApiClient {
  static const String cloudBaseUrl = 'https://ridesync-lmxo.onrender.com/api';
  static const String laptopIp = '10.193.74.150';

  static String get defaultBaseUrl {
    // If running in browser locally on localhost, hit the local Node.js server
    if (kIsWeb) {
      final currentUri = Uri.base;
      if (currentUri.host == 'localhost' || currentUri.host == '127.0.0.1') {
        return 'http://localhost:5000/api';
      }
      return cloudBaseUrl;
    }

    if (kReleaseMode || !kDebugMode) {
      return cloudBaseUrl;
    }
    return 'http://$laptopIp:5000/api';
  }

  final IStorageService _storageService;
  late final Dio dio;

  ApiClient(this._storageService, {String? customBaseUrl}) {
    dio = Dio(
      BaseOptions(
        baseUrl: customBaseUrl ?? defaultBaseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    // Security Interceptor: Injects JWT Bearer Token & Handles 401 Auto-Logout
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _storageService.getToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onError: (DioException error, handler) async {
          // Security: Auto-clear token on unauthorized/expired session
          if (error.response?.statusCode == 401) {
            await _storageService.clearAll();
          }
          return handler.next(error);
        },
      ),
    );
  }

  /// Maps raw Dio exceptions into typed, testable domain [Failure] objects.
  static Failure mapDioError(dynamic error) {
    if (error is DioException) {
      if (error.response != null) {
        final statusCode = error.response?.statusCode;
        final data = error.response?.data;
        String message = 'Request failed';
        if (data is Map) {
          message = data['message']?.toString() ?? data['error']?.toString() ?? message;
        }

        if (statusCode == 401 || statusCode == 403) {
          return AuthFailure(message, statusCode);
        } else if (statusCode != null && statusCode >= 500) {
          return ServerFailure(message);
        }
        return AuthFailure(message, statusCode);
      }

      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.connectionError) {
        return const NetworkFailure('Unable to reach server. Check internet connection.');
      }
    }
    return ServerFailure(error.toString());
  }
}

/// Dependency Injection provider for ApiClient
final apiClientProvider = Provider<ApiClient>((ref) {
  final storage = ref.watch(storageServiceProvider);
  return ApiClient(storage);
});
