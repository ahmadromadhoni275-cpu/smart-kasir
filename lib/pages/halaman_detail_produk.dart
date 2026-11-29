import 'package:flutter/material.dart';
import '../core/network/dio_client.dart';
import '../core/services/product_service.dart';
import '../core/theme/tema.dart';
import '../models/auth_models.dart';
import '../models/product_models.dart';
import '../widgets/glass_card.dart';
import '../widgets/popup_notifikasi.dart';
import 'halaman_edit_produk.dart';
import 'halaman_riwayat_stok.dart';
import 'halaman_stok.dart';

class HalamanDetailProduk extends StatefulWidget {
  final StoreModel store;
  final int productId;

  const HalamanDetailProduk({
    super.key,
    required this.store,
    required this.productId,
  });

  @override
  State<HalamanDetailProduk> createState() => _HalamanDetailProdukState();
}

class _HalamanDetailProdukState extends State<HalamanDetailProduk> {
  final _service = ProductService();
  ProductModel? _product;
  bool _loading = true;
  String? _error;
  bool _changed = false;

  bool get _canManage => widget.store.role == 'OWNER' || widget.store.role == 'MANAGER';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final p = await _service.getProductDetail(widget.productId);
      if (!mounted) return;
      setState(() {
        _product = p;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _delete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Produk?'),
        content: Text('Produk "${_product?.name}" akan dinonaktifkan dari katalog cabang.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    PopupNotifikasi.showLoading(context, title: 'Menghapus Produk...');
    try {
      await _service.deleteProduct(widget.productId);
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.success,
        title: 'Produk Dihapus',
        message: 'Produk berhasil dihapus dari daftar aktif.',
        onConfirm: () => Navigator.of(context).pop(true),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(context, type: NotificationType.error, title: 'Gagal', message: e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_changed);
      },
      child: Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          title: const Text('Detail Produk', style: TextStyle(fontWeight: FontWeight.w800)),
          actions: [
            if (_canManage && _product != null)
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                onPressed: _delete,
              ),
          ],
        ),
        body: CrystalBackground(
          child: SafeArea(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppColors.smartBlue))
                : _error != null
                    ? Center(child: Text(_error!))
                    : _buildContent(_product!),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(ProductModel p) {
    final margin = p.sellingPrice - p.purchasePrice;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.name,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${p.categoryName ?? 'Tanpa Kategori'} • Status: ${p.status}',
                  style: const TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 16),
                _infoRow('SKU', p.sku ?? '-'),
                _infoRow('Barcode', p.barcode ?? '-'),
                _infoRow('Harga Jual', 'Rp ${p.sellingPrice.toStringAsFixed(0)}'),
                if (_canManage) _infoRow('Harga Beli (HPP)', 'Rp ${p.purchasePrice.toStringAsFixed(0)}'),
                if (_canManage) _infoRow('Estimasi Laba/Unit', 'Rp ${margin.toStringAsFixed(0)}'),
                _infoRow('Stok Saat Ini', '${p.stock} ${p.unit}'),
                _infoRow('Stok Minimum', '${p.minStock} ${p.unit}'),
              ],
            ),
          ),
          if (_canManage) ...[
            const SizedBox(height: 14),
            GradientButton(
              label: 'Edit Produk',
              icon: Icons.edit_rounded,
              onPressed: () async {
                final ok = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) => HalamanEditProduk(store: widget.store, product: p),
                  ),
                );
                if (ok == true) {
                  _changed = true;
                  _load();
                }
              },
            ),
            const SizedBox(height: 10),
            GradientButton(
              label: 'Sesuaikan Stok',
              icon: Icons.tune_rounded,
              colors: const [AppColors.primaryEmerald, AppColors.iceCyan],
              onPressed: () async {
                final ok = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) => HalamanStok(store: widget.store, product: p),
                  ),
                );
                if (ok == true) {
                  _changed = true;
                  _load();
                }
              },
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.history_rounded),
              label: const Text('Lihat Riwayat Stok Produk Ini'),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => HalamanRiwayatStok(
                      store: widget.store,
                      productId: p.productId,
                      productName: p.name,
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
          Text(value, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}
