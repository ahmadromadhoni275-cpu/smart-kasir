import 'package:dio/dio.dart';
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

  Future<dynamic> confirmDelivered({
    required int claimId,
    required int rating,
    String? reviewText,
    String? reviewPhotoPath,
  }) async {
    try {
      final map = <String, dynamic>{
        'review_rating': rating,
        'review_text': reviewText ?? '',
      };
      if (reviewPhotoPath != null && reviewPhotoPath.isNotEmpty) {
        map['review_photo'] = await MultipartFile.fromFile(reviewPhotoPath);
      }
      final res = await _dio.post(
        '/referral/claims/$claimId/deliver',
        data: FormData.fromMap(map),
      );
      return res.data;
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<dynamic> submitShareReview({
    required int claimId,
    required String shareType,
    required String proofImagePath,
    String? videoUrl,
  }) async {
    try {
      final map = <String, dynamic>{
        'share_type': shareType,
        'share_proof_image': await MultipartFile.fromFile(proofImagePath),
        if (videoUrl != null && videoUrl.trim().isNotEmpty)
          'share_video_url': videoUrl.trim(),
      };
      final res = await _dio.post(
        '/referral/claims/$claimId/share-review',
        data: FormData.fromMap(map),
      );
      return res.data;
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }
}
