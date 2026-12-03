import 'package:flutter/material.dart';
import '../core/services/printer_service.dart';
import '../core/theme/tema.dart';
import '../models/auth_models.dart';
import '../models/transaction_models.dart';
import '../widgets/glass_card.dart';
import '../widgets/popup_notifikasi.dart';

class HalamanHasilTransaksi extends StatelessWidget {
  final StoreModel store;
  final TransactionDetailModel transaction;

  const HalamanHasilTransaksi({
    super.key,
    required this.store,
    required this.transaction,
  });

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

  Future<void> _printPhysical(BuildContext context) async {
    PopupNotifikasi.showLoading(context, title: 'Mencetak Struk...', message: 'Menghubungkan ke printer.');
    try {
      await PrinterService.printTransactionPhysical(store, transaction);
      if (!context.mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.success,
        title: 'Struk Tercetak',
        message: 'Struk fisik berhasil dikirim ke printer.',
      );
    } catch (e) {
      if (!context.mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.warning,
        title: 'Printer Gagal',
        message: 'Transaksi tetap tersimpan aman. Anda dapat mencetak ulang.\n\nDetail: ${e.toString().replaceFirst('Exception: ', '')}',
      );
    }
  }

  Future<void> _printPdf(BuildContext context) async {
    try {
      await PrinterService.printPdfReceipt(store, transaction);
    } catch (e) {
      if (!context.mounted) return;
      PopupNotifikasi.show(context, type: NotificationType.error, title: 'Gagal PDF', message: e.toString());
    }
  }

  void _showShareOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(14),
              child: Text('Bagikan Struk', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
            ),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf_rounded, color: AppColors.error),
              title: const Text('Bagikan sebagai File PDF'),
              onTap: () {
                Navigator.pop(ctx);
                PrinterService.shareReceiptPdf(store, transaction);
              },
            ),
            ListTile(
              leading: const Icon(Icons.chat_rounded, color: AppColors.primaryEmerald),
              title: const Text('Bagikan sebagai Teks (WhatsApp / Chat)'),
              onTap: () {
                Navigator.pop(ctx);
                PrinterService.shareReceiptText(store, transaction);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = transaction;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Struk Transaksi', style: TextStyle(fontWeight: FontWeight.w800))),
      body: CrystalBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              GlassCard(
                child: Column(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: const BoxDecoration(color: AppColors.successBackground, shape: BoxShape.circle),
                      child: const Icon(Icons.check_circle_rounded, color: AppColors.primaryEmerald, size: 38),
                    ),
                    const SizedBox(height: 10),
                    const Text('Transaksi Berhasil',
                        style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
                    Text(t.invoiceNumber,
                        style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.smartBlue)),
                    const Divider(height: 24),
                    Text(t.store['name']?.toString() ?? store.name,
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                    if (t.store['address'] != null)
                      Text(t.store['address'].toString(),
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    if (t.store['phone'] != null)
                      Text('Telp: ${t.store['phone']}',
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    const SizedBox(height: 10),
                    _row('Tanggal', t.createdAt),
                    _row('Kasir', t.cashierName),
                    if (t.tableName != null && t.tableName!.isNotEmpty) _row('Meja', t.tableName!),
                    const Divider(height: 20),
                    ...t.items.map((i) {
                      final tag = i.orderType != null ? ' • ${i.orderType == 'DINE_IN' ? 'Dine-In' : 'Takeaway'}' : '';
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text('${i.productName} (${i.quantity}x ${_rp(i.price)}$tag)',
                                  style: const TextStyle(fontSize: 13)),
                            ),
                            Text(_rp(i.subtotal), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                          ],
                        ),
                      );
                    }),
                    const Divider(height: 20),
                    _row('Subtotal', _rp(t.subtotal)),
                    if (t.discount > 0) _row('Diskon', '-${_rp(t.discount)}'),
                    if (t.tax > 0) _row('Pajak', _rp(t.tax)),
                    _row('Grand Total', _rp(t.grandTotal), bold: true),
                    const Divider(height: 18),
                    ...t.payments.map((p) => _row(p.paymentMethodName, _rp(p.amount))),
                    _row('Total Dibayar', _rp(t.totalPaid), bold: true),
                    _row('Kembalian', _rp(t.changeAmount), bold: true, color: AppColors.primaryEmerald),
                    if (t.store['receipt_footer'] != null &&
                        t.store['receipt_footer'].toString().isNotEmpty) ...[
                      const Divider(height: 20),
                      Text(
                        t.store['receipt_footer'].toString(),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: AppColors.textSecondary),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              GradientButton(
                label: 'Cetak Struk Fisik',
                icon: Icons.print_rounded,
                onPressed: () => _printPhysical(context),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      icon: const Icon(Icons.picture_as_pdf_rounded, color: AppColors.error),
                      label: const Text('Struk PDF'),
                      onPressed: () => _printPdf(context),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      icon: const Icon(Icons.share_rounded, color: AppColors.smartBlue),
                      label: const Text('Bagikan'),
                      onPressed: () => _showShareOptions(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Kembali ke Kasir (Transaksi Baru)'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
              color: color ?? AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
