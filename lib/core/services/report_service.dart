import '../network/dio_client.dart';

class ReportService {
  final _dio = DioClient.instance;

    Future<dynamic> getDashboardSummary() async {
    try {
      final res = await _dio.get('/dashboard/summary');
      return Map<String, dynamic>.from(res.data['data'] as Map);
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<dynamic> getReport(
    String type, {
    required String dateFrom,
    required String dateTo,
  }) async {
    try {
      final res = await _dio.get('/reports/$type', queryParameters: {
        'date_from': dateFrom,
        'date_to': dateTo,
      });
      return Map<String, dynamic>.from(res.data['data'] as Map);
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }
}
