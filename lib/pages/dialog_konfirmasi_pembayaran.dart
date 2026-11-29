import 'package:flutter/material.dart';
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
    final nonCashList = widget.payments.where((p) => p.method != 'CASH').toList();

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Text('Konfirmasi Penerimaan Non-Tunai',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
      content: SingleChildScrollView(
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
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.lightGray,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.label, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                      Text(_rp(p.amount),
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.smartBlue)),
                      if (p.accountInfo != null)
                        Text(p.accountInfo!, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      if (p.qrisImageUrl != null) ...[
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network(p.qrisImageUrl!, height: 150, fit: BoxFit.contain),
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
