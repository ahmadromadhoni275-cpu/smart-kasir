import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../network/dio_client.dart';

class DeviceNotificationService {
  static final DeviceNotificationService instance = DeviceNotificationService._();
  DeviceNotificationService._();

  static const MethodChannel _deviceChannel = MethodChannel('com.smartkasir.app/device_info');
  static const String _prefDeviceIdKey = 'smartkasir_device_id';
  static const String _prefLastNotifIdKey = 'smartkasir_last_notif_id';
  static const String _channelId = 'smartkasir_alerts_high_v2';
  static const String _channelName = 'Pemberitahuan Penting Smart Kasir';

  final FlutterLocalNotificationsPlugin _localNotif = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  Timer? _pollingTimer;
  String? _cachedDeviceId;
  String? _cachedDeviceName;
  VoidCallback? _onTapCallback;

  Future<void> _loadNativeDeviceInfo() async {
    if (!Platform.isAndroid) return;
    try {
      final res = await _deviceChannel.invokeMethod('getDeviceInfo');
      if (res is Map) {
        final rawId = (res['androidId'] ?? '').toString().trim();
        final rawName = (res['deviceName'] ?? '').toString().trim();
        if (rawId.isNotEmpty) {
          _cachedDeviceId = 'SK-ANDROID-${rawId.toUpperCase()}';
        }
        if (rawName.isNotEmpty) {
          _cachedDeviceName = rawName;
        }
      }
    } catch (_) {}
  }

  Future<void> _initLocalNotifications() async {
    if (_initialized) return;

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);

    await _localNotif.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (_) {
        _onTapCallback?.call();
      },
    );

    final androidPlugin = _localNotif.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      await androidPlugin.requestNotificationsPermission();
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: 'Notifikasi broadcast, promo, dan pesan perangkat Smart Kasir',
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          showBadge: true,
        ),
      );
    }

    _initialized = true;
  }

  Future<String> getOrCreateDeviceId() async {
    if (_cachedDeviceId != null && _cachedDeviceId!.isNotEmpty) {
      return _cachedDeviceId!;
    }

    await _loadNativeDeviceInfo();
    final prefs = await SharedPreferences.getInstance();

    if (_cachedDeviceId != null && _cachedDeviceId!.isNotEmpty) {
      await prefs.setString(_prefDeviceIdKey, _cachedDeviceId!);
      return _cachedDeviceId!;
    }

    // Fallback jika bukan Android atau ANDROID_ID gagal dibaca
    var id = prefs.getString(_prefDeviceIdKey);
    if (id == null || id.isEmpty) {
      final rand = Random.secure();
      final hex = List.generate(
        8,
        (_) => rand.nextInt(16).toRadixString(16),
      ).join().toUpperCase();
      final os = Platform.operatingSystem.toUpperCase();
      id = 'SK-$os-${DateTime.now().millisecondsSinceEpoch.toRadixString(36).toUpperCase()}-$hex';
      await prefs.setString(_prefDeviceIdKey, id);
    }
    _cachedDeviceId = id;
    return id;
  }

  String getDeviceName() {
    if (_cachedDeviceName != null && _cachedDeviceName!.isNotEmpty) {
      return _cachedDeviceName!;
    }
    try {
      final host = Platform.localHostname;
      final os = Platform.operatingSystem;
      return '$os ($host)';
    } catch (_) {
      return 'Android Device';
    }
  }

  Future<String> getDeviceNameAsync() async {
    if (_cachedDeviceName == null || _cachedDeviceName!.isEmpty) {
      await _loadNativeDeviceInfo();
    }
    return getDeviceName();
  }

  Future<void> registerCurrentDevice({String? fcmToken}) async {
    try {
      final deviceId = await getOrCreateDeviceId();
      final deviceName = await getDeviceNameAsync();
      await DioClient.instance.post(
        '/devices/register',
        data: {
          'device_id': deviceId,
          'device_name': deviceName,
          if (fcmToken != null && fcmToken.isNotEmpty) 'fcm_token': fcmToken,
        },
      );
    } catch (_) {}
  }

  Future<void> _showAndroidStatusBarNotif({
    required int id,
    required String title,
    required String body,
  }) async {
    await _initLocalNotifications();
    final androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: 'Notifikasi broadcast, promo, dan pesan perangkat Smart Kasir',
      importance: Importance.max,
      priority: Priority.max,
      visibility: NotificationVisibility.public,
      category: AndroidNotificationCategory.message,
      ticker: title,
      playSound: true,
      enableVibration: true,
      styleInformation: BigTextStyleInformation(body, contentTitle: title),
    );
    final details = NotificationDetails(android: androidDetails);
    await _localNotif.show(id, title, body, details);
  }

  Future<void> startListening(
    BuildContext context, {
    ValueChanged<int>? onUnreadChanged,
    VoidCallback? onNotificationTap,
  }) async {
    stopListening();
    _onTapCallback = onNotificationTap;
    await _initLocalNotifications();
    await registerCurrentDevice();
    await _checkLatest(context, onUnreadChanged: onUnreadChanged);

    _pollingTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _checkLatest(context, onUnreadChanged: onUnreadChanged),
    );
  }

  void stopListening() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
  }

  Future<void> _checkLatest(
    BuildContext context, {
    ValueChanged<int>? onUnreadChanged,
  }) async {
    try {
      final deviceId = await getOrCreateDeviceId();
      final res = await DioClient.instance.get(
        '/notifications',
        queryParameters: {'page': 1, 'per_page': 5, 'device_id': deviceId},
      );

      final data = res.data?['data'];
      final int unread = int.tryParse('${data?['unread_count'] ?? 0}') ?? 0;
      onUnreadChanged?.call(unread);

      final List<dynamic> items = (data?['items'] is List) ? data['items'] : [];
      if (items.isEmpty) return;

      final latest = items.first;
      final int latestId = int.tryParse('${latest['notification_id'] ?? 0}') ?? 0;
      final int isRead = int.tryParse('${latest['is_read'] ?? 0}') ?? 0;
      if (latestId <= 0) return;

      final prefs = await SharedPreferences.getInstance();
      final int lastSeenId = prefs.getInt(_prefLastNotifIdKey) ?? 0;

      // Tampilkan jika ID baru masuk, ATAU pertama kali jalan dan statusnya masih belum dibaca
      final bool shouldShow = latestId > lastSeenId && (lastSeenId > 0 || isRead == 0);
      if (latestId > lastSeenId) {
        await prefs.setInt(_prefLastNotifIdKey, latestId);
      }

      if (shouldShow) {
        final String title = '${latest['title'] ?? 'Pemberitahuan Smart Kasir'}';
        final String message = '${latest['message'] ?? ''}';

        await _showAndroidStatusBarNotif(
          id: latestId,
          title: title,
          body: message,
        );
      }
    } catch (_) {}
  }
}
