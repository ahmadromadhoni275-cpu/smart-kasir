import 'package:flutter/material.dart';
import '../core/network/dio_client.dart';
import '../core/services/product_service.dart';
import '../core/theme/tema.dart';
import '../models/auth_models.dart';
import '../models/product_models.dart';
import '../widgets/glass_card.dart';

class HalamanRiwayatStok extends StatefulWidget {
  final StoreModel store;
  final int? productId;
  final String? productName;

  const HalamanRiwayatStok({
    super.key,
    required this.store,
    this.productId,
    this.productName,
  });

  @override
  State<HalamanRiwayatStok> createState() => _HalamanRiwayatStokState();
}

class _HalamanRiwayatStokState extends State<HalamanRiwayatStok> {
  final _service = ProductService();
  List<StockMovementModel> _items = [];
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  int _page = 1;
  bool _hasMore = false;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  Future<void> _load({bool reset = false}) async {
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
      final res = await _service.getStockMovements(
        page: reset ? 1 : _page + 1,
        productId: widget.productId,
      );
      if (!mounted) return;
      setState(() {
        if (reset) {
          _items = res.items;
        } else {
          _items.addAll(res.items);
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

  Color _typeColor(String type) {
    switch (type) {
      case 'IN':
        return AppColors.primaryEmerald;
      case 'OUT':
        return AppColors.error;
      case 'RETURN':
        return AppColors.smartBlue;
      default:
        return AppColors.warning;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
          widget.productName != null ? 'Stok: ${widget.productName}' : 'Riwayat Stok',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: CrystalBackground(
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: AppColors.smartBlue))
              : _error != null
                  ? Center(child: Text(_error!))
                  : _items.isEmpty
                      ? const Center(child: Text('Belum ada riwayat perubahan stok'))
                      : RefreshIndicator(
                          onRefresh: () => _load(reset: true),
                          child: ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: _items.length + (_hasMore ? 1 : 0),
                            separatorBuilder: (_, __) => const SizedBox(height: 10),
                            itemBuilder: (_, i) {
                              if (i == _items.length) {
                                return Center(
                                  child: TextButton(
                                    onPressed: _loadingMore ? null : () => _load(reset: false),
                                    child: const Text('Muat Lebih Banyak'),
                                  ),
                                );
                              }
                              final m = _items[i];
                              final color = _typeColor(m.type);
                              return GlassCard(
                                padding: const EdgeInsets.all(14),
                                borderRadius: 16,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: color.withAlpha(35),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            m.type,
                                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: color),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            m.productName,
                                            style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                                          ),
                                        ),
                                        Text(
                                          '${m.stockBefore} → ${m.stockAfter} ${m.unit}',
                                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.smartBlue),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      m.note?.isNotEmpty == true ? m.note! : (m.referenceType ?? '-'),
                                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${m.userName} • ${m.createdAt}',
                                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                    ),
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
