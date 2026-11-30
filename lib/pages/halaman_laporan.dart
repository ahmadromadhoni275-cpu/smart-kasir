import 'package:flutter/material.dart';
import '../core/network/dio_client.dart';
import '../core/services/report_service.dart';
import '../core/theme/tema.dart';
import '../models/auth_models.dart';
import '../widgets/glass_card.dart';
import 'halaman_riwayat_shift.dart';

class HalamanLaporan extends StatefulWidget {
  final StoreModel store;
  const HalamanLaporan({super.key, required this.store});

  @override
  State<HalamanLaporan> createState() => _HalamanLaporanState();
}

class _HalamanLaporanState extends State<HalamanLaporan> with SingleTickerProviderStateMixin {
  final _service = ReportService();
  late final TabController _tabCtrl;

  DateTime _from = DateTime.now().subtract(const Duration(days: 29));
  DateTime _to = DateTime.now();

  final Map<String, Map<String, dynamic>> _cache = {};
  bool _loading = true;
  String? _error;

  static const _tabs = ['sales', 'products', 'profit', 'payments', 'returns'];

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: _tabs.length, vsync: this);
    _tabCtrl.addListener(() {
      if (!_tabCtrl.indexIsChanging) _loadCurrentTab();
    });
    _loadCurrentTab();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  String _ymd(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _pickRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      initialDateRange: DateTimeRange(start: _from, end: _to),
    );
    if (picked != null && mounted) {
      setState(() {
        _from = picked.start;
        _to = picked.end;
        _cache.clear();
      });
      _loadCurrentTab();
    }
  }

  Future<void> _loadCurrentTab({bool force = false}) async {
    final key = _tabs[_tabCtrl.index];
    if (!force && _cache.containsKey(key)) return;

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _service.getReport(key, dateFrom: _ymd(_from), dateTo: _ymd(_to));
      if (!mounted) return;
      setState(() {
        _cache[key] = data;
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

  String _rp(num? v) {
    final val = v ?? 0;
    final neg = val < 0;
    final s = val.abs().toStringAsFixed(0);
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      final idx = s.length - i;
      buf.write(s[i]);
      if (idx > 1 && idx % 3 == 1) buf.write('.');
    }
    return '${neg ? '-' : ''}Rp $buf';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Laporan Cabang', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: 'Laporan Shift',
            icon: const Icon(Icons.access_time_filled_rounded),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => HalamanRiwayatShift(store: widget.store)),
              );
            },
          ),
          IconButton(
            tooltip: 'Pilih Tanggal',
            icon: const Icon(Icons.date_range_rounded),
            onPressed: _pickRange,
          ),
        ],
        bottom: TabBar(
          controller: _tabCtrl,
          isScrollable: true,
          labelColor: AppColors.smartBlue,
          indicatorColor: AppColors.smartBlue,
          tabs: const [
            Tab(text: 'Penjualan'),
            Tab(text: 'Produk'),
            Tab(text: 'Keuntungan'),
            Tab(text: 'Pembayaran'),
            Tab(text: 'Retur'),
          ],
        ),
      ),
      body: CrystalBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today_rounded, size: 14, color: AppColors.textSecondary),
                    const SizedBox(width: 6),
                    Text(
                      'Periode: ${_ymd(_from)} s/d ${_ymd(_to)}',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator(color: AppColors.smartBlue))
                    : _error != null
                        ? Center(child: Text(_error!))
                        : RefreshIndicator(
                            onRefresh: () => _loadCurrentTab(force: true),
                            child: _buildTabBody(_tabs[_tabCtrl.index]),
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabBody(String key) {
    final d = _cache[key] ?? {};
    switch (key) {
      case 'sales':
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            GlassCard(
              child: Column(
                children: [
                  _row('Jumlah Transaksi', '${d['tx_count'] ?? 0}'),
                  _row('Penjualan Kotor', _rp(d['gross_sales'] as num?)),
                  _row('Total Diskon', _rp(d['total_discount'] as num?)),
                  _row('Total Pajak', _rp(d['total_tax'] as num?)),
                  _row('Total Retur', '-${_rp(d['total_refund'] as num?)}', color: AppColors.error),
                  const Divider(height: 20),
                  _row('Omzet Bersih', _rp(d['net_sales'] as num?), bold: true, color: AppColors.smartBlue),
                  _row('Rata-rata Transaksi', _rp(d['avg_transaction'] as num?)),
                ],
              ),
            ),
          ],
        );
      case 'products':
        final items = (d['items'] as List<dynamic>?) ?? [];
        if (items.isEmpty) return const Center(child: Text('Belum ada penjualan produk'));
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (_, i) {
            final it = items[i];
            return GlassCard(
              padding: const EdgeInsets.all(14),
              borderRadius: 16,
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: AppColors.smartBlue,
                    child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(it['product_name']?.toString() ?? '-', style: const TextStyle(fontWeight: FontWeight.w800)),
                        Text('${it['total_qty']} terjual • Laba: ${_rp(it['gross_profit'] as num?)}',
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                  Text(_rp(it['total_revenue'] as num?), style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.smartBlue)),
                ],
              ),
            );
          },
        );
      case 'profit':
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            GlassCard(
              child: Column(
                children: [
                  _row('Penjualan Kotor', _rp(d['gross_sales'] as num?)),
                  _row('Total Retur', '-${_rp(d['total_refund'] as num?)}', color: AppColors.error),
                  _row('Pendapatan Bersih', _rp(d['net_revenue'] as num?), bold: true),
                  const Divider(height: 20),
                  _row('HPP Kotor (Snapshot)', _rp(d['gross_hpp'] as num?)),
                  _row('Pengurangan HPP Retur', '-${_rp(d['returned_hpp'] as num?)}'),
                  _row('HPP Bersih', _rp(d['net_hpp'] as num?), bold: true),
                  const Divider(height: 20),
                  _row('Laba Kotor', _rp(d['gross_profit'] as num?), bold: true, color: AppColors.primaryEmerald),
                  _row('Margin Keuntungan', '${d['margin_percent'] ?? 0}%', bold: true, color: AppColors.primaryEmerald),
                ],
              ),
            ),
          ],
        );
      case 'payments':
        final items = (d['items'] as List<dynamic>?) ?? [];
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            GlassCard(
              child: Column(
                children: [
                  _row('Total Penerimaan', _rp(d['grand_total'] as num?), bold: true, color: AppColors.smartBlue),
                  const Divider(height: 18),
                  if (items.isEmpty)
                    const Text('Belum ada data pembayaran')
                  else
                    ...items.map((p) => _row('${p['label']} (${p['tx_count']}x)', _rp(p['total_amount'] as num?))),
                ],
              ),
            ),
          ],
        );
      default:
        final items = (d['items'] as List<dynamic>?) ?? [];
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            GlassCard(
              child: Column(
                children: [
                  _row('Jumlah Retur', '${d['return_count'] ?? 0}'),
                  _row('Total Nilai Refund', _rp(d['total_refund'] as num?), bold: true, color: AppColors.error),
                ],
              ),
            ),
            const SizedBox(height: 10),
            ...items.map((r) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: GlassCard(
                    padding: const EdgeInsets.all(12),
                    borderRadius: 14,
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${r['return_number']} (${r['invoice_number']})', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                              Text('${r['refund_method']} • ${r['reason']}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                            ],
                          ),
                        ),
                        Text('-${_rp(r['total_amount'] as num?)}',
                            style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.error)),
                      ],
                    ),
                  ),
                )),
          ],
        );
    }
  }

  Widget _row(String label, String value, {bool bold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
          Text(
            value,
            style: TextStyle(
              color: color ?? AppColors.textPrimary,
              fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
