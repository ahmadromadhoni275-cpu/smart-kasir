import '../../models/customer_models.dart';
import '../network/dio_client.dart';

class CustomerDebtService {
  Future<CustomerListResult> listCustomers({
    String search = '',
    bool onlyWithDebt = false,
  }) async {
    try {
      final res = await DioClient.instance.get(
        '/customers',
        queryParameters: {
          if (search.trim().isNotEmpty) 'q': search.trim(),
          if (onlyWithDebt) 'only_debt': '1',
        },
      );
      final data = res.data?['data'];
      if (data is Map) {
        return CustomerListResult.fromJson(Map<String, dynamic>.from(data));
      }
      return CustomerListResult(
        totalReceivables: 0,
        debtorCount: 0,
        totalCustomers: 0,
        customers: [],
      );
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<CustomerDebtDetailModel> saveCustomer({
    int? customerId,
    required String name,
    String? phone,
    String? address,
    String? notes,
    double creditLimit = 0,
  }) async {
    try {
      final payload = {
        'name': name.trim(),
        'phone': (phone ?? '').trim(),
        'address': (address ?? '').trim(),
        'notes': (notes ?? '').trim(),
        'credit_limit': creditLimit,
      };
      final res = customerId == null
          ? await DioClient.instance.post('/customers', data: payload)
          : await DioClient.instance.put('/customers/$customerId', data: payload);

      final data = res.data?['data'];
      return CustomerDebtDetailModel.fromJson(Map<String, dynamic>.from(data as Map));
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<CustomerDebtDetailModel> getCustomerDetail(int customerId) async {
    try {
      final res = await DioClient.instance.get('/customers/$customerId/debts');
      final data = res.data?['data'];
      return CustomerDebtDetailModel.fromJson(Map<String, dynamic>.from(data as Map));
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<void> createManualDebt({
    required int customerId,
    required double amount,
    String? dueDate,
    String? notes,
  }) async {
    try {
      await DioClient.instance.post(
        '/customers/$customerId/debts',
        data: {
          'amount': amount,
          if (dueDate != null && dueDate.trim().isNotEmpty) 'due_date': dueDate.trim(),
          if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        },
      );
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<dynamic> payDebt({
    required int customerId,
    required double amount,
    int? paymentMethodId,
    required String paymentMethodName,
    String? notes,
  }) async {
    try {
      final res = await DioClient.instance.post(
        '/customers/$customerId/debts/pay',
        data: {
          'amount': amount,
          if (paymentMethodId != null) 'payment_method_id': paymentMethodId,
          'payment_method_name': paymentMethodName,
          if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        },
      );
      return res.data?['data'];
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }
}
