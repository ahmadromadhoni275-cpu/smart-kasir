import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../core/theme/tema.dart';
import '../models/transaction_models.dart';
import '../widgets/glass_card.dart';

class DialogKonfirmasiPembayaran extends StatefulWidget {
  final double grandTotal;
  final List<PaymentEntry> payments;

  const DialogKonfirmasiPembayaran({
    super.key,
    required this.grandTotal,
    required this.payments,
  });

  @override
  State<DialogKonfirmasiPembayaran> createState() => _DialogKonfirmasiPembayaranState();
}

class _DialogKonfirmasiPembayaranState extends State<DialogKonfirmasiPembayaran> {
  bool _verified = false;
  bool _printing = false;

  String _rp(double v) {
    final s = v.toStringAsFixed(0);
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      final idx = s.length - i;
      buf.write(s[i]);
      if (idx > 1 && idx % 3 == 1) buf.write('.');
    }
    return 'Rp $buf';
  }

  void _openFullScreenQr(PaymentEntry p) {
    if (p.qrisImageUrl == null) return;
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        p.label,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Nominal yang Harus Dibayar',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  _rp(p.amount),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: AppColors.smartBlue,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.grey.shade200, width: 1.5),
                  ),
                  child: InteractiveViewer(
                    minScale: 1.0,
                    maxScale: 2.5,
                    child: Image.network(
                      p.qrisImageUrl!,
                      height: 320,
                      width: double.infinity,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Silakan scan QRIS di atas dan masukkan nominal sesuai tagihan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _printQrPayment(PaymentEntry p) async {
    if (p.qrisImageUrl == null || _printing) return;
    setState(() => _printing = true);
    try {
      final img = await networkImage(p.qrisImageUrl!);
      final doc = pw.Document();
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.roll57,
          margin: const pw.EdgeInsets.all(8),
          build: (_) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Text(
                p.label,
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                'TAGIHAN: ${_rp(p.amount)}',
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12),
              ),
              pw.SizedBox(height: 8),
              pw.Center(child: pw.Image(img, width: 130, fit: pw.BoxFit.contain)),
              pw.SizedBox(height: 6),
              pw.Text(
                'Scan QRIS di atas untuk membayar',
                textAlign: pw.TextAlign.center,
                style: const pw.TextStyle(fontSize: 8),
              ),
            ],
          ),
        ),
      );
      await Printing.layoutPdf(
        name: 'QRIS_${p.amount.toStringAsFixed(0)}',
        onLayout: (_) async => doc.save(),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mencetak QRIS: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _printing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final nonCashList = widget.payments.where((p) => p.method != 'CASH').toList();

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Text(
        'Konfirmasi Penerimaan Non-Tunai',
        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
      ),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Pastikan dana pembayaran non-tunai di bawah ini benar-benar sudah diterima sebelum menyelesaikan transaksi:',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              ...nonCashList.map((p) => Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.glassBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          p.label,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _rp(p.amount),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: AppColors.smartBlue,
                          ),
                        ),
                        if (p.accountInfo != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            p.accountInfo!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                        ],
                        if (p.qrisImageUrl != null) ...[
                          const SizedBox(height: 12),
                          GestureDetector(
                            onTap: () => _openFullScreenQr(p),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Image.network(
                                p.qrisImageUrl!,
                                height: 250,
                                width: double.infinity,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38)),
                                  onPressed: () => _openFullScreenQr(p),
                                  icon: const Icon(Icons.fullscreen_rounded, size: 18),
                                  label: const Text('Perbesar'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38)),
                                  onPressed: _printing ? null : () => _printQrPayment(p),
                                  icon: const Icon(Icons.print_rounded, size: 18),
                                  label: Text(_printing ? 'Mencetak...' : 'Cetak QR'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  )),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _verified,
                activeColor: AppColors.primaryEmerald,
                onChanged: (v) => setState(() => _verified = v ?? false),
                title: const Text(
                  'Saya sudah memverifikasi pembayaran non-tunai telah masuk.',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
        SizedBox(
          width: 170,
          child: GradientButton(
            label: 'Konfirmasi & Bayar',
            height: 44,
            colors: _verified
                ? const [AppColors.primaryEmerald, AppColors.iceCyan]
                : [Colors.grey.shade400, Colors.grey.shade500],
            onPressed: _verified ? () => Navigator.pop(context, true) : null,
          ),
        ),
      ],
    );
  }
}
