import 'dart:math';
import 'package:dio/dio.dart';
import '../network/dio_client.dart';
import '../../models/transaction_models.dart';

class TransactionService {
  final _dio = DioClient.instance;

  static String generateIdempotencyKey() {
    final rand = Random.secure();
    final hex = List.generate(8, (_) => rand.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
    return 'tx_${DateTime.now().microsecondsSinceEpoch}_$hex';
  }

  Future<TransactionDetailModel> checkout({
    required String idempotencyKey,
    required List<CartItem> items,
    required List<PaymentEntry> payments,
    required String orderType,
    double discount = 0,
    double tax = 0,
    String? tableName,
    String? notes,
  }) async {
    try {
      final res = await _dio.post(
        '/transactions',
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
        data: {
          'order_type': orderType,
          'discount': discount,
          'tax': tax,
          if (tableName != null && tableName.trim().isNotEmpty) 'table_name': tableName.trim(),
          if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
          'items': items.map((e) => e.toCheckoutJson(orderType)).toList(),
          'payments': payments.map((e) => e.toCheckoutJson()).toList(),
        },
      );
      return TransactionDetailModel.fromJson(
        Map<String, dynamic>.from(res.data['data'] as Map),
      );
    } catch (e) {
      final apiErr = DioClient.parseError(e);
      // Jangan anggap timeout berarti transaksi gagal — periksa status berdasarkan idempotencyKey
      if (apiErr.errorCode == 'TIMEOUT' || apiErr.errorCode == 'NO_CONNECTION') {
        final existing = await checkByIdempotency(idempotencyKey);
        if (existing != null) return existing;
      }
      throw apiErr;
    }
  }

  Future<TransactionDetailModel?> checkByIdempotency(String key) async {
    try {
      final res = await _dio.get('/transactions/by-idempotency/$key');
      return TransactionDetailModel.fromJson(
        Map<String, dynamic>.from(res.data['data'] as Map),
      );
    } catch (_) {
      return null;
    }
  }

  Future<TransactionDetailModel> getDetail(int transactionId) async {
    try {
      final res = await _dio.get('/transactions/$transactionId');
      return TransactionDetailModel.fromJson(
        Map<String, dynamic>.from(res.data['data'] as Map),
      );
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }
}
