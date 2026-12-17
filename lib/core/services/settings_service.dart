import 'package:shared_preferences/shared_preferences.dart';
import '../network/dio_client.dart';
import '../storage/session_storage.dart';
import '../../models/auth_models.dart';

class SettingsService {
  final _dio = DioClient.instance;

  Future<StoreModel> updateStoreInfo({
    String? businessName,
    required String name,
    String? address,
    String? phone,
    String? receiptFooter,
  }) async {
    try {
      final res = await _dio.put('/stores/current', data: {
        if (businessName != null && businessName.trim().isNotEmpty)
          'business_name': businessName.trim(),
        'name': name.trim(),
        'address': address?.trim() ?? '',
        'phone': phone?.trim() ?? '',
        'receipt_footer': receiptFooter?.trim() ?? '',
      });
      final updated = StoreModel.fromJson(Map<String, dynamic>.from(res.data['data'] as Map));
      await SessionStorage.saveActiveStore(updated);
      return updated;
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<StoreModel> updateStoreFeatures({
    required bool enableProducts,
    required bool enableServices,
    required bool enableTableNumber,
    required bool enableOrderType,
  }) async {
    try {
      final res = await _dio.put('/stores/current/features', data: {
        'enable_products': enableProducts,
        'enable_services': enableServices,
        'enable_table_number': enableTableNumber,
        'enable_order_type': enableOrderType,
      });
      final updated = StoreModel.fromJson(Map<String, dynamic>.from(res.data['data'] as Map));
      await SessionStorage.saveActiveStore(updated);
      return updated;
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<List<StoreModel>> getAccessibleStores() async {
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

  Future<List<dynamic>> getStoreUsers() async {
    try {
      final res = await _dio.get('/store-users');
      final list = (res.data['data'] as List<dynamic>?) ?? [];
      return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<void> createStoreUser({
    required String name,
    required String email,
    required String password,
    required String role,
    String? phone,
    List<int>? storeIds,
  }) async {
    try {
      await _dio.post('/store-users', data: {
        'name': name.trim(),
        'email': email.trim(),
        'password': password,
        'role': role,
        if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
        if (storeIds != null && storeIds.isNotEmpty) 'store_ids': storeIds,
      });
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<void> updateStoreUser(
    int userId, {
    String? name,
    String? phone,
    String? password,
    String? role,
    String? status,
    List<int>? storeIds,
  }) async {
    try {
      await _dio.put('/store-users/$userId', data: {
        if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
        if (phone != null) 'phone': phone.trim(),
        if (password != null && password.isNotEmpty) 'password': password,
        if (role != null) 'role': role,
        if (status != null) 'status': status,
        if (storeIds != null && storeIds.isNotEmpty) 'store_ids': storeIds,
      });
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<void> deleteStoreUser(int userId) async {
    try {
      await _dio.delete('/store-users/$userId');
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<UserModel> updateProfile({
    required String name,
    String? phone,
    String? currentPassword,
    String? newPassword,
  }) async {
    try {
      final res = await _dio.put('/profile', data: {
        'name': name.trim(),
        'phone': phone?.trim() ?? '',
        if (newPassword != null && newPassword.isNotEmpty) ...{
          'current_password': currentPassword ?? '',
          'new_password': newPassword,
        },
      });
      final user = UserModel.fromJson(Map<String, dynamic>.from(res.data['data'] as Map));
      await SessionStorage.saveUser(user);
      return user;
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  // Preferensi Printer Lokal (disimpan di perangkat via SharedPreferences)
  static Future<dynamic> loadPrinterConfig() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'connection': prefs.getString('printer_connection') ?? 'BLUETOOTH',
      'paper_size': prefs.getString('printer_paper_size') ?? '58',
      'target': prefs.getString('printer_target') ?? '',
    };
  }

  static Future<void> savePrinterConfig({
    required String connection,
    required String paperSize,
    required String target,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('printer_connection', connection);
    await prefs.setString('printer_paper_size', paperSize);
    await prefs.setString('printer_target', target.trim());
  }
}
