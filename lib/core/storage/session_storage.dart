import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/auth_models.dart';

class SessionStorage {
  static const _keyToken = 'jwt_token';
  static const _keyUser = 'session_user';
  static const _keyActiveStore = 'active_store';

  static Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyToken, token);
  }

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyToken);
  }

  static Future<void> saveUser(UserModel user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUser, jsonEncode(user.toJson()));
  }

  static Future<UserModel?> getUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyUser);
    if (raw == null || raw.isEmpty) return null;
    return UserModel.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  static Future<void> saveActiveStore(StoreModel store) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyActiveStore, jsonEncode(store.toJson()));
  }

  static Future<StoreModel?> getActiveStore() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyActiveStore);
    if (raw == null || raw.isEmpty) return null;
    return StoreModel.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  static Future<void> clearActiveStore() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyActiveStore);
  }

  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyToken);
    await prefs.remove(_keyUser);
    await prefs.remove(_keyActiveStore);
  }
}
