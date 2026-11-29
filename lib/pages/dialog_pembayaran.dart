import 'package:flutter/material.dart';
import '../core/theme/tema.dart';
import '../models/payment_method_models.dart';
import '../models/transaction_models.dart';
import '../widgets/glass_card.dart';

class DialogPembayaran extends StatefulWidget {
  final double grandTotal;
  final List<PaymentMethodModel> availableMethods;

  const DialogPembayaran({
    super.key,
    required this.grandTotal,
    required this.availableMethods,
  });

  @override
  State<DialogPembayaran> createState() => _DialogPembayaranState();
}

class _DialogPembayaranState extends State<DialogPembayaran> {
  final List<PaymentEntry> _entries = [];
  final _amountCtrl = TextEditingController();
  final _refCtrl = TextEditingController();

  // null = CASH bawaan, non-null = metode non-tunai dari payment_methods
  PaymentMethodModel? _selectedNonCash;

  @override
  void initState() {
    super.initState();
    _amountCtrl.text = widget.grandTotal.toStringAsFixed(0);
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _refCtrl.dispose();
    super.dispose();
  }

  double get _totalAdded => _entries.fold(0.0, (s, e) => s + e.amount);
  double get _nonCashTotal =>
      _entries.where((e) => e.method != 'CASH').fold(0.0, (s, e) => s + e.amount);
  double get _remaining => (widget.grandTotal - _totalAdded).clamp(0.0, double.infinity);
  double get _change => (_totalAdded - widget.grandTotal).clamp(0.0, double.infinity);

  void _addPaymentLine() {
    final amount = double.tryParse(_amountCtrl.text.trim()) ?? 0;
    if (amount <= 0) return;

    final isCash = _selectedNonCash == null;
    if (!isCash && (_nonCashTotal + amount) > widget.grandTotal) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Total non-tunai tidak boleh melebihi tagihan (kembalian hanya dari tunai).'),
        ),
      );
      return;
    }

    setState(() {
      if (isCash) {
        _entries.add(PaymentEntry(
          method: 'CASH',
          label: 'Tunai (CASH)',
          amount: amount,
          confirmed: true,
        ));
      } else {
        final pm = _selectedNonCash!;
        _entries.add(PaymentEntry(
          method: pm.method,
          paymentMethodId: pm.paymentMethodId,
          label: '${pm.name} (${pm.method})',
          amount: amount,
          referenceNumber: _refCtrl.text.trim().isEmpty ? null : _refCtrl.text.trim(),
          qrisImageUrl: pm.qrisImageUrl,
          accountInfo: pm.accountNumber != null ? '${pm.accountNumber} a.n ${pm.accountName ?? '-'}' : null,
          confirmed: false,
        ));
      }
      _refCtrl.clear();
      _amountCtrl.text = _remaining > 0 ? _remaining.toStringAsFixed(0) : '';
    });
  }

  void _quickPayCash(double cashAmount) {
    setState(() {
      _entries
        ..clear()
        ..add(PaymentEntry(
          method: 'CASH',
          label: 'Tunai (CASH)',
          amount: cashAmount,
          confirmed: true,
        ));
      _amountCtrl.clear();
    });
  }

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
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final canProceed = _entries.isNotEmpty && _totalAdded >= widget.grandTotal;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Pembayaran', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
                  Text(_rp(widget.grandTotal), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.smartBlue)),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(
                    label: const Text('Tunai Pas'),
                    onPressed: () => _quickPayCash(widget.grandTotal),
                  ),
                  ActionChip(
                    label: const Text('Rp 50.000'),
                    onPressed: () => _quickPayCash(50000),
                  ),
                  ActionChip(
                    label: const Text('Rp 100.000'),
                    onPressed: () => _quickPayCash(100000),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<PaymentMethodModel?>(
                value: _selectedNonCash,
                decoration: const InputDecoration(labelText: 'Pilih Metode Pembayaran'),
                items: [
                  const DropdownMenuItem<PaymentMethodModel?>(
                    value: null,
                    child: Text('Tunai (CASH - Bawaan)'),
                  ),
                  ...widget.availableMethods.map(
                    (pm) => DropdownMenuItem<PaymentMethodModel?>(
                      value: pm,
                      child: Text('${pm.name} (${pm.method})'),
                    ),
                  ),
                ],
                onChanged: (v) {
                  setState(() {
                    _selectedNonCash = v;
                    if (_remaining > 0) _amountCtrl.text = _remaining.toStringAsFixed(0);
                  });
                },
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _amountCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Nominal (Rp)'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(minimumSize: const Size(96, 50)),
                    onPressed: _addPaymentLine,
                    child: const Text('Tambah'),
                  ),
                ],
              ),
              if (_selectedNonCash != null) ...[
                const SizedBox(height: 8),
                TextField(
                  controller: _refCtrl,
                  decoration: const InputDecoration(labelText: 'No. Referensi (Opsional)'),
                ),
              ],
              if (_entries.isNotEmpty) ...[
                const SizedBox(height: 14),
                const Text('Rincian Pembayaran:', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                const SizedBox(height: 6),
                ..._entries.asMap().entries.map((entry) {
                  final i = entry.key;
                  final e = entry.value;
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(e.label, style: const TextStyle(fontWeight: FontWeight.w700)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_rp(e.amount), style: const TextStyle(fontWeight: FontWeight.w800)),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.error),
                          onPressed: () {
                            setState(() {
                              _entries.removeAt(i);
                              _amountCtrl.text = _remaining.toStringAsFixed(0);
                            });
                          },
                        ),
                      ],
                    ),
                  );
                }),
              ],
              const Divider(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(_remaining > 0 ? 'Kurang Bayar' : 'Kembalian',
                      style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
                  Text(
                    _remaining > 0 ? _rp(_remaining) : _rp(_change),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: _remaining > 0 ? AppColors.error : AppColors.primaryEmerald,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              GradientButton(
                label: 'Lanjutkan Pembayaran',
                icon: Icons.arrow_forward_rounded,
                onPressed: canProceed ? () => Navigator.of(context).pop(_entries) : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
