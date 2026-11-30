import 'package:flutter/material.dart';
import '../core/network/dio_client.dart';
import '../core/services/return_service.dart';
import '../core/theme/tema.dart';
import '../models/auth_models.dart';
import '../models/transaction_models.dart';
import '../widgets/glass_card.dart';
import '../widgets/popup_notifikasi.dart';

class HalamanRetur extends StatefulWidget {
  final StoreModel store;
  final TransactionDetailModel transaction;

  const HalamanRetur({
    super.key,
    required this.store,
    required this.transaction,
  });

  @override
  State<HalamanRetur> createState() => _HalamanReturState();
}

class _HalamanReturState extends State<HalamanRetur> {
  final _service = ReturnService();
  final _reasonCtrl = TextEditingController();
  final Map<int, int> _qtyMap = {};
  String _refundMethod = 'CASH';

  @override
  void initState() {
    super.initState();
    for (final item in widget.transaction.items) {
      _qtyMap[item.transactionItemId] = 0;
    }
  }

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  double get _estimatedRefund {
    double total = 0;
    for (final item in widget.transaction.items) {
      final q = _qtyMap[item.transactionItemId] ?? 0;
      if (q > 0 && item.quantity > 0) {
        total += (item.subtotal / item.quantity) * q;
      }
    }
    return total;
  }

  Future<void> _submit() async {
    final selectedItems = _qtyMap.entries
        .where((e) => e.value > 0)
        .map((e) => {'transaction_item_id': e.key, 'quantity': e.value})
        .toList();

    if (selectedItems.isEmpty) {
      PopupNotifikasi.show(
        context,
        type: NotificationType.warning,
        title: 'Pilih Item Retur',
        message: 'Tambahkan minimal 1 jumlah item yang akan diretur.',
      );
      return;
    }
    if (_reasonCtrl.text.trim().length < 3) {
      PopupNotifikasi.show(
        context,
        type: NotificationType.warning,
        title: 'Alasan Wajib Diisi',
        message: 'Masukkan alasan retur minimal 3 karakter.',
      );
      return;
    }

    PopupNotifikasi.showLoading(context, title: 'Memproses Retur...');
    try {
      await _service.createReturn(
        transactionId: widget.transaction.transactionId,
        refundMethod: _refundMethod,
        reason: _reasonCtrl.text,
        items: selectedItems,
      );
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.success,
        title: 'Retur Berhasil',
        message: 'Detail retur, stok barang, dan refund telah tercatat.',
        onConfirm: () => Navigator.of(context).pop(true),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(context, type: NotificationType.error, title: 'Retur Gagal', message: e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Proses Retur', style: TextStyle(fontWeight: FontWeight.w800))),
      body: CrystalBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Invoice: ${widget.transaction.invoiceNumber}',
                        style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.smartBlue)),
                    const SizedBox(height: 12),
                    ...widget.transaction.items.map((item) {
                      final q = _qtyMap[item.transactionItemId] ?? 0;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(item.productName, style: const TextStyle(fontWeight: FontWeight.w800)),
                                  Text('Dibeli: ${item.quantity} • Rp ${item.price.toStringAsFixed(0)}',
                                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline, color: AppColors.error),
                              onPressed: q > 0 ? () => setState(() => _qtyMap[item.transactionItemId] = q - 1) : null,
                            ),
                            Text('$q', style: const TextStyle(fontWeight: FontWeight.w900)),
                            IconButton(
                              icon: const Icon(Icons.add_circle_outline, color: AppColors.primaryEmerald),
                              onPressed: q < item.quantity
                                  ? () => setState(() => _qtyMap[item.transactionItemId] = q + 1)
                                  : null,
                            ),
                          ],
                        ),
                      );
                    }),
                    const Divider(height: 22),
                    DropdownButtonFormField<String>(
                      value: _refundMethod,
                      decoration: const InputDecoration(labelText: 'Metode Refund'),
                      items: const [
                        DropdownMenuItem(value: 'CASH', child: Text('Tunai (Potong Kas Shift)')),
                        DropdownMenuItem(value: 'TRANSFER', child: Text('Transfer Bank')),
                        DropdownMenuItem(value: 'QRIS', child: Text('QRIS')),
                        DropdownMenuItem(value: 'EWALLET', child: Text('E-Wallet')),
                      ],
                      onChanged: (v) => setState(() => _refundMethod = v ?? 'CASH'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _reasonCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'Alasan Retur *'),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Estimasi Nilai Refund', style: TextStyle(fontWeight: FontWeight.w700)),
                        Text(
                          'Rp ${_estimatedRefund.toStringAsFixed(0)}',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.error),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    GradientButton(
                      label: 'Simpan Retur',
                      icon: Icons.check_rounded,
                      onPressed: _submit,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
