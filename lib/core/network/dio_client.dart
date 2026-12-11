import 'package:dio/dio.dart';
import '../storage/session_storage.dart';
import '../services/device_notification_service.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final String? errorCode;
  final Map<String, dynamic>? errors;

  ApiException({
    required this.message,
    this.statusCode,
    this.errorCode,
    this.errors,
  });

  @override
  String toString() => message;
}

class DioClient {
  static const String baseUrl = 'https://smartkasir.shop/api';
  static Dio? _instance;

  static Dio get instance {
    if (_instance != null) return _instance!;

    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 20),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await SessionStorage.getToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          final activeStore = await SessionStorage.getActiveStore();
          if (activeStore != null) {
            options.headers['X-Store-Id'] = activeStore.storeId.toString();
          }
          try {
            final deviceId = await DeviceNotificationService.instance.getOrCreateDeviceId();
            if (deviceId.isNotEmpty) {
              options.headers['X-Device-Id'] = deviceId;
            }
          } catch (_) {}
          handler.next(options);
        },
        onError: (err, handler) {
          handler.next(err);
        },
      ),
    );

    _instance = dio;
    return dio;
  }

  static ApiException parseError(Object error) {
    if (error is ApiException) return error;
    if (error is DioException) {
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout) {
        return ApiException(
          message: 'Koneksi ke server timeout. Periksa jaringan Anda lalu coba lagi.',
          errorCode: 'TIMEOUT',
        );
      }
      if (error.type == DioExceptionType.connectionError) {
        return ApiException(
          message: 'Tidak ada koneksi internet. Pastikan perangkat terhubung jaringan.',
          errorCode: 'NO_CONNECTION',
        );
      }

      final res = error.response;
      final data = res?.data;
      if (data is Map<String, dynamic>) {
        return ApiException(
          message: data['message']?.toString() ?? 'Permintaan gagal diproses.',
          statusCode: res?.statusCode,
          errorCode: data['error_code']?.toString(),
          errors: data['errors'] is Map<String, dynamic>
              ? Map<String, dynamic>.from(data['errors'] as Map)
              : null,
        );
      }
      return ApiException(
        message: 'Terjadi kesalahan server (${res?.statusCode ?? '-'}).',
        statusCode: res?.statusCode,
      );
    }
    return ApiException(message: 'Terjadi kesalahan tidak terduga.');
  }
}
