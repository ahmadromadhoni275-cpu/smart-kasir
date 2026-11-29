class CategoryModel {
  final int categoryId;
  final int storeId;
  final String name;
  final String status;

  CategoryModel({
    required this.categoryId,
    required this.storeId,
    required this.name,
    required this.status,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      categoryId: (json['category_id'] as num).toInt(),
      storeId: (json['store_id'] as num).toInt(),
      name: json['name']?.toString() ?? '',
      status: json['status']?.toString() ?? 'ACTIVE',
    );
  }
}

class ProductModel {
  final int productId;
  final int storeId;
  final int? categoryId;
  final String? categoryName;
  final String? sku;
  final String? barcode;
  final String name;
  final double purchasePrice;
  final double sellingPrice;
  final int stock;
  final int minStock;
  final String unit;
  final String? image;
  final String status;
  final String productType;
  final bool isLowStock;

  ProductModel({
    required this.productId,
    required this.storeId,
    this.categoryId,
    this.categoryName,
    this.sku,
    this.barcode,
    required this.name,
    required this.purchasePrice,
    required this.sellingPrice,
    required this.stock,
    required this.minStock,
    required this.unit,
    this.image,
    required this.status,
    required this.productType,
    required this.isLowStock,
  });

  bool get isService => productType == 'SERVICE';

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      productId: (json['product_id'] as num).toInt(),
      storeId: (json['store_id'] as num).toInt(),
      categoryId: json['category_id'] != null ? (json['category_id'] as num).toInt() : null,
      categoryName: json['category_name']?.toString(),
      sku: json['sku']?.toString(),
      barcode: json['barcode']?.toString(),
      name: json['name']?.toString() ?? '',
      purchasePrice: (json['purchase_price'] as num?)?.toDouble() ?? 0,
      sellingPrice: (json['selling_price'] as num?)?.toDouble() ?? 0,
      stock: (json['stock'] as num?)?.toInt() ?? 0,
      minStock: (json['min_stock'] as num?)?.toInt() ?? 0,
      unit: json['unit']?.toString() ?? 'Pcs',
      image: json['image']?.toString(),
      status: json['status']?.toString() ?? 'ACTIVE',
      productType: json['product_type']?.toString() ?? 'PRODUCT',
      isLowStock: json['is_low_stock'] == true,
    );
  }
}

class StockMovementModel {
  final int stockMovementId;
  final int productId;
  final String productName;
  final String unit;
  final String type;
  final int quantity;
  final int stockBefore;
  final int stockAfter;
  final String? referenceType;
  final int? referenceId;
  final String userName;
  final String? note;
  final String createdAt;

  StockMovementModel({
    required this.stockMovementId,
    required this.productId,
    required this.productName,
    required this.unit,
    required this.type,
    required this.quantity,
    required this.stockBefore,
    required this.stockAfter,
    this.referenceType,
    this.referenceId,
    required this.userName,
    this.note,
    required this.createdAt,
  });

  factory StockMovementModel.fromJson(Map<String, dynamic> json) {
    return StockMovementModel(
      stockMovementId: (json['stock_movement_id'] as num).toInt(),
      productId: (json['product_id'] as num).toInt(),
      productName: json['product_name']?.toString() ?? '',
      unit: json['unit']?.toString() ?? 'Pcs',
      type: json['type']?.toString() ?? 'ADJUSTMENT',
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      stockBefore: (json['stock_before'] as num?)?.toInt() ?? 0,
      stockAfter: (json['stock_after'] as num?)?.toInt() ?? 0,
      referenceType: json['reference_type']?.toString(),
      referenceId: json['reference_id'] != null ? (json['reference_id'] as num).toInt() : null,
      userName: json['user_name']?.toString() ?? '-',
      note: json['note']?.toString(),
      createdAt: json['created_at']?.toString() ?? '',
    );
  }
}

class PaginatedResult<T> {
  final List<T> items;
  final int page;
  final int totalPages;
  final int total;

  PaginatedResult({
    required this.items,
    required this.page,
    required this.totalPages,
    required this.total,
  });

  bool get hasMore => page < totalPages;
}
