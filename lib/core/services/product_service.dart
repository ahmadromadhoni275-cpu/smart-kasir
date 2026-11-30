import '../network/dio_client.dart';
import '../../models/product_models.dart';

class ProductService {
  final _dio = DioClient.instance;

  // ---------------- KATEGORI ----------------

  Future<List<CategoryModel>> getCategories({String? search, bool onlyActive = false}) async {
    try {
      final res = await _dio.get('/categories', queryParameters: {
        if (search != null && search.isNotEmpty) 'search': search,
        if (onlyActive) 'active': '1',
      });
      final list = (res.data['data'] as List<dynamic>?) ?? [];
      return list
          .map((e) => CategoryModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<CategoryModel> createCategory(String name) async {
    try {
      final res = await _dio.post('/categories', data: {'name': name.trim()});
      return CategoryModel.fromJson(Map<String, dynamic>.from(res.data['data'] as Map));
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<CategoryModel> updateCategory(int categoryId, String name, String status) async {
    try {
      final res = await _dio.put('/categories/$categoryId', data: {
        'name': name.trim(),
        'status': status,
      });
      return CategoryModel.fromJson(Map<String, dynamic>.from(res.data['data'] as Map));
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<void> deleteCategory(int categoryId) async {
    try {
      await _dio.delete('/categories/$categoryId');
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  // ---------------- PRODUK & LAYANAN ----------------

  Future<PaginatedResult<ProductModel>> getProducts({
    int page = 1,
    int perPage = 20,
    String? search,
    int? categoryId,
    bool lowStock = false,
  }) async {
    return _fetchItems('/products', page: page, perPage: perPage, search: search, categoryId: categoryId, lowStock: lowStock);
  }

  Future<PaginatedResult<ProductModel>> getServices({
    int page = 1,
    int perPage = 20,
    String? search,
  }) async {
    return _fetchItems('/services', page: page, perPage: perPage, search: search);
  }

  Future<PaginatedResult<ProductModel>> _fetchItems(
    String path, {
    int page = 1,
    int perPage = 20,
    String? search,
    int? categoryId,
    bool lowStock = false,
  }) async {
    try {
      final res = await _dio.get(path, queryParameters: {
        'page': page,
        'per_page': perPage,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (categoryId != null) 'category_id': categoryId,
        if (lowStock) 'low_stock': '1',
      });
      final list = (res.data['data'] as List<dynamic>?) ?? [];
      final meta = Map<String, dynamic>.from((res.data['meta'] as Map?) ?? {});
      return PaginatedResult<ProductModel>(
        items: list.map((e) => ProductModel.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
        page: (meta['page'] as num?)?.toInt() ?? page,
        totalPages: (meta['total_pages'] as num?)?.toInt() ?? 1,
        total: (meta['total'] as num?)?.toInt() ?? list.length,
      );
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<ProductModel> getProductDetail(int productId) async {
    try {
      final res = await _dio.get('/products/$productId');
      return ProductModel.fromJson(Map<String, dynamic>.from(res.data['data'] as Map));
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<ProductModel> createProduct(Map<String, dynamic> payload) async {
    try {
      final res = await _dio.post('/products', data: payload);
      return ProductModel.fromJson(Map<String, dynamic>.from(res.data['data'] as Map));
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<ProductModel> createService(Map<String, dynamic> payload) async {
    try {
      final res = await _dio.post('/services', data: payload);
      return ProductModel.fromJson(Map<String, dynamic>.from(res.data['data'] as Map));
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<ProductModel> updateProduct(int productId, Map<String, dynamic> payload) async {
    try {
      final res = await _dio.put('/products/$productId', data: payload);
      return ProductModel.fromJson(Map<String, dynamic>.from(res.data['data'] as Map));
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<void> deleteProduct(int productId) async {
    try {
      await _dio.delete('/products/$productId');
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  // ---------------- STOK ----------------

  Future<dynamic> adjustStock({
    required int productId,
    required String type,
    required int quantity,
    required String note,
  }) async {
    try {
      final res = await _dio.post('/products/$productId/stock-adjust', data: {
        'type': type,
        'quantity': quantity,
        'note': note.trim(),
      });
      return Map<String, dynamic>.from(res.data['data'] as Map);
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }

  Future<PaginatedResult<StockMovementModel>> getStockMovements({
    int page = 1,
    int perPage = 20,
    int? productId,
    String? type,
  }) async {
    try {
      final res = await _dio.get('/stock-movements', queryParameters: {
        'page': page,
        'per_page': perPage,
        if (productId != null) 'product_id': productId,
        if (type != null && type.isNotEmpty) 'type': type,
      });
      final list = (res.data['data'] as List<dynamic>?) ?? [];
      final meta = Map<String, dynamic>.from((res.data['meta'] as Map?) ?? {});
      return PaginatedResult<StockMovementModel>(
        items: list.map((e) => StockMovementModel.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
        page: (meta['page'] as num?)?.toInt() ?? page,
        totalPages: (meta['total_pages'] as num?)?.toInt() ?? 1,
        total: (meta['total'] as num?)?.toInt() ?? list.length,
      );
    } catch (e) {
      throw DioClient.parseError(e);
    }
  }
}
