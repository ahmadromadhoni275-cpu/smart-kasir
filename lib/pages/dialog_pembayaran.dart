import 'package:flutter/material.dart';
import '../core/theme/tema.dart';
import '../models/customer_models.dart';
import '../models/payment_method_models.dart';
import '../models/transaction_models.dart';
import '../widgets/glass_card.dart';

class PaymentDialogResult {
  final List<PaymentEntry> payments;
  final bool allowDebt;
  final double settleDebtAmount;
  final double newDebtAmount;

  const PaymentDialogResult({
    required this.payments,
    this.allowDebt = false,
    this.settleDebtAmount = 0,
    this.newDebtAmount = 0,
  });
}

class DialogPembayaran extends StatefulWidget {
  final double grandTotal;
  final List<PaymentMethodModel> availableMethods;
  final CustomerModel? customer;

  const DialogPembayaran({
    super.key,
    required this.grandTotal,
    required this.availableMethods,
    this.customer,
  });

  @override
  State<DialogPembayaran> createState() => _DialogPembayaranState();
}

class _DialogPembayaranState extends State<DialogPembayaran> {
  final List<PaymentEntry> _entries = [];
  final _amountCtrl = TextEditingController();
  final _refCtrl = TextEditingController();
  final _settleCtrl = TextEditingController();

  // null = CASH bawaan, non-null = metode non-tunai dari payment_methods
  PaymentMethodModel? _selectedNonCash;

  bool _allowDebt = false;
  bool _payOldDebt = false;

  @override
  void initState() {
    super.initState();
    _amountCtrl.text = widget.grandTotal.toStringAsFixed(0);
    if (widget.customer != null && widget.customer!.totalDebt > 0) {
      _settleCtrl.text = widget.customer!.totalDebt.toStringAsFixed(0);
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _refCtrl.dispose();
    _settleCtrl.dispose();
    super.dispose();
  }

  double get _oldDebtMax => widget.customer?.totalDebt ?? 0;

  double get _settleDebtAmount {
    if (!_payOldDebt || _oldDebtMax <= 0) return 0;
    final v = double.tryParse(_settleCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    return v.clamp(0.0, _oldDebtMax);
  }

  double get _totalDue => widget.grandTotal + _settleDebtAmount;

  double get _draftAmount => double.tryParse(_amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
  double get _totalAdded => _entries.fold(0.0, (s, e) => s + e.amount);
  double get _nonCashAdded =>
      _entries.where((e) => e.method != 'CASH').fold(0.0, (s, e) => s + e.amount);

  /// Total pembayaran efektif (gabungan rincian + nominal yang sedang diketik)
  double get _effectivePaid => _totalAdded + (_draftAmount > 0 ? _draftAmount : 0);
  double get _effectiveNonCash =>
      _nonCashAdded + (_selectedNonCash != null && _draftAmount > 0 ? _draftAmount : 0);

  bool get _nonCashExceedsTotal => _effectiveNonCash > _totalDue;
  double get _remaining => (_totalDue - _effectivePaid).clamp(0.0, double.infinity);
  double get _change => (_effectivePaid - _totalDue).clamp(0.0, double.infinity);

  PaymentEntry _buildCurrentEntry(double amount) {
    if (_selectedNonCash == null) {
      return PaymentEntry(
        method: 'CASH',
        label: 'Tunai (CASH)',
        amount: amount,
        confirmed: true,
      );
    }
    final pm = _selectedNonCash!;
    return PaymentEntry(
      method: pm.method,
      paymentMethodId: pm.paymentMethodId,
      label: '${pm.name} (${pm.method})',
      amount: amount,
      referenceNumber: _refCtrl.text.trim().isEmpty ? null : _refCtrl.text.trim(),
      qrisImageUrl: pm.qrisImageUrl,
      accountInfo: pm.accountNumber != null ? '${pm.accountNumber} a.n ${pm.accountName ?? '-'}' : null,
      confirmed: false,
    );
  }

  void _addPaymentLine() {
    final amount = _draftAmount;
    if (amount <= 0) return;

    if (_selectedNonCash != null && (_nonCashAdded + amount) > _totalDue) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Total non-tunai tidak boleh melebihi tagihan (kembalian hanya dari tunai).'),
        ),
      );
      return;
    }

    setState(() {
      _entries.add(_buildCurrentEntry(amount));
      _refCtrl.clear();
      final sisa = (_totalDue - _totalAdded).clamp(0.0, double.infinity);
      _amountCtrl.text = sisa > 0 ? sisa.toStringAsFixed(0) : '';
    });
  }

