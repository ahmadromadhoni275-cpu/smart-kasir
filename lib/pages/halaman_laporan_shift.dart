import 'package:flutter/material.dart';
import '../core/network/dio_client.dart';
import '../core/services/report_printer_service.dart';
import '../core/services/settings_service.dart';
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

  Future<void> _openPrintOptions(ShiftModel shift) async {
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
                'Cetak Laporan Shift',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 4),
              Text(
                '${shift.shiftName ?? 'Shift #${shift.shiftId}'} • Kasir: ${shift.cashierName}',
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
                  _doPrint(shift, asPdf: false);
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
                title: const Text('Cetak / Simpan PDF (A4)', style: TextStyle(fontWeight: FontWeight.w800)),
                subtitle: const Text('Format dokumen lengkap rekap kas & pembayaran shift', style: TextStyle(fontSize: 12)),
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  _doPrint(shift, asPdf: true);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _doPrint(ShiftModel shift, {required bool asPdf}) async {
    PopupNotifikasi.showLoading(
      context,
      title: 'Mencetak Laporan Shift...',
      message: 'Mengirim data rekap kas dan pembayaran ke printer.',
    );
    try {
      if (asPdf) {
        if (mounted) PopupNotifikasi.close(context);
        await ReportPrinterService.printShiftPdf(shift: shift, store: widget.store);
      } else {
        final via = await ReportPrinterService.printShiftAuto(
          context,
          shift: shift,
          store: widget.store,
        );
        if (!mounted) return;
        PopupNotifikasi.close(context);
        PopupNotifikasi.show(
          context,
          type: NotificationType.success,
          title: 'Laporan Shift Dicetak',
          message: 'Laporan berhasil dikirim ke $via.',
        );
      }
    } catch (e) {
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.error,
        title: 'Gagal Mencetak',
        message: e.toString().replaceFirst('Exception: ', ''),
      );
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
      appBar: AppBar(
        title: const Text('Laporan Shift', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          if (_report != null)
            IconButton(
              tooltip: 'Cetak Laporan Shift',
              icon: const Icon(Icons.print_rounded, color: AppColors.smartBlue),
              onPressed: () => _openPrintOptions(_report!),
            ),
        ],
      ),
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
    final debt = r.debtSummary;
    final newDebtCount = (debt?['new_debt_count'] as num?)?.toInt() ?? 0;
    final newDebtAmount = (debt?['new_debt_amount'] as num?)?.toDouble() ?? 0;
    final debtPaidCount = (debt?['debt_paid_count'] as num?)?.toInt() ?? 0;
    final debtPaidAmount = (debt?['debt_paid_amount'] as num?)?.toDouble() ?? 0;
    final debtPaidCash = (debt?['debt_paid_cash'] as num?)?.toDouble() ?? 0;
    final debtPaidNonCash = (debt?['debt_paid_non_cash'] as num?)?.toDouble() ?? 0;
    final hasDebtActivity = newDebtCount > 0 || debtPaidCount > 0;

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
        if (hasDebtActivity) ...[
          const SizedBox(height: 12),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ringkasan Kasbon Shift',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 8),
                _row(
                  'Kasbon Baru (${newDebtCount}x)',
                  _rp(newDebtAmount),
                  bold: true,
                  color: newDebtAmount > 0 ? const Color(0xFFD97706) : AppColors.textPrimary,
                ),
                _row(
                  'Pelunasan Kasbon (${debtPaidCount}x)',
                  _rp(debtPaidAmount),
                  bold: true,
                  color: debtPaidAmount > 0 ? AppColors.primaryEmerald : AppColors.textPrimary,
                ),
                if (debtPaidAmount > 0) ...[
                  const Divider(height: 16),
                  _row('• Bayar Tunai', _rp(debtPaidCash)),
                  _row('• Bayar Non-Tunai', _rp(debtPaidNonCash)),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        GradientButton(
          label: 'Cetak Laporan Shift',
          icon: Icons.print_rounded,
          onPressed: () => _openPrintOptions(r),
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
