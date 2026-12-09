import '../network/dio_client.dart';
import '../storage/session_storage.dart';
import '../../models/auth_models.dart';

class AuthService {
  final _dio = DioClient.instance;

  Future<AuthSessionData> login({
    required String email,
    required String password,
  }) async {
    try {
      final res = await _dio.post('/auth/login', data: {
        'email': email.trim(),
        'password': password,
      });
      final data = AuthSessionData.fromJson(
        Map<String, dynamic>.from(res.data['data'] as Map),
      );
      if (data.token != null) {
        await SessionStorage.saveToken(data.token!);
      }
      await SessionStorage.saveUser(data.user);
      return data;
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<dynamic> register({
    required String name,
    required String businessName,
    required String email,
    required String phone,
    required String password,
    String? referralCode,
  }) async {
    try {
      final ref = referralCode?.trim().toUpperCase() ?? '';
      final res = await _dio.post('/auth/register', data: {
        'name': name.trim(),
        'business_name': businessName.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'password': password,
        if (ref.isNotEmpty) 'referral_code': ref,
      });
      return Map<String, dynamic>.from(res.data['data'] as Map);
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<AuthSessionData> verifyOtp({
    required String email,
    required String otp,
  }) async {
    try {
      final res = await _dio.post('/auth/verify-otp', data: {
        'email': email.trim(),
        'otp': otp.trim(),
      });
      final data = AuthSessionData.fromJson(
        Map<String, dynamic>.from(res.data['data'] as Map),
      );
      if (data.token != null) {
        await SessionStorage.saveToken(data.token!);
      }
      await SessionStorage.saveUser(data.user);
      return data;
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<void> resendOtp({required String email}) async {
    try {
      await _dio.post('/auth/resend-otp', data: {'email': email.trim()});
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<AuthSessionData> me() async {
    try {
      final res = await _dio.get('/auth/me');
      final data = AuthSessionData.fromJson(
        Map<String, dynamic>.from(res.data['data'] as Map),
      );
      await SessionStorage.saveUser(data.user);
      return data;
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<void> logout() async {
    await SessionStorage.clearAll();
  }
}
