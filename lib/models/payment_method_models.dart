class PaymentMethodModel {
  final int paymentMethodId;
  final int storeId;
  final String method; // QRIS, TRANSFER, EWALLET
  final String name;
  final String? accountNumber;
  final String? accountName;
  final String? qrisImage;
  final String? qrisImageUrl;
  final String status; // ACTIVE, INACTIVE

  PaymentMethodModel({
    required this.paymentMethodId,
    required this.storeId,
    required this.method,
    required this.name,
    this.accountNumber,
    this.accountName,
    this.qrisImage,
    this.qrisImageUrl,
    required this.status,
  });

  bool get isActive => status == 'ACTIVE';

  factory PaymentMethodModel.fromJson(Map<String, dynamic> json) {
    return PaymentMethodModel(
      paymentMethodId: (json['payment_method_id'] as num).toInt(),
      storeId: (json['store_id'] as num).toInt(),
      method: json['method']?.toString() ?? 'TRANSFER',
      name: json['name']?.toString() ?? '',
      accountNumber: json['account_number']?.toString(),
      accountName: json['account_name']?.toString(),
      qrisImage: json['qris_image']?.toString(),
      qrisImageUrl: json['qris_image_url']?.toString(),
      status: json['status']?.toString() ?? 'ACTIVE',
    );
  }
}
