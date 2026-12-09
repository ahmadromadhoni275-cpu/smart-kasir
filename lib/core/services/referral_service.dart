import '../network/dio_client.dart';

class ReferralService {
  final _dio = DioClient.instance;

  Future<dynamic> getOverview() async {
    try {
      final res = await _dio.get('/referral/overview');
      return res.data['data'];
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<dynamic> claimReward({
    required int tierRewardId,
    String? recipientName,
    String? recipientPhone,
    String? recipientAddress,
    String? recipientPostalCode,
  }) async {
    try {
      final res = await _dio.post('/referral/claim', data: {
        'referral_tier_reward_id': tierRewardId,
        if (recipientName != null) 'recipient_name': recipientName,
        if (recipientPhone != null) 'recipient_phone': recipientPhone,
        if (recipientAddress != null) 'recipient_address': recipientAddress,
        if (recipientPostalCode != null) 'recipient_postal_code': recipientPostalCode,
      });
      return res.data;
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }
}
