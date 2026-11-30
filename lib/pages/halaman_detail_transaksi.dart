import 'package:flutter/material.dart';
import '../core/network/dio_client.dart';
import '../core/services/transaction_service.dart';
import '../core/theme/tema.dart';
import '../models/auth_models.dart';
import '../models/transaction_models.dart';
import '../widgets/glass_card.dart';
import '../widgets/popup_notifikasi.dart';
import 'halaman_hasil_transaksi.dart';
import 'halaman_retur.dart';

class HalamanDetailTransaksi extends StatefulWidget {
  final StoreModel store;
  final int transactionId;

  const HalamanDetailTransaksi({
    super.key,
    required this.store,
    required this.transactionId,
  });

  @override
  State<HalamanDetailTransaksi> createState() => _HalamanDetailTransaksiState();
}

class _HalamanDetailTransaksiState extends State<HalamanDetailTransaksi> {
  final _service = TransactionService();
  TransactionDetailModel? _tx;
  bool _loading = true;
  String? _error;
  bool _changed = false;

  bool get _canManage => widget.store.role == 'OWNER' || widget.store.role == 'MANAGER';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _service.getDetail(widget.transactionId);
      if (!mounted) return;
      setState(() {
        _tx = data;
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

  Future<void> _cancelTx() async {
    final reasonCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Batalkan Transaksi?'),
        content: TextField(
          controller: reasonCtrl,
          maxLines: 2,
          decoration: const InputDecoration(labelText: 'Alasan Pembatalan *'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Tutup')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () {
              if (reasonCtrl.text.trim().length < 3) return;
              Navigator.pop(ctx, true);
            },
            child: const Text('Batalkan'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    PopupNotifikasi.showLoading(context, title: 'Membatalkan Transaksi...');
    try {
      final updated = await _service.cancelTransaction(widget.transactionId, reasonCtrl.text);
      if (!mounted) return;
      PopupNotifikasi.close(context);
      setState(() {
        _tx = updated;
        _changed = true;
      });
      PopupNotifikasi.show(
        context,
        type: NotificationType.success,
        title: 'Transaksi Dibatalkan',
        message: 'Stok produk dan saldo kas telah disesuaikan kembali.',
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(context, type: NotificationType.error, title: 'Gagal', message: e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_changed);
      },
      child: Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(title: const Text('Detail Transaksi', style: TextStyle(fontWeight: FontWeight.w800))),
        body: CrystalBackground(
          child: SafeArea(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppColors.smartBlue))
                : _error != null
                    ? Center(child: Text(_error!))
                    : _buildBody(_tx!),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(TransactionDetailModel t) {
    final isCompleted = t.transactionStatus == 'COMPLETED';
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t.invoiceNumber, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.smartBlue)),
              Text('Status: ${t.transactionStatus} • Kasir: ${t.cashierName}',
                  style: const TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
              Text(t.createdAt, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              const Divider(height: 20),
              ...t.items.map((i) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(child: Text('${i.productName} (${i.quantity}x)')),
                        Text('Rp ${i.subtotal.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.w800)),
                      ],
                    ),
                  )),
              const Divider(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Grand Total', style: TextStyle(fontWeight: FontWeight.w800)),
                  Text('Rp ${t.grandTotal.toStringAsFixed(0)}',
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
                ],
              ),
              const SizedBox(height: 6),
              ...t.payments.map((p) => Text('${p.paymentMethodName}: Rp ${p.amount.toStringAsFixed(0)}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary))),
            ],
          ),
        ),
        const SizedBox(height: 12),
        GradientButton(
          label: 'Lihat / Cetak Ulang Struk',
          icon: Icons.receipt_long_rounded,
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => HalamanHasilTransaksi(store: widget.store, transaction: t)),
            );
          },
        ),
        if (_canManage && isCompleted) ...[
          const SizedBox(height: 10),
          GradientButton(
            label: 'Proses Retur Sebagian / Penuh',
            icon: Icons.assignment_return_rounded,
            colors: const [AppColors.warning, Color(0xFFFF7043)],
            onPressed: () async {
              final ok = await Navigator.of(context).push<bool>(
                MaterialPageRoute(builder: (_) => HalamanRetur(store: widget.store, transaction: t)),
              );
              if (ok == true) {
                _changed = true;
                _load();
              }
            },
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              foregroundColor: AppColors.error,
              side: const BorderSide(color: AppColors.error),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            icon: const Icon(Icons.cancel_outlined),
            label: const Text('Batalkan Transaksi'),
            onPressed: _cancelTx,
          ),
        ],
      ],
    );
  }
}
