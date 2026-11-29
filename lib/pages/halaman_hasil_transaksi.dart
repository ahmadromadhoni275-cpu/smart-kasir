import 'package:flutter/material.dart';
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
                      decoration: const BoxDecoration(
                        color: AppColors.successBackground,
                        shape: BoxShape.circle,
                      ),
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
                    if (t.tableName != null) _row('Meja', t.tableName!),
                    const Divider(height: 20),
                    ...t.items.map((i) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text('${i.productName} (${i.quantity}x ${_rp(i.price)})',
                                    style: const TextStyle(fontSize: 13)),
                              ),
                              Text(_rp(i.subtotal), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                            ],
                          ),
                        )),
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
                label: 'Cetak / Cetak Ulang Struk',
                icon: Icons.print_rounded,
                onPressed: () {
                  PopupNotifikasi.show(
                    context,
                    type: NotificationType.info,
                    title: 'Printer Struk 58/80 mm',
                    message: 'Transaksi sudah tersimpan aman. Integrasi printer Bluetooth/USB/WiFi/LAN disiapkan pada Modul Pengaturan Printer.',
                  );
                },
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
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
