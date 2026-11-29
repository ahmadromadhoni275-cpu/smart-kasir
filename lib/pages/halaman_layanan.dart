import 'package:flutter/material.dart';
import '../core/network/dio_client.dart';
import '../core/services/product_service.dart';
import '../core/theme/tema.dart';
import '../models/auth_models.dart';
import '../models/product_models.dart';
import '../widgets/glass_card.dart';
import '../widgets/popup_notifikasi.dart';
import 'halaman_edit_layanan.dart';
import 'halaman_tambah_layanan.dart';

class HalamanLayanan extends StatefulWidget {
  final StoreModel store;
  const HalamanLayanan({super.key, required this.store});

  @override
  State<HalamanLayanan> createState() => _HalamanLayananState();
}

class _HalamanLayananState extends State<HalamanLayanan> {
  final _service = ProductService();
  List<ProductModel> _items = [];
  bool _loading = true;
  String? _error;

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
      final res = await _service.getServices(page: 1, perPage: 50);
      if (!mounted) return;
      setState(() {
        _items = res.items;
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

  Future<void> _delete(ProductModel item) async {
    PopupNotifikasi.showLoading(context, title: 'Menghapus Layanan...');
    try {
      await _service.deleteProduct(item.productId);
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.success,
        title: 'Layanan Dihapus',
        message: 'Layanan "${item.name}" berhasil dihapus.',
      );
      _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(context, type: NotificationType.error, title: 'Gagal', message: e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Daftar Layanan', style: TextStyle(fontWeight: FontWeight.w800))),
      floatingActionButton: _canManage
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.smartBlue,
              foregroundColor: AppColors.textOnPrimary,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Layanan'),
              onPressed: () async {
                final ok = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(builder: (_) => HalamanTambahLayanan(store: widget.store)),
                );
                if (ok == true) _load();
              },
            )
          : null,
      body: CrystalBackground(
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: AppColors.smartBlue))
              : _error != null
                  ? Center(child: Text(_error!))
                  : _items.isEmpty
                      ? const Center(child: Text('Belum ada layanan terdaftar'))
                      : RefreshIndicator(
                          onRefresh: _load,
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
                            itemCount: _items.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 10),
                            itemBuilder: (_, i) {
                              final item = _items[i];
                              return GlassCard(
                                padding: const EdgeInsets.all(14),
                                borderRadius: 16,
                                child: Row(
                                  children: [
                                    const Icon(Icons.design_services_rounded, color: AppColors.primaryEmerald),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(item.name,
                                              style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                                          Text(
                                            'Rp ${item.sellingPrice.toStringAsFixed(0)} / ${item.unit}',
                                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.smartBlue),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (_canManage) ...[
                                      IconButton(
                                        icon: const Icon(Icons.edit_rounded, color: AppColors.smartBlue),
                                        onPressed: () async {
                                          final ok = await Navigator.of(context).push<bool>(
                                            MaterialPageRoute(
                                              builder: (_) => HalamanEditLayanan(store: widget.store, serviceItem: item),
                                            ),
                                          );
                                          if (ok == true) _load();
                                        },
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                                        onPressed: () => _delete(item),
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
        ),
      ),
    );
  }
}
