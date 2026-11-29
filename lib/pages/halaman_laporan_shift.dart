import 'package:flutter/material.dart';
import '../core/network/dio_client.dart';
import '../core/services/shift_service.dart';
import '../core/theme/tema.dart';
import '../models/auth_models.dart';
import '../models/shift_models.dart';
import '../widgets/glass_card.dart';
import '../widgets/popup_notifikasi.dart';

class HalamanLaporanShift extends StatefulWidget {
  final StoreModel store;
  final int shiftId;
  final ShiftModel? initialReport;

  const HalamanLaporanShift({
    super.key,
    required this.store,
    required this.shiftId,
    this.initialReport,
  });

  @override
  State<HalamanLaporanShift> createState() => _HalamanLaporanShiftState();
}

class _HalamanLaporanShiftState extends State<HalamanLaporanShift> {
  final _service = ShiftService();
  ShiftModel? _report;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.initialReport != null) {
      _report = widget.initialReport;
      _loading = false;
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _service.getShiftReport(widget.shiftId);
      if (!mounted) return;
      setState(() {
        _report = data;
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

  String _rp(double value) {
    final neg = value < 0;
    final s = value.abs().toStringAsFixed(0);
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
      appBar: AppBar(title: const Text('Laporan Shift', style: TextStyle(fontWeight: FontWeight.w800))),
      body: CrystalBackground(
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: AppColors.smartBlue))
              : _error != null
                  ? Center(child: Text(_error!))
                  : _buildBody(_report!),
        ),
      ),
    );
  }

  Widget _buildBody(ShiftModel r) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(r.shiftName ?? 'Shift #${r.shiftId}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
              Text('Kasir: ${r.cashierName} • Status: ${r.status}',
                  style: const TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              _row('Dibuka', r.openedAt),
              _row('Ditutup', r.closedAt ?? '-'),
              _row('Jumlah Transaksi', '${r.transactionCount}'),
              const Divider(height: 22),
              _row('Modal Awal', _rp(r.openingCash)),
              _row('Kas Masuk', _rp(r.totalCashIn)),
              _row('Kas Keluar', _rp(r.totalCashOut)),
              _row('Penjualan Tunai Bersih', _rp(r.netCashSales)),
              _row('Kas Seharusnya', _rp(r.expectedCash), bold: true),
              if (r.status == 'CLOSED') ...[
                _row('Kas Fisik', _rp(r.actualCash), bold: true),
                _row(
                  'Selisih',
                  '${r.difference >= 0 ? '+' : ''}${_rp(r.difference)}',
                  bold: true,
                  color: r.difference < 0 ? AppColors.error : AppColors.primaryEmerald,
                ),
              ],
            ],
          ),
        ),
        if (r.paymentBreakdown.isNotEmpty) ...[
          const SizedBox(height: 12),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Ringkasan Pembayaran',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                const SizedBox(height: 8),
                ...r.paymentBreakdown.map((p) => _row('${p.method} (${p.txCount}x)', _rp(p.totalAmount))),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        GradientButton(
          label: 'Cetak Laporan Shift',
          icon: Icons.print_rounded,
          onPressed: () {
            PopupNotifikasi.show(
              context,
              type: NotificationType.info,
              title: 'Cetak Laporan Shift',
              message: 'Koneksi printer 58/80 mm akan dihubungkan pada tahap Modul Struk & Printer.',
            );
          },
        ),
      ],
    );
  }

  Widget _row(String label, String value, {bool bold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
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
