import 'package:dio/dio.dart';
import '../network/dio_client.dart';
import '../../models/auth_models.dart';

class SubscriptionService {
  final _dio = DioClient.instance;

  Future<dynamic> getOverview() async {
    try {
      final res = await _dio.get('/subscription/current');
      return res.data['data'];
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<dynamic> requestAutoQris({required int planId}) async {
    try {
      final res = await _dio.post(
        '/subscription/subscribe-auto',
        data: {'plan_id': planId},
      );
      return res.data['data'];
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<dynamic> getPaymentStatus(String orderId) async {
    try {
      final res = await _dio.get('/subscription/payment-status/$orderId');
      return res.data['data'];
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<dynamic> requestSubscribe({
    required int planId,
    String? proofFilePath,
    String? notes,
  }) async {
    try {
      final map = <String, dynamic>{
        'plan_id': planId,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      };
      if (proofFilePath != null && proofFilePath.isNotEmpty) {
        map['proof_file'] = await MultipartFile.fromFile(proofFilePath);
      }
      final res = await _dio.post(
        '/subscription/subscribe',
        data: FormData.fromMap(map),
        options: Options(contentType: 'multipart/form-data'),
      );
      return res.data['data'];
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<StoreModel> createStore({
    required String name,
    String? address,
    String? phone,
  }) async {
    try {
      final res = await _dio.post('/stores', data: {
        'name': name.trim(),
        'address': address?.trim() ?? '',
        'phone': phone?.trim() ?? '',
      });
      return StoreModel.fromJson(Map<String, dynamic>.from(res.data['data'] as Map));
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }
}
