class ReturnItemModel {
  final int returnItemId;
  final int transactionItemId;
  final int? productId;
  final String productName;
  final int quantity;
  final double price;
  final double discount;
  final double amount;
  final String? reason;

  ReturnItemModel({
    required this.returnItemId,
    required this.transactionItemId,
    this.productId,
    required this.productName,
    required this.quantity,
    required this.price,
    required this.discount,
    required this.amount,
    this.reason,
  });

  factory ReturnItemModel.fromJson(Map<String, dynamic> json) {
    return ReturnItemModel(
      returnItemId: (json['return_item_id'] as num).toInt(),
      transactionItemId: (json['transaction_item_id'] as num).toInt(),
      productId: json['product_id'] != null ? (json['product_id'] as num).toInt() : null,
      productName: json['product_name']?.toString() ?? '',
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      price: (json['price'] as num?)?.toDouble() ?? 0,
      discount: (json['discount'] as num?)?.toDouble() ?? 0,
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      reason: json['reason']?.toString(),
    );
  }
}

class ReturnModel {
  final int returnId;
  final int transactionId;
  final String returnNumber;
  final String invoiceNumber;
  final String userName;
  final String reason;
  final double totalAmount;
  final String refundMethod;
  final String refundStatus;
  final String? referenceNumber;
  final String status;
  final String createdAt;
  final List<ReturnItemModel> items;

  ReturnModel({
    required this.returnId,
    required this.transactionId,
    required this.returnNumber,
    required this.invoiceNumber,
    required this.userName,
    required this.reason,
    required this.totalAmount,
    required this.refundMethod,
    required this.refundStatus,
    this.referenceNumber,
    required this.status,
    required this.createdAt,
    this.items = const [],
  });

  factory ReturnModel.fromJson(Map<String, dynamic> json) {
    final rawItems = (json['items'] as List<dynamic>?) ?? [];
    return ReturnModel(
      returnId: (json['return_id'] as num).toInt(),
      transactionId: (json['transaction_id'] as num).toInt(),
      returnNumber: json['return_number']?.toString() ?? '',
      invoiceNumber: json['invoice_number']?.toString() ?? '',
      userName: json['user_name']?.toString() ?? '-',
      reason: json['reason']?.toString() ?? '',
      totalAmount: (json['total_amount'] as num?)?.toDouble() ?? 0,
      refundMethod: json['refund_method']?.toString() ?? 'CASH',
      refundStatus: json['refund_status']?.toString() ?? 'COMPLETED',
      referenceNumber: json['reference_number']?.toString(),
      status: json['status']?.toString() ?? 'COMPLETED',
      createdAt: json['created_at']?.toString() ?? '',
      items: rawItems
          .map((e) => ReturnItemModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }
}
