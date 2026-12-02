import '../network/dio_client.dart';

class NotificationService {
  final _dio = DioClient.instance;

  Future<dynamic> getNotifications({int page = 1, int perPage = 20}) async {
    try {
      final res = await _dio.get('/notifications', queryParameters: {
        'page': page,
        'per_page': perPage,
      });
      return res.data;
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<int> getUnreadCount() async {
    try {
      final res = await _dio.get('/notifications/unread-count');
      return (res.data['data']?['unread_count'] as num?)?.toInt() ?? 0;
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
}
