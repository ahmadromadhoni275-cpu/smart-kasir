import 'package:flutter/material.dart';
import '../core/network/dio_client.dart';
import '../core/services/report_printer_service.dart';
import '../core/services/report_service.dart';
import '../core/services/settings_service.dart';
import '../core/theme/tema.dart';
import '../models/auth_models.dart';
import '../widgets/glass_card.dart';
import '../widgets/popup_notifikasi.dart';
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

  DateTime _from = DateTime.now();
  DateTime _to = DateTime.now();
  String _preset = 'today';

  final Map<String, dynamic> _cache = {};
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

  void _applyPreset(String preset) {
    final now = DateTime.now();
    DateTime start = now;
    DateTime end = now;

    if (preset == 'yesterday') {
      start = now.subtract(const Duration(days: 1));
      end = start;
    } else if (preset == '7d') {
      start = now.subtract(const Duration(days: 6));
    } else if (preset == '30d') {
      start = now.subtract(const Duration(days: 29));
    }

    setState(() {
      _preset = preset;
      _from = start;
      _to = end;
      _cache.clear();
    });
    _loadCurrentTab();
  }

  Future<void> _pickRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      initialDateRange: DateTimeRange(start: _from, end: _to),
    );
    if (picked != null && mounted) {
      setState(() {
        _preset = 'custom';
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

  Future<dynamic> _fetchFullReport() async {
    final res = await DioClient.instance.get(
      '/reports/full-print',
      queryParameters: {'date_from': _ymd(_from), 'date_to': _ymd(_to)},
    );
    return res.data?['data'];
  }

  Future<void> _openPrintOptions() async {
    final cfg = await SettingsService.loadPrinterConfig();
    final conn = (cfg['connection']?.toString() ?? 'USB_OTG').toUpperCase();
    final paper = cfg['paper_size']?.toString() ?? '58';
    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Cetak Laporan Penjualan Lengkap',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 4),
              Text(
                'Periode: ${_ymd(_from)} s/d ${_ymd(_to)}',
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 14),
              ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                tileColor: AppColors.lightGray,
                leading: const CircleAvatar(
                  backgroundColor: AppColors.smartBlue,
                  child: Icon(Icons.print_rounded, color: Colors.white),
                ),
                title: Text('Cetak ke Printer Aktif ($conn)', style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text('Otomatis mengikuti koneksi printer & kertas ${paper}mm', style: const TextStyle(fontSize: 12)),
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  _doPrint(asPdfA4: false);
                },
              ),
              const SizedBox(height: 10),
              ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                tileColor: AppColors.lightGray,
                leading: const CircleAvatar(
                  backgroundColor: AppColors.primaryEmerald,
                  child: Icon(Icons.picture_as_pdf_rounded, color: Colors.white),
                ),
                title: const Text('Cetak / Simpan PDF Lengkap (A4)', style: TextStyle(fontWeight: FontWeight.w800)),
                subtitle: const Text('Tabel lengkap penjualan, metode bayar, barang keluar & retur', style: TextStyle(fontSize: 12)),
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  _doPrint(asPdfA4: true);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _doPrint({required bool asPdfA4}) async {
    PopupNotifikasi.showLoading(
      context,
      title: 'Menyiapkan Laporan...',
      message: 'Mengambil rekap penjualan, barang keluar, retur, dan metode pembayaran.',
    );
    try {
      final report = await _fetchFullReport();
      if (!mounted) return;
      PopupNotifikasi.close(context);

      if (report == null) {
        throw Exception('Data laporan kosong.');
      }

      if (asPdfA4) {
        await ReportPrinterService.printPdfA4(report: report, store: widget.store);
      } else {
        final via = await ReportPrinterService.printAuto(
          context,
          report: report,
          store: widget.store,
        );
        if (!mounted) return;
        PopupNotifikasi.show(
          context,
          type: NotificationType.success,
          title: 'Laporan Dicetak',
          message: 'Laporan periode ${_ymd(_from)} s/d ${_ymd(_to)} berhasil dikirim ke $via.',
        );
      }
    } catch (e) {
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.error,
        title: 'Gagal Mencetak Laporan',
        message: e.toString().replaceFirst('Exception: ', ''),
      );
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
            tooltip: 'Cetak Laporan Lengkap',
            icon: const Icon(Icons.print_rounded, color: AppColors.smartBlue),
            onPressed: _openPrintOptions,
          ),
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
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Row(
                  children: [
                    _presetChip('today', 'Hari Ini'),
                    const SizedBox(width: 6),
                    _presetChip('yesterday', 'Kemarin'),
                    const SizedBox(width: 6),
                    _presetChip('7d', '7 Hari'),
                    const SizedBox(width: 6),
                    _presetChip('30d', '30 Hari'),
                    const SizedBox(width: 6),
                    ActionChip(
                      avatar: const Icon(Icons.calendar_today_rounded, size: 14, color: AppColors.smartBlue),
                      label: Text(
                        _ymd(_from) == _ymd(_to) ? _ymd(_from) : '${_ymd(_from)} s/d ${_ymd(_to)}',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                      onPressed: _pickRange,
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

  Widget _presetChip(String key, String label) {
    final active = _preset == key;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: active ? Colors.white : AppColors.textPrimary,
        ),
      ),
      selected: active,
      selectedColor: AppColors.smartBlue,
      onSelected: (_) => _applyPreset(key),
    );
  }

  Widget _buildTabBody(String key) {
    final d = _cache[key] ?? {};
    switch (key) {
      case 'sales':
        final debt = Map<String, dynamic>.from((d['debt_summary'] as Map?) ?? {});
        final newDebt = (debt['new_debt_amount'] as num?) ?? 0;
        final paidDebt = (debt['debt_paid_amount'] as num?) ?? 0;
        final activeRec = (debt['active_receivables'] as num?) ?? 0;
        final activeCust = (debt['active_debt_customers'] as num?) ?? 0;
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
            const SizedBox(height: 12),
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Ringkasan Kasbon & Piutang',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 8),
                  _row(
                    'Kasbon Baru (${debt['new_debt_count'] ?? 0}x)',
                    _rp(newDebt),
                    color: newDebt > 0 ? const Color(0xFFD97706) : null,
                  ),
                  _row(
                    'Pelunasan Kasbon (${debt['debt_paid_count'] ?? 0}x)',
                    '+${_rp(paidDebt)}',
                    color: paidDebt > 0 ? AppColors.primaryEmerald : null,
                  ),
                  const Divider(height: 16),
                  _row(
                    'Estimasi Uang Diterima',
                    _rp(d['cash_received_est'] as num?),
                    bold: true,
                    color: AppColors.primaryEmerald,
                  ),
                  _row(
                    'Total Piutang Aktif ($activeCust plg)',
                    _rp(activeRec),
                    bold: true,
                    color: activeRec > 0 ? AppColors.error : AppColors.textPrimary,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            GradientButton(
              label: 'Cetak Laporan Lengkap Periode Ini',
              icon: Icons.print_rounded,
              onPressed: _openPrintOptions,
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
        final debt = Map<String, dynamic>.from((d['debt_summary'] as Map?) ?? {});
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            GlassCard(
              child: Column(
                children: [
                  _row('Total Penerimaan Transaksi', _rp(d['grand_total'] as num?), bold: true, color: AppColors.smartBlue),
                  const Divider(height: 18),
                  if (items.isEmpty)
                    const Text('Belum ada data pembayaran')
                  else
                    ...items.map((p) => _row('${p['label']} (${p['tx_count']}x)', _rp(p['total_amount'] as num?))),
                ],
              ),
            ),
            const SizedBox(height: 12),
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Kasbon & Pelunasan Periode Ini',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 8),
                  _row('Pelunasan Kasbon (Tunai)', _rp(debt['debt_paid_cash'] as num?), color: AppColors.primaryEmerald),
                  _row('Pelunasan Kasbon (Non-Tunai)', _rp(debt['debt_paid_non_cash'] as num?), color: AppColors.smartBlue),
                  _row('Total Pelunasan Kasbon', _rp(debt['debt_paid_amount'] as num?), bold: true),
                  const Divider(height: 16),
                  _row('Penjualan Kasbon (Belum Dibayar)', _rp(debt['new_debt_amount'] as num?), color: const Color(0xFFD97706), bold: true),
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
