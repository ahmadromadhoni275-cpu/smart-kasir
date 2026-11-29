import 'package:dio/dio.dart';
import '../network/dio_client.dart';
import '../../models/payment_method_models.dart';

class PaymentMethodService {
  final _dio = DioClient.instance;

  Future<List<PaymentMethodModel>> getPaymentMethods({bool onlyActive = false}) async {
    try {
      final res = await _dio.get('/payment-methods', queryParameters: {
        if (onlyActive) 'active': '1',
      });
      final list = (res.data['data'] as List<dynamic>?) ?? [];
      return list
          .map((e) => PaymentMethodModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<PaymentMethodModel> create({
    required String method,
    required String name,
    String? accountNumber,
    String? accountName,
    String? qrisFilePath,
  }) async {
    try {
      final formMap = <String, dynamic>{
        'method': method,
        'name': name.trim(),
        if (accountNumber != null && accountNumber.trim().isNotEmpty)
          'account_number': accountNumber.trim(),
        if (accountName != null && accountName.trim().isNotEmpty)
          'account_name': accountName.trim(),
      };

      if (qrisFilePath != null && qrisFilePath.isNotEmpty) {
        formMap['qris_image'] = await MultipartFile.fromFile(qrisFilePath);
      }

      final res = await _dio.post(
        '/payment-methods',
        data: FormData.fromMap(formMap),
        options: Options(contentType: 'multipart/form-data'),
      );
      return PaymentMethodModel.fromJson(Map<String, dynamic>.from(res.data['data'] as Map));
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<PaymentMethodModel> update({
    required int paymentMethodId,
    required String method,
    required String name,
    required String status,
    String? accountNumber,
    String? accountName,
    String? qrisFilePath,
  }) async {
    try {
      final formMap = <String, dynamic>{
        'method': method,
        'name': name.trim(),
        'status': status,
        'account_number': accountNumber?.trim() ?? '',
        'account_name': accountName?.trim() ?? '',
      };

      if (qrisFilePath != null && qrisFilePath.isNotEmpty) {
        formMap['qris_image'] = await MultipartFile.fromFile(qrisFilePath);
      }

      final res = await _dio.post(
        '/payment-methods/$paymentMethodId/update',
        data: FormData.fromMap(formMap),
        options: Options(contentType: 'multipart/form-data'),
      );
      return PaymentMethodModel.fromJson(Map<String, dynamic>.from(res.data['data'] as Map));
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<PaymentMethodModel> toggleStatus(int paymentMethodId, String status) async {
    try {
      final res = await _dio.patch(
        '/payment-methods/$paymentMethodId/status',
        data: {'status': status},
      );
      return PaymentMethodModel.fromJson(Map<String, dynamic>.from(res.data['data'] as Map));
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<void> delete(int paymentMethodId) async {
    try {
      await _dio.delete('/payment-methods/$paymentMethodId');
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }
}
