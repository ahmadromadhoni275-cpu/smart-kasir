import 'dart:math';
import 'package:dio/dio.dart';
import '../network/dio_client.dart';
import '../../models/transaction_models.dart';
import '../../models/product_models.dart';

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
    int? customerId,
    bool allowDebt = false,
    double settleDebtAmount = 0,
    String? debtDueDate,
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
          if (customerId != null) 'customer_id': customerId,
          if (allowDebt) 'allow_debt': true,
          if (settleDebtAmount > 0) 'settle_debt_amount': settleDebtAmount,
          if (debtDueDate != null && debtDueDate.trim().isNotEmpty) 'debt_due_date': debtDueDate.trim(),
          'items': items.map((e) => e.toCheckoutJson(orderType == 'ENABLED')).toList(),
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

  Future<PaginatedResult<dynamic>> getHistory({
    int page = 1,
    int perPage = 20,
    String? search,
    String? status,
  }) async {
    try {
      final res = await _dio.get('/transactions', queryParameters: {
        'page': page,
        'per_page': perPage,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (status != null && status.isNotEmpty) 'status': status,
      });
      final list = (res.data['data'] as List<dynamic>?) ?? [];
      final meta = Map<String, dynamic>.from((res.data['meta'] as Map?) ?? {});
      return PaginatedResult<dynamic>(
        items: list.map((e) => Map<String, dynamic>.from(e as Map)).toList(),
        page: (meta['page'] as num?)?.toInt() ?? page,
        totalPages: (meta['total_pages'] as num?)?.toInt() ?? 1,
        total: (meta['total'] as num?)?.toInt() ?? list.length,
      );
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<TransactionDetailModel> cancelTransaction(int transactionId, String reason) async {
    try {
      final res = await _dio.post(
        '/transactions/$transactionId/cancel',
        data: {'reason': reason.trim()},
      );
      return TransactionDetailModel.fromJson(
        Map<String, dynamic>.from(res.data['data'] as Map),
      );
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }
}
