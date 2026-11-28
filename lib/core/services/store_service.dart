import '../network/dio_client.dart';
import '../storage/session_storage.dart';
import '../../models/auth_models.dart';

class StoreService {
  final _dio = DioClient.instance;

  Future<List<StoreModel>> getStores() async {
    try {
      final res = await _dio.get('/stores');
      final list = (res.data['data'] as List<dynamic>?) ?? [];
      return list
          .map((e) => StoreModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<StoreModel> selectStore(int storeId) async {
    try {
      final res = await _dio.post('/stores/select', data: {'store_id': storeId});
      final store = StoreModel.fromJson(
        Map<String, dynamic>.from(res.data['data'] as Map),
      );
      await SessionStorage.saveActiveStore(store);
      return store;
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }
}