  void _quickPayCash(double cashAmount) {
    setState(() {
      _allowDebt = false;
      _selectedNonCash = null;
      _entries.clear();
      _refCtrl.clear();
      _amountCtrl.text = cashAmount.toStringAsFixed(0);
    });
  }

  void _quickFullKasbon() {
    setState(() {
      _payOldDebt = false;
      _allowDebt = true;
      _selectedNonCash = null;
      _entries.clear();
      _refCtrl.clear();
      _amountCtrl.text = '0';
    });
  }

  void _submitPayment() {
    if (_nonCashExceedsTotal) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Total non-tunai tidak boleh melebihi tagihan.'),
        ),
      );
      return;
    }

    final resultEntries = List<PaymentEntry>.from(_entries);
    if (_draftAmount > 0) {
      resultEntries.add(_buildCurrentEntry(_draftAmount));
    }

    final total = resultEntries.fold(0.0, (s, e) => s + e.amount);

    if (!_allowDebt) {
      if (resultEntries.isEmpty || total < _totalDue) return;
      Navigator.of(context).pop(
        PaymentDialogResult(
          payments: resultEntries,
          allowDebt: false,
          settleDebtAmount: _settleDebtAmount,
          newDebtAmount: 0,
        ),
      );
    } else {
      if (widget.customer == null) return;
      final newDebt = (widget.grandTotal - total).clamp(0.0, double.infinity);
      Navigator.of(context).pop(
        PaymentDialogResult(
          payments: resultEntries,
          allowDebt: newDebt > 0,
          settleDebtAmount: 0,
          newDebtAmount: newDebt,
        ),
      );
    }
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
    final hasCustomer = widget.customer != null;
    final hasOldDebt = _oldDebtMax > 0;

    final bool canProceed;
    if (_nonCashExceedsTotal) {
      canProceed = false;
    } else if (_allowDebt) {
      canProceed = hasCustomer;
    } else {
      canProceed = _effectivePaid >= _totalDue && _effectivePaid > 0;
    }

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
                  const Text(
                    'Pembayaran',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
                  ),
                  Text(
                    _rp(_totalDue),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.smartBlue),
                  ),
                ],
              ),
              if (hasCustomer) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.smartBlue.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.smartBlue.withOpacity(0.2)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.person_rounded, size: 17, color: AppColors.smartBlue),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              widget.customer!.name,
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                            ),
                          ),
                          if (hasOldDebt)
                            Text(
                              'Bon Lama: ${_rp(_oldDebtMax)}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.error,
                              ),
                            ),
                        ],
                      ),
                      if (hasOldDebt) ...[
                        const SizedBox(height: 4),
                        SwitchListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'Sekalian Bayar Bon Lama',
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                          ),
                          value: _payOldDebt,
                          activeColor: AppColors.primaryEmerald,
                          onChanged: (v) {
                            setState(() {
                              _payOldDebt = v;
                              if (v) {
                                _allowDebt = false;
                                if (_settleCtrl.text.trim().isEmpty) {
                                  _settleCtrl.text = _oldDebtMax.toStringAsFixed(0);
                                }
                              }
                              final sisa = (_totalDue - _totalAdded).clamp(0.0, double.infinity);
                              _amountCtrl.text = sisa > 0 ? sisa.toStringAsFixed(0) : '';
                            });
                          },
                        ),
                        if (_payOldDebt) ...[
                          TextField(
                            controller: _settleCtrl,
                            keyboardType: TextInputType.number,
                            onChanged: (_) {
                              setState(() {
                                final sisa = (_totalDue - _totalAdded).clamp(0.0, double.infinity);
                                _amountCtrl.text = sisa > 0 ? sisa.toStringAsFixed(0) : '';
                              });
                            },
                            decoration: InputDecoration(
                              isDense: true,
                              labelText: 'Nominal Bayar Bon Lama (Maks ${_rp(_oldDebtMax)})',
                              prefixIcon: const Icon(Icons.account_balance_wallet_outlined, size: 18),
                            ),
                          ),
                          const SizedBox(height: 4),
                        ],
                      ],
                      SwitchListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Catat Sisa sebagai Kasbon',
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                        ),
                        subtitle: const Text(
                          'Aktifkan jika pelanggan kurang bayar atau bon penuh',
                          style: TextStyle(fontSize: 11),
                        ),
                        value: _allowDebt,
                        activeColor: AppColors.warning,
                        onChanged: (v) {
                          setState(() {
                            _allowDebt = v;
                            if (v) {
                              _payOldDebt = false;
                            } else {
                              final sisa = (_totalDue - _totalAdded).clamp(0.0, double.infinity);
                              _amountCtrl.text = sisa > 0 ? sisa.toStringAsFixed(0) : '';
                            }
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(
                    label: const Text('Tunai Pas'),
                    onPressed: () => _quickPayCash(_totalDue),
                  ),
                  ActionChip(
                    label: const Text('Rp 50.000'),
                    onPressed: () => _quickPayCash(50000),
                  ),
                  ActionChip(
                    label: const Text('Rp 100.000'),
                    onPressed: () => _quickPayCash(100000),
                  ),
                  if (hasCustomer)
                    ActionChip(
                      avatar: const Icon(Icons.receipt_long_rounded, size: 16, color: AppColors.warning),
                      label: const Text('Full Kasbon (Rp 0)'),
                      onPressed: _quickFullKasbon,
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
                    final sisa = (_totalDue - _totalAdded).clamp(0.0, double.infinity);
                    if (!_allowDebt && sisa > 0) {
                      // Selalu tampilkan nominal tagihan di kolom saat pilih QRIS/Transfer/Tunai
                      if (v != null || _amountCtrl.text.trim().isEmpty || _entries.isEmpty) {
                        _amountCtrl.text = sisa.toStringAsFixed(0);
                      }
                    }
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
                      onChanged: (_) => setState(() {}),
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
              if (_nonCashExceedsTotal)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text(
                    'Total pembayaran non-tunai tidak boleh melebihi total tagihan.',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.error),
                  ),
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
                              final sisa = (_totalDue - _totalAdded).clamp(0.0, double.infinity);
                              _amountCtrl.text = (!_allowDebt && sisa > 0) ? sisa.toStringAsFixed(0) : '';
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
                  Text(
                    _remaining > 0
                        ? (_allowDebt ? 'Dicatat ke Kasbon' : 'Kurang Bayar')
                        : 'Kembalian',
                    style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textSecondary),
                  ),
                  Text(
                    _remaining > 0 ? _rp(_remaining) : _rp(_change),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: _remaining > 0
                          ? (_allowDebt ? AppColors.warning : AppColors.error)
                          : AppColors.primaryEmerald,
                    ),
                  ),
                ],
              ),
              if (!hasCustomer && _remaining > 0)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text(
                    'Tip: Pilih pelanggan di layar Kasir dulu jika ingin mencatat kurang bayar sebagai Kasbon.',
                    style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                ),
              const SizedBox(height: 16),
              GradientButton(
                label: _allowDebt && _remaining > 0
                    ? 'Simpan Transaksi & Kasbon'
                    : 'Lanjutkan Pembayaran',
                icon: Icons.arrow_forward_rounded,
                onPressed: canProceed ? _submitPayment : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
