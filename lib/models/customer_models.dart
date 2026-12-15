class CustomerModel {
  final int customerId;
  final String name;
  final String? phone;
  final String? address;
  final String? notes;
  final double creditLimit;
  final double totalDebt;
  final int activeDebtCount;
  final String? nearestDueDate;

  CustomerModel({
    required this.customerId,
    required this.name,
    this.phone,
    this.address,
    this.notes,
    this.creditLimit = 0,
    this.totalDebt = 0,
    this.activeDebtCount = 0,
    this.nearestDueDate,
  });

  factory CustomerModel.fromJson(Map<String, dynamic> j) {
    return CustomerModel(
      customerId: (j['customer_id'] as num?)?.toInt() ?? 0,
      name: j['name']?.toString() ?? '-',
      phone: j['phone']?.toString(),
      address: j['address']?.toString(),
      notes: j['notes']?.toString(),
      creditLimit: (j['credit_limit'] as num?)?.toDouble() ?? 0,
      totalDebt: (j['total_debt'] as num?)?.toDouble() ?? 0,
      activeDebtCount: (j['active_debt_count'] as num?)?.toInt() ?? 0,
      nearestDueDate: j['nearest_due_date']?.toString(),
    );
  }
}

class CustomerListResult {
  final double totalReceivables;
  final int debtorCount;
  final int totalCustomers;
  final List<CustomerModel> customers;

  CustomerListResult({
    required this.totalReceivables,
    required this.debtorCount,
    required this.totalCustomers,
    required this.customers,
  });

  factory CustomerListResult.fromJson(Map<String, dynamic> j) {
    final summary = j['summary'] is Map ? j['summary'] as Map : {};
    final rawList = (j['customers'] as List<dynamic>?) ?? [];
    return CustomerListResult(
      totalReceivables: (summary['total_receivables'] as num?)?.toDouble() ?? 0,
      debtorCount: (summary['debtor_count'] as num?)?.toInt() ?? 0,
      totalCustomers: (summary['total_customers'] as num?)?.toInt() ?? rawList.length,
      customers: rawList
          .whereType()
          .map((e) => CustomerModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class CustomerDebtModel {
  final int debtId;
  final int? transactionId;
  final String? invoiceNumber;
  final double totalAmount;
  final double paidAmount;
  final double remainingAmount;
  final String status;
  final String? dueDate;
  final String? notes;
  final String createdAt;

  CustomerDebtModel({
    required this.debtId,
    this.transactionId,
    this.invoiceNumber,
    required this.totalAmount,
    required this.paidAmount,
    required this.remainingAmount,
    required this.status,
    this.dueDate,
    this.notes,
    required this.createdAt,
  });

  factory CustomerDebtModel.fromJson(Map<String, dynamic> j) {
    return CustomerDebtModel(
      debtId: (j['debt_id'] as num?)?.toInt() ?? 0,
      transactionId: (j['transaction_id'] as num?)?.toInt(),
      invoiceNumber: j['invoice_number']?.toString(),
      totalAmount: (j['total_amount'] as num?)?.toDouble() ?? 0,
      paidAmount: (j['paid_amount'] as num?)?.toDouble() ?? 0,
      remainingAmount: (j['remaining_amount'] as num?)?.toDouble() ?? 0,
      status: j['status']?.toString() ?? 'UNPAID',
      dueDate: j['due_date']?.toString(),
      notes: j['notes']?.toString(),
      createdAt: j['created_at']?.toString() ?? '',
    );
  }
}

class DebtPaymentModel {
  final int debtPaymentId;
  final int debtId;
  final String? invoiceNumber;
  final String paymentMethodName;
  final double amount;
  final String? notes;
  final String? paidByName;
  final String paidAt;

  DebtPaymentModel({
    required this.debtPaymentId,
    required this.debtId,
    this.invoiceNumber,
    required this.paymentMethodName,
    required this.amount,
    this.notes,
    this.paidByName,
    required this.paidAt,
  });

  factory DebtPaymentModel.fromJson(Map<String, dynamic> j) {
    return DebtPaymentModel(
      debtPaymentId: (j['debt_payment_id'] as num?)?.toInt() ?? 0,
      debtId: (j['debt_id'] as num?)?.toInt() ?? 0,
      invoiceNumber: j['invoice_number']?.toString(),
      paymentMethodName: j['payment_method_name']?.toString() ?? 'Tunai',
      amount: (j['amount'] as num?)?.toDouble() ?? 0,
      notes: j['notes']?.toString(),
      paidByName: j['paid_by_name']?.toString(),
      paidAt: j['paid_at']?.toString() ?? '',
    );
  }
}

class CustomerDebtDetailModel {
  final CustomerModel customer;
  final List<CustomerDebtModel> debts;
  final List<DebtPaymentModel> payments;

  CustomerDebtDetailModel({
    required this.customer,
    required this.debts,
    required this.payments,
  });

  factory CustomerDebtDetailModel.fromJson(Map<String, dynamic> j) {
    final custMap = j['customer'] is Map
        ? Map<String, dynamic>.from(j['customer'] as Map)
        : <String, dynamic>{};
    final rawDebts = (j['debts'] as List<dynamic>?) ?? [];
    final rawPayments = (j['payments'] as List<dynamic>?) ?? [];

    return CustomerDebtDetailModel(
      customer: CustomerModel.fromJson(custMap),
      debts: rawDebts
          .whereType()
          .map((e) => CustomerDebtModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      payments: rawPayments
          .whereType()
          .map((e) => DebtPaymentModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}
