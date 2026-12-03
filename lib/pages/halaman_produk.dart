import 'package:flutter/material.dart';
import '../core/network/dio_client.dart';
import '../core/services/product_service.dart';
import '../core/theme/tema.dart';
import '../models/auth_models.dart';
import '../models/product_models.dart';
import '../widgets/barcode_scanner_dialog.dart';
import '../widgets/glass_card.dart';
import 'halaman_detail_produk.dart';
import 'halaman_kategori.dart';
import 'halaman_layanan.dart';
import 'halaman_riwayat_stok.dart';
import 'halaman_tambah_produk.dart';

class HalamanProduk extends StatefulWidget {
  final StoreModel store;
  const HalamanProduk({super.key, required this.store});

  @override
  State<HalamanProduk> createState() => _HalamanProdukState();
}

class _HalamanProdukState extends State<HalamanProduk> {
  final _service = ProductService();
  final _searchCtrl = TextEditingController();

  List<CategoryModel> _categories = [];
  List<ProductModel> _products = [];
  int? _selectedCategoryId;
  bool _onlyLowStock = false;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  int _page = 1;
  bool _hasMore = false;

  bool get _canManage => widget.store.role == 'OWNER' || widget.store.role == 'MANAGER';

  @override
  void initState() {
    super.initState();
    _initLoad();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _initLoad() async {
    await Future.wait([_loadCategories(), _loadProducts(reset: true)]);
  }

  Future<void> _loadCategories() async {
    try {
      final cats = await _service.getCategories(onlyActive: true);
      if (mounted) setState(() => _categories = cats);
    } catch (_) {}
  }

  Future<void> _loadProducts({bool reset = false}) async {
    if (reset) {
      setState(() {
        _loading = true;
        _error = null;
        _page = 1;
      });
    } else {
      if (_loadingMore || !_hasMore) return;
      setState(() => _loadingMore = true);
    }

    try {
      final res = await _service.getProducts(
        page: reset ? 1 : _page + 1,
        search: _searchCtrl.text,
        categoryId: _selectedCategoryId,
        lowStock: _onlyLowStock,
      );
      if (!mounted) return;
      setState(() {
        if (reset) {
          _products = res.items;
        } else {
          _products.addAll(res.items);
        }
        _page = res.page;
        _hasMore = res.hasMore;
        _loading = false;
        _loadingMore = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  Future<void> _scanAndSearch() async {
    final code = await BarcodeScannerPage.scan(context);
    if (code != null && code.isNotEmpty && mounted) {
      setState(() => _searchCtrl.text = code);
      _loadProducts(reset: true);
    }
  }

  String _rp(double value) {
    final s = value.toStringAsFixed(0);
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      final idx = s.length - i;
      buf.write(s[i]);
      if (idx > 1 && idx % 3 == 1) buf.write('.');
    }
    return 'Rp $buf';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Produk & Stok', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          if (_canManage)
            IconButton(
              tooltip: 'Kategori',
              icon: const Icon(Icons.category_rounded),
              onPressed: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => HalamanKategori(store: widget.store)),
                );
                _loadCategories();
              },
            ),
          if (widget.store.enableServices)
            IconButton(
              tooltip: 'Layanan',
              icon: const Icon(Icons.design_services_rounded),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => HalamanLayanan(store: widget.store)),
                );
              },
            ),
          if (_canManage)
            IconButton(
              tooltip: 'Riwayat Stok',
              icon: const Icon(Icons.history_rounded),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => HalamanRiwayatStok(store: widget.store)),
                );
              },
            ),
        ],
      ),
      floatingActionButton: _canManage
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.smartBlue,
              foregroundColor: AppColors.textOnPrimary,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Produk', style: TextStyle(fontWeight: FontWeight.w700)),
              onPressed: () async {
                final created = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(builder: (_) => HalamanTambahProduk(store: widget.store)),
                );
                if (created == true) _loadProducts(reset: true);
              },
            )
          : null,
      body: CrystalBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                child: Column(
                  children: [
                    TextField(
                      controller: _searchCtrl,
                      textInputAction: TextInputAction.search,
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => _loadProducts(reset: true),
                      decoration: InputDecoration(
                        hintText: 'Cari nama, SKU, atau barcode...',
                        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.smartBlue),
                        suffixIcon: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Scan Barcode',
                              icon: const Icon(Icons.qr_code_scanner_rounded, color: AppColors.smartBlue),
                              onPressed: _scanAndSearch,
                            ),
                            if (_searchCtrl.text.isNotEmpty)
                              IconButton(
                                icon: const Icon(Icons.clear_rounded),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() {});
                                  _loadProducts(reset: true);
                                },
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 36,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _filterChip('Semua', _selectedCategoryId == null && !_onlyLowStock, () {
                            setState(() {
                              _selectedCategoryId = null;
                              _onlyLowStock = false;
                            });
                            _loadProducts(reset: true);
                          }),
                          const SizedBox(width: 8),
                          _filterChip('Stok Menipis', _onlyLowStock, () {
                            setState(() => _onlyLowStock = !_onlyLowStock);
                            _loadProducts(reset: true);
                          }, accent: AppColors.warning),
                          ..._categories.map((c) => Padding(
                                padding: const EdgeInsets.only(left: 8),
                                child: _filterChip(c.name, _selectedCategoryId == c.categoryId, () {
                                  setState(() => _selectedCategoryId = c.categoryId);
                                  _loadProducts(reset: true);
                                }),
                              )),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(child: _buildList()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _filterChip(String label, bool active, VoidCallback onTap, {Color? accent}) {
    final color = accent ?? AppColors.smartBlue;
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? color : AppColors.cardSolid.withAlpha(200),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: active ? color : AppColors.glassBorder),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: active ? AppColors.textOnPrimary : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _buildList() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.smartBlue));
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: GlassCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline_rounded, size: 44, color: AppColors.error),
                const SizedBox(height: 10),
                Text(_error!, textAlign: TextAlign.center),
                const SizedBox(height: 14),
                GradientButton(label: 'Coba Lagi', onPressed: () => _loadProducts(reset: true)),
              ],
            ),
          ),
        ),
      );
    }
    if (_products.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: GlassCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(Icons.inventory_2_outlined, size: 48, color: AppColors.textSecondary),
                SizedBox(height: 10),
                Text(
                  'Belum ada produk ditemukan',
                  style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadProducts(reset: true),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
        itemCount: _products.length + (_hasMore ? 1 : 0),
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, index) {
          if (index == _products.length) {
            return Center(
              child: TextButton(
                onPressed: _loadingMore ? null : () => _loadProducts(reset: false),
                child: _loadingMore
                    ? const CircularProgressIndicator(strokeWidth: 2)
                    : const Text('Muat Lebih Banyak'),
              ),
            );
          }

          final p = _products[index];
          return GlassCard(
            padding: const EdgeInsets.all(14),
            borderRadius: 18,
            onTap: () async {
              final changed = await Navigator.of(context).push<bool>(
                MaterialPageRoute(
                  builder: (_) => HalamanDetailProduk(store: widget.store, productId: p.productId),
                ),
              );
              if (changed == true) _loadProducts(reset: true);
            },
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.lightGray,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.shopping_bag_rounded, color: AppColors.smartBlue),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${p.categoryName ?? 'Tanpa Kategori'} • SKU: ${p.sku ?? '-'}',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _rp(p.sellingPrice),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.smartBlue,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: p.isLowStock
                        ? AppColors.warning.withAlpha(40)
                        : AppColors.successBackground,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '${p.stock}',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: p.isLowStock ? AppColors.warning : AppColors.primaryEmerald,
                        ),
                      ),
                      Text(
                        p.unit,
                        style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
