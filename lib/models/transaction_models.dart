import 'product_models.dart';

class CartItem {
  final ProductModel product;
  int quantity;
  double discount;
  String? note;
  String orderType;

  CartItem({
    required this.product,
    this.quantity = 1,
    this.discount = 0,
    this.note,
    this.orderType = 'TAKEAWAY',
  });

  double get lineSubtotal => (product.sellingPrice * quantity) - discount;

  Map<String, dynamic> toCheckoutJson(bool enableOrderType) => {
        'product_id': product.productId,
        'quantity': quantity,
        'discount': discount,
        'order_type': enableOrderType ? orderType : 'TAKEAWAY',
        if (note != null && note!.trim().isNotEmpty) 'note': note!.trim(),
      };
}

class PaymentEntry {
  final String method; // CASH, QRIS, TRANSFER, EWALLET
  final int? paymentMethodId;
  final String label;
  final double amount;
  final String? referenceNumber;
  final String? qrisImageUrl;
  final String? accountInfo;
  bool confirmed;

  PaymentEntry({
    required this.method,
    this.paymentMethodId,
    required this.label,
    required this.amount,
    this.referenceNumber,
    this.qrisImageUrl,
    this.accountInfo,
    this.confirmed = false,
  });

  Map<String, dynamic> toCheckoutJson() => {
        'method': method,
        if (paymentMethodId != null) 'payment_method_id': paymentMethodId,
        'amount': amount,
        if (referenceNumber != null && referenceNumber!.trim().isNotEmpty)
          'reference_number': referenceNumber!.trim(),
        'confirmed': method == 'CASH' ? true : confirmed,
      };
}

class TransactionItemModel {
  final int transactionItemId;
  final int? productId;
  final String itemType;
  final String? orderType;
  final String? note;
  final String productName;
  final double price;
  final int quantity;
  final double discount;
  final double subtotal;

  TransactionItemModel({
    required this.transactionItemId,
    this.productId,
    required this.itemType,
    this.orderType,
    this.note,
    required this.productName,
    required this.price,
    required this.quantity,
    required this.discount,
    required this.subtotal,
  });

  factory TransactionItemModel.fromJson(Map<String, dynamic> json) {
    return TransactionItemModel(
      transactionItemId: (json['transaction_item_id'] as num).toInt(),
      productId: json['product_id'] != null ? (json['product_id'] as num).toInt() : null,
      itemType: json['item_type']?.toString() ?? 'PRODUCT',
      orderType: json['order_type']?.toString(),
      note: json['note']?.toString(),
      productName: json['product_name']?.toString() ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0,
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      discount: (json['discount'] as num?)?.toDouble() ?? 0,
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0,
    );
  }
}

class TransactionPaymentModel {
  final int paymentId;
  final String method;
  final int? paymentMethodId;
  final String paymentMethodName;
  final double amount;
  final String? referenceNumber;
  final String status;

  TransactionPaymentModel({
    required this.paymentId,
    required this.method,
    this.paymentMethodId,
    required this.paymentMethodName,
    required this.amount,
    this.referenceNumber,
    required this.status,
  });

  factory TransactionPaymentModel.fromJson(Map<String, dynamic> json) {
    return TransactionPaymentModel(
      paymentId: (json['payment_id'] as num).toInt(),
      method: json['method']?.toString() ?? 'CASH',
      paymentMethodId: json['payment_method_id'] != null
          ? (json['payment_method_id'] as num).toInt()
          : null,
      paymentMethodName: json['payment_method_name']?.toString() ?? 'Tunai',
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      referenceNumber: json['reference_number']?.toString(),
      status: json['status']?.toString() ?? 'SUCCESS',
    );
  }
}

class TransactionDetailModel {
  final int transactionId;
  final int storeId;
  final int? shiftId;
  final String cashierName;
  final String invoiceNumber;
  final String? idempotencyKey;
  final String? tableName;
  final double subtotal;
  final double discount;
  final double tax;
  final double grandTotal;
  final double totalPaid;
  final double changeAmount;
  final String paymentStatus;
  final String transactionStatus;
  final String? notes;
  final String createdAt;
  final Map<String, dynamic> store;
  final List<TransactionItemModel> items;
  final List<TransactionPaymentModel> payments;

  TransactionDetailModel({
    required this.transactionId,
    required this.storeId,
    this.shiftId,
    required this.cashierName,
    required this.invoiceNumber,
    this.idempotencyKey,
    this.tableName,
    required this.subtotal,
    required this.discount,
    required this.tax,
    required this.grandTotal,
    required this.totalPaid,
    required this.changeAmount,
    required this.paymentStatus,
    required this.transactionStatus,
    this.notes,
    required this.createdAt,
    required this.store,
    required this.items,
    required this.payments,
  });

  factory TransactionDetailModel.fromJson(Map<String, dynamic> json) {
    final rawItems = (json['items'] as List<dynamic>?) ?? [];
    final rawPays = (json['payments'] as List<dynamic>?) ?? [];
    return TransactionDetailModel(
      transactionId: (json['transaction_id'] as num).toInt(),
      storeId: (json['store_id'] as num).toInt(),
      shiftId: json['shift_id'] != null ? (json['shift_id'] as num).toInt() : null,
      cashierName: json['cashier_name']?.toString() ?? '-',
      invoiceNumber: json['invoice_number']?.toString() ?? '',
      idempotencyKey: json['idempotency_key']?.toString(),
      tableName: json['table_name']?.toString(),
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0,
      discount: (json['discount'] as num?)?.toDouble() ?? 0,
      tax: (json['tax'] as num?)?.toDouble() ?? 0,
      grandTotal: (json['grand_total'] as num?)?.toDouble() ?? 0,
      totalPaid: (json['total_paid'] as num?)?.toDouble() ?? 0,
      changeAmount: (json['change_amount'] as num?)?.toDouble() ?? 0,
      paymentStatus: json['payment_status']?.toString() ?? 'PAID',
      transactionStatus: json['transaction_status']?.toString() ?? 'COMPLETED',
      notes: json['notes']?.toString(),
      createdAt: json['created_at']?.toString() ?? '',
      store: Map<String, dynamic>.from((json['store'] as Map?) ?? {}),
      items: rawItems
          .map((e) => TransactionItemModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      payments: rawPays
          .map((e) => TransactionPaymentModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }
}
