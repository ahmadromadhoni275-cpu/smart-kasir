class UserModel {
  final int userId;
  final String name;
  final String email;
  final String? phone;
  final String status;
  final String? referralCode;

  UserModel({
    required this.userId,
    required this.name,
    required this.email,
    this.phone,
    required this.status,
    this.referralCode,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      userId: (json['user_id'] as num).toInt(),
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString(),
      status: json['status']?.toString() ?? 'ACTIVE',
      referralCode: json['referral_code']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'name': name,
        'email': email,
        'phone': phone,
        'status': status,
        'referral_code': referralCode,
      };
}

class StoreModel {
  final int storeId;
  final int businessId;
  final String businessName;
  final String name;
  final String? address;
  final String? phone;
  final String? logo;
  final String? receiptFooter;
  final String role;
  final bool enableProducts;
  final bool enableServices;
  final bool enableTableNumber;
  final bool enableOrderType;

  StoreModel({
    required this.storeId,
    required this.businessId,
    required this.businessName,
    required this.name,
    this.address,
    this.phone,
    this.logo,
    this.receiptFooter,
    required this.role,
    required this.enableProducts,
    required this.enableServices,
    required this.enableTableNumber,
    required this.enableOrderType,
  });

  factory StoreModel.fromJson(Map<String, dynamic> json) {
    return StoreModel(
      storeId: (json['store_id'] as num).toInt(),
      businessId: (json['business_id'] as num).toInt(),
      businessName: json['business_name']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      address: json['address']?.toString(),
      phone: json['phone']?.toString(),
      logo: json['logo']?.toString(),
      receiptFooter: json['receipt_footer']?.toString(),
      role: json['role']?.toString() ?? 'KASIR',
      enableProducts: json['enable_products'] == true || json['enable_products'] == 1,
      enableServices: json['enable_services'] == true || json['enable_services'] == 1,
      enableTableNumber: json['enable_table_number'] == true || json['enable_table_number'] == 1,
      enableOrderType: json['enable_order_type'] == true || json['enable_order_type'] == 1,
    );
  }

  Map<String, dynamic> toJson() => {
        'store_id': storeId,
        'business_id': businessId,
        'business_name': businessName,
        'name': name,
        'address': address,
        'phone': phone,
        'logo': logo,
        'receipt_footer': receiptFooter,
        'role': role,
        'enable_products': enableProducts,
        'enable_services': enableServices,
        'enable_table_number': enableTableNumber,
        'enable_order_type': enableOrderType,
      };
}

class AuthSessionData {
  final String? token;
  final UserModel user;
  final List<StoreModel> stores;

  AuthSessionData({
    this.token,
    required this.user,
    required this.stores,
  });

  factory AuthSessionData.fromJson(Map<String, dynamic> json) {
    final rawStores = (json['stores'] as List<dynamic>?) ?? [];
    return AuthSessionData(
      token: json['token']?.toString(),
      user: UserModel.fromJson(Map<String, dynamic>.from(json['user'] as Map)),
      stores: rawStores
          .map((e) => StoreModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }
}
