class CashMovementModel {
  final int cashMovementId;
  final String type;
  final double amount;
  final String? description;
  final int? referenceId;
  final String createdAt;

  CashMovementModel({
    required this.cashMovementId,
    required this.type,
    required this.amount,
    this.description,
    this.referenceId,
    required this.createdAt,
  });

  factory CashMovementModel.fromJson(Map<String, dynamic> json) {
    return CashMovementModel(
      cashMovementId: (json['cash_movement_id'] as num).toInt(),
      type: json['type']?.toString() ?? 'CASH_IN',
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      description: json['description']?.toString(),
      referenceId: json['reference_id'] != null ? (json['reference_id'] as num).toInt() : null,
      createdAt: json['created_at']?.toString() ?? '',
    );
  }
}

class ShiftPaymentBreakdown {
  final String method;
  final int txCount;
  final double totalAmount;

  ShiftPaymentBreakdown({
    required this.method,
    required this.txCount,
    required this.totalAmount,
  });

  factory ShiftPaymentBreakdown.fromJson(Map<String, dynamic> json) {
    return ShiftPaymentBreakdown(
      method: json['method']?.toString() ?? 'CASH',
      txCount: (json['tx_count'] as num?)?.toInt() ?? 0,
      totalAmount: (json['total_amount'] as num?)?.toDouble() ?? 0,
    );
  }
}

class ShiftModel {
  final int shiftId;
  final int storeId;
  final int userId;
  final String cashierName;
  final String? shiftName;
  final String status;
  final String openedAt;
  final String? closedAt;
  final double openingCash;
  final double totalCashIn;
  final double totalCashOut;
  final double cashSales;
  final double cashRefund;
  final double netCashSales;
  final double expectedCash;
  final double actualCash;
  final double difference;
  final String? notes;
  final List<CashMovementModel> cashMovements;
  final int transactionCount;
  final List<ShiftPaymentBreakdown> paymentBreakdown;
  final Map<String, dynamic>? storeInfo;
  final Map<String, dynamic>? debtSummary;

  ShiftModel({
    required this.shiftId,
    required this.storeId,
    required this.userId,
    required this.cashierName,
    this.shiftName,
    required this.status,
    required this.openedAt,
    this.closedAt,
    required this.openingCash,
    required this.totalCashIn,
    required this.totalCashOut,
    required this.cashSales,
    required this.cashRefund,
    required this.netCashSales,
    required this.expectedCash,
    required this.actualCash,
    required this.difference,
    this.notes,
    this.cashMovements = const [],
    this.transactionCount = 0,
    this.paymentBreakdown = const [],
    this.storeInfo,
    this.debtSummary,
  });

  factory ShiftModel.fromJson(Map<String, dynamic> json) {
    final rawMov = (json['cash_movements'] as List<dynamic>?) ?? [];
    final rawPay = (json['payment_breakdown'] as List<dynamic>?) ?? [];

    return ShiftModel(
      shiftId: (json['shift_id'] as num).toInt(),
      storeId: (json['store_id'] as num).toInt(),
      userId: (json['user_id'] as num).toInt(),
      cashierName: json['cashier_name']?.toString() ?? '-',
      shiftName: json['shift_name']?.toString(),
      status: json['status']?.toString() ?? 'OPEN',
      openedAt: json['opened_at']?.toString() ?? '',
      closedAt: json['closed_at']?.toString(),
      openingCash: (json['opening_cash'] as num?)?.toDouble() ?? 0,
      totalCashIn: (json['total_cash_in'] as num?)?.toDouble() ?? 0,
      totalCashOut: (json['total_cash_out'] as num?)?.toDouble() ?? 0,
      cashSales: (json['cash_sales'] as num?)?.toDouble() ?? 0,
      cashRefund: (json['cash_refund'] as num?)?.toDouble() ?? 0,
      netCashSales: (json['net_cash_sales'] as num?)?.toDouble() ?? 0,
      expectedCash: (json['expected_cash'] as num?)?.toDouble() ?? 0,
      actualCash: (json['actual_cash'] as num?)?.toDouble() ?? 0,
      difference: (json['difference'] as num?)?.toDouble() ?? 0,
      notes: json['notes']?.toString(),
      cashMovements: rawMov
          .map((e) => CashMovementModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      transactionCount: (json['transaction_count'] as num?)?.toInt() ?? 0,
      paymentBreakdown: rawPay
          .map((e) => ShiftPaymentBreakdown.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      storeInfo: json['store'] is Map ? Map<String, dynamic>.from(json['store'] as Map) : null,
      debtSummary: json['debt_summary'] is Map
          ? Map<String, dynamic>.from(json['debt_summary'] as Map)
          : null,
    );
  }
}
