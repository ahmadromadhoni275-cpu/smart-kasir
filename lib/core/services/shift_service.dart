import '../network/dio_client.dart';
import '../../models/product_models.dart';
import '../../models/shift_models.dart';

class ShiftService {
  final _dio = DioClient.instance;

  Future<ShiftModel?> getActiveShift() async {
    try {
      final res = await _dio.get('/shifts/active');
      final data = res.data['data'];
      if (data == null) return null;
      return ShiftModel.fromJson(Map<String, dynamic>.from(data as Map));
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<ShiftModel> openShift({required double openingCash, String? notes}) async {
    try {
      final res = await _dio.post('/shifts/open', data: {
        'opening_cash': openingCash,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      });
      return ShiftModel.fromJson(Map<String, dynamic>.from(res.data['data'] as Map));
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<ShiftModel> addCashMovement({
    required String type,
    required double amount,
    required String description,
  }) async {
    try {
      final res = await _dio.post('/shifts/cash-movement', data: {
        'type': type,
        'amount': amount,
        'description': description.trim(),
      });
      return ShiftModel.fromJson(Map<String, dynamic>.from(res.data['data'] as Map));
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<ShiftModel> closeShift({required double actualCash, String? notes}) async {
    try {
      final res = await _dio.post('/shifts/close', data: {
        'actual_cash': actualCash,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      });
      return ShiftModel.fromJson(Map<String, dynamic>.from(res.data['data'] as Map));
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<ShiftModel> getShiftReport(int shiftId) async {
    try {
      final res = await _dio.get('/shifts/$shiftId/report');
      return ShiftModel.fromJson(Map<String, dynamic>.from(res.data['data'] as Map));
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<PaginatedResult<ShiftModel>> getShiftHistory({
    int page = 1,
    int perPage = 20,
    String? status,
  }) async {
    try {
      final res = await _dio.get('/shifts', queryParameters: {
        'page': page,
        'per_page': perPage,
        if (status != null && status.isNotEmpty) 'status': status,
      });
      final list = (res.data['data'] as List<dynamic>?) ?? [];
      final meta = Map<String, dynamic>.from((res.data['meta'] as Map?) ?? {});
      return PaginatedResult<ShiftModel>(
        items: list.map((e) => ShiftModel.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
        page: (meta['page'] as num?)?.toInt() ?? page,
        totalPages: (meta['total_pages'] as num?)?.toInt() ?? 1,
        total: (meta['total'] as num?)?.toInt() ?? list.length,
      );
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }
}
