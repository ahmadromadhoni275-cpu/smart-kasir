import 'package:flutter/material.dart';
import '../core/network/dio_client.dart';
import '../core/services/transaction_service.dart';
import '../core/theme/tema.dart';
import '../models/auth_models.dart';
import '../widgets/glass_card.dart';
import 'halaman_detail_transaksi.dart';
import 'halaman_riwayat_retur.dart';

class HalamanRiwayatTransaksi extends StatefulWidget {
  final StoreModel store;
  const HalamanRiwayatTransaksi({super.key, required this.store});

  @override
  State<HalamanRiwayatTransaksi> createState() => _HalamanRiwayatTransaksiState();
}

class _HalamanRiwayatTransaksiState extends State<HalamanRiwayatTransaksi> {
  final _service = TransactionService();
  final _searchCtrl = TextEditingController();

  List<dynamic> _items = [];
  String? _statusFilter;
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

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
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
      final res = await _service.getHistory(
        page: reset ? 1 : _page + 1,
        search: _searchCtrl.text,
        status: _statusFilter,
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

  Color _statusColor(String status) {
    switch (status) {
      case 'COMPLETED':
        return AppColors.primaryEmerald;
      case 'CANCELED':
        return AppColors.error;
      case 'REFUNDED':
      case 'PARTIAL_REFUND':
        return AppColors.warning;
      default:
        return AppColors.textSecondary;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'COMPLETED':
        return 'SELESAI';
      case 'CANCELED':
        return 'DIBATALKAN';
      case 'REFUNDED':
        return 'DIRETUR PENUH';
      case 'PARTIAL_REFUND':
        return 'RETUR SEBAGIAN';
      default:
        return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Riwayat Transaksi', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: 'Riwayat Retur',
            icon: const Icon(Icons.assignment_return_rounded),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => HalamanRiwayatRetur(store: widget.store)),
              );
            },
          ),
        ],
      ),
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
                      onSubmitted: (_) => _load(reset: true),
                      decoration: const InputDecoration(
                        hintText: 'Cari nomor invoice...',
                        prefixIcon: Icon(Icons.search_rounded, color: AppColors.smartBlue),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 34,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _chip('Semua', null),
                          const SizedBox(width: 8),
                          _chip('Selesai', 'COMPLETED'),
                          const SizedBox(width: 8),
                          _chip('Dibatalkan', 'CANCELED'),
                          const SizedBox(width: 8),
                          _chip('Diretur', 'REFUNDED'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator(color: AppColors.smartBlue))
                    : _error != null
                        ? Center(child: Text(_error!))
                        : _items.isEmpty
                            ? const Center(child: Text('Belum ada transaksi'))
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
                                    final t = _items[i];
                                    final returnedTotal = (t['returned_total'] as num?)?.toDouble() ?? 0.0;
                                    final rawStatus = t['transaction_status']?.toString() ?? 'COMPLETED';
                                    final displayStatus = t['display_status']?.toString() ??
                                        ((rawStatus == 'COMPLETED' && returnedTotal > 0) ? 'PARTIAL_REFUND' : rawStatus);
                                    final col = _statusColor(displayStatus);

                                    return GlassCard(
                                      padding: const EdgeInsets.all(14),
                                      borderRadius: 16,
                                      onTap: () async {
                                        final changed = await Navigator.of(context).push<bool>(
                                          MaterialPageRoute(
                                            builder: (_) => HalamanDetailTransaksi(
                                              store: widget.store,
                                              transactionId: (t['transaction_id'] as num).toInt(),
                                            ),
                                          ),
                                        );
                                        if (changed == true) _load(reset: true);
                                      },
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(t['invoice_number']?.toString() ?? '-',
                                                    style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                                                Text('${t['cashier_name']} • ${t['created_at']}',
                                                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                                                if (returnedTotal > 0)
                                                  Padding(
                                                    padding: const EdgeInsets.only(top: 3),
                                                    child: Text(
                                                      'Retur: -Rp ${returnedTotal.toStringAsFixed(0)}',
                                                      style: const TextStyle(
                                                        fontSize: 11,
                                                        fontWeight: FontWeight.w700,
                                                        color: AppColors.error,
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.end,
                                            children: [
                                              Text(
                                                'Rp ${(t['grand_total'] as num).toStringAsFixed(0)}',
                                                style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.smartBlue),
                                              ),
                                              Container(
                                                margin: const EdgeInsets.only(top: 4),
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: col.withAlpha(32),
                                                  borderRadius: BorderRadius.circular(10),
                                                ),
                                                child: Text(
                                                  _statusLabel(displayStatus),
                                                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: col),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(String label, String? value) {
    final active = _statusFilter == value;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        setState(() => _statusFilter = value);
        _load(reset: true);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? AppColors.smartBlue : AppColors.cardSolid.withAlpha(200),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: active ? Colors.white : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}
