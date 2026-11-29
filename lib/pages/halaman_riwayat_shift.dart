import 'package:flutter/material.dart';
import '../core/network/dio_client.dart';
import '../core/services/shift_service.dart';
import '../core/theme/tema.dart';
import '../models/auth_models.dart';
import '../models/shift_models.dart';
import '../widgets/glass_card.dart';
import 'halaman_laporan_shift.dart';

class HalamanRiwayatShift extends StatefulWidget {
  final StoreModel store;
  const HalamanRiwayatShift({super.key, required this.store});

  @override
  State<HalamanRiwayatShift> createState() => _HalamanRiwayatShiftState();
}

class _HalamanRiwayatShiftState extends State<HalamanRiwayatShift> {
  final _service = ShiftService();
  List<ShiftModel> _items = [];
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
      final res = await _service.getShiftHistory(page: reset ? 1 : _page + 1);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Riwayat Shift', style: TextStyle(fontWeight: FontWeight.w800))),
      body: CrystalBackground(
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: AppColors.smartBlue))
              : _error != null
                  ? Center(child: Text(_error!))
                  : _items.isEmpty
                      ? const Center(child: Text('Belum ada riwayat shift'))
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
                              final s = _items[i];
                              final isOpen = s.status == 'OPEN';
                              return GlassCard(
                                padding: const EdgeInsets.all(14),
                                borderRadius: 16,
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => HalamanLaporanShift(
                                        store: widget.store,
                                        shiftId: s.shiftId,
                                      ),
                                    ),
                                  );
                                },
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(s.shiftName ?? 'Shift #${s.shiftId}',
                                              style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                                          Text('${s.cashierName} • ${s.openedAt}',
                                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                          Text('Selisih: Rp ${s.difference.toStringAsFixed(0)}',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w800,
                                                color: s.difference < 0 ? AppColors.error : AppColors.primaryEmerald,
                                              )),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: isOpen ? AppColors.successBackground : AppColors.lightGray,
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Text(
                                        s.status,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: isOpen ? AppColors.primaryEmerald : AppColors.textSecondary,
                                        ),
                                      ),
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
