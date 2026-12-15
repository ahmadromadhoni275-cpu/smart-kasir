import '../network/dio_client.dart';
import 'device_notification_service.dart';

class NotificationService {
  final _dio = DioClient.instance;

  Future<dynamic> getNotifications({int page = 1, int perPage = 20}) async {
    try {
      final deviceId = await DeviceNotificationService.instance.getOrCreateDeviceId();
      final res = await _dio.get('/notifications', queryParameters: {
        'page': page,
        'per_page': perPage,
        'device_id': deviceId,
      });
      return res.data;
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<int> getUnreadCount() async {
    try {
      final deviceId = await DeviceNotificationService.instance.getOrCreateDeviceId();
      final res = await _dio.get('/notifications/unread-count', queryParameters: {
        'device_id': deviceId,
      });
      return int.tryParse('${res.data?['data']?['unread_count'] ?? 0}') ?? 0;
    } catch (_) {
      return 0;
    }
  }

  Future<void> markRead(int notificationId) async {
    try {
      await _dio.patch('/notifications/$notificationId/read');
    } catch (_) {}
  }

  Future<void> markAllRead() async {
    try {
      await _dio.patch('/notifications/read-all');
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }
  
  Future<void> deleteNotification(int id) async {
    await DioClient.instance.delete('/notifications/$id');
  }

  Future<void> deleteAll() async {
    await DioClient.instance.delete('/notifications');
  }
}
