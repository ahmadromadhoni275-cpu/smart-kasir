import '../network/dio_client.dart';
import '../../models/product_models.dart';
import '../../models/return_models.dart';

class ReturnService {
  final _dio = DioClient.instance;

  Future<ReturnModel> createReturn({
    required int transactionId,
    required String refundMethod,
    required String reason,
    required List<dynamic> items,
    String? referenceNumber,
  }) async {
    try {
      final res = await _dio.post('/returns', data: {
        'transaction_id': transactionId,
        'refund_method': refundMethod,
        'reason': reason.trim(),
        if (referenceNumber != null && referenceNumber.trim().isNotEmpty)
          'reference_number': referenceNumber.trim(),
        'items': items,
      });
      return ReturnModel.fromJson(Map<String, dynamic>.from(res.data['data'] as Map));
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<PaginatedResult<ReturnModel>> getReturns({
    int page = 1,
    int perPage = 20,
    String? search,
  }) async {
    try {
      final res = await _dio.get('/returns', queryParameters: {
        'page': page,
        'per_page': perPage,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      });
      final list = (res.data['data'] as List<dynamic>?) ?? [];
      final meta = Map<String, dynamic>.from((res.data['meta'] as Map?) ?? {});
      return PaginatedResult<ReturnModel>(
        items: list.map((e) => ReturnModel.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
        page: (meta['page'] as num?)?.toInt() ?? page,
        totalPages: (meta['total_pages'] as num?)?.toInt() ?? 1,
        total: (meta['total'] as num?)?.toInt() ?? list.length,
      );
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<ReturnModel> getReturnDetail(int returnId) async {
    try {
      final res = await _dio.get('/returns/$returnId');
      return ReturnModel.fromJson(Map<String, dynamic>.from(res.data['data'] as Map));
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }
}
