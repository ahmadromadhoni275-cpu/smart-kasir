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
  Map<String, dynamic> _rawDetail = {};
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
      Map<String, dynamic> raw = {};
      try {
        final rawRes = await DioClient.instance.get('/transactions/${widget.transactionId}');
        if (rawRes.data is Map && rawRes.data['data'] is Map) {
          raw = Map<String, dynamic>.from(rawRes.data['data'] as Map);
        }
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        _tx = data;
        _rawDetail = raw;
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

  String _rp(num value) {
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
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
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
      _load();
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
    final returnedTotal = (_rawDetail['returned_total'] as num?)?.toDouble() ?? 0.0;
    final netTotal = (_rawDetail['net_total'] as num?)?.toDouble() ?? (t.grandTotal - returnedTotal);
    final List<dynamic> returnsList = (_rawDetail['returns'] is List) ? (_rawDetail['returns'] as List) : [];
    final List<dynamic> rawItems = (_rawDetail['items'] is List) ? (_rawDetail['items'] as List) : [];

    final displayStatus = _rawDetail['display_status']?.toString() ??
        ((t.transactionStatus == 'COMPLETED' && returnedTotal > 0) ? 'PARTIAL_REFUND' : t.transactionStatus);

    String statusLabel = displayStatus;
    Color statusColor = AppColors.primaryEmerald;
    if (displayStatus == 'PARTIAL_REFUND') {
      statusLabel = 'RETUR SEBAGIAN';
      statusColor = AppColors.warning;
    } else if (displayStatus == 'REFUNDED') {
      statusLabel = 'DIRETUR PENUH';
      statusColor = AppColors.warning;
    } else if (displayStatus == 'CANCELED') {
      statusLabel = 'DIBATALKAN';
      statusColor = AppColors.error;
    } else if (displayStatus == 'COMPLETED') {
      statusLabel = 'SELESAI';
      statusColor = AppColors.primaryEmerald;
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      t.invoiceNumber,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.smartBlue),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withAlpha(32),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: statusColor),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text('Kasir: ${t.cashierName}',
                  style: const TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
              Text(t.createdAt, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              const Divider(height: 20),
              ...List.generate(t.items.length, (idx) {
                final i = t.items[idx];
                int returnedQty = 0;
                if (idx < rawItems.length && rawItems[idx] is Map) {
                  returnedQty = (rawItems[idx]['returned_qty'] as num?)?.toInt() ?? 0;
                }
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${i.productName} (${i.quantity}x)',
                                style: const TextStyle(fontWeight: FontWeight.w600)),
                            if (returnedQty > 0)
                              Container(
                                margin: const EdgeInsets.only(top: 3),
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.error.withAlpha(24),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'Diretur ${returnedQty}x',
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.error,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Text(_rp(i.subtotal), style: const TextStyle(fontWeight: FontWeight.w800)),
                    ],
                  ),
                );
              }),
              const Divider(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Grand Total', style: TextStyle(fontWeight: FontWeight.w800)),
                  Text(_rp(t.grandTotal),
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
                ],
              ),
              if (returnedTotal > 0) ...[
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total Retur / Refund', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.error)),
                    Text('-${_rp(returnedTotal)}',
                        style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.error)),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total Bersih', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.smartBlue)),
                    Text(_rp(netTotal < 0 ? 0 : netTotal),
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: AppColors.smartBlue)),
                  ],
                ),
              ],
              const SizedBox(height: 8),
              ...t.payments.map((p) => Text('${p.paymentMethodName}: ${_rp(p.amount)}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary))),
            ],
          ),
        ),
        if (returnsList.isNotEmpty) ...[
          const SizedBox(height: 12),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.assignment_return_rounded, size: 18, color: AppColors.error),
                    SizedBox(width: 6),
                    Text(
                      'Rincian Retur Transaksi',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                    ),
                  ],
                ),
                const Divider(height: 18),
                ...returnsList.map((r) {
                  final List<dynamic> rItems = (r['items'] is List) ? (r['items'] as List) : [];
                  final reason = (r['reason']?.toString() ?? '').trim();
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.error.withAlpha(14),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.error.withAlpha(45)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              r['return_number']?.toString() ?? '-',
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                            ),
                            Text(
                              '-${_rp((r['total_amount'] as num?) ?? 0)}',
                              style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.error, fontSize: 13),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${r['refund_method'] ?? '-'} • ${r['created_at'] ?? ''}',
                          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                        ),
                        if (reason.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Text('Alasan: $reason',
                                style: const TextStyle(fontSize: 11.5, color: AppColors.textPrimary)),
                          ),
                        if (rItems.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          ...rItems.map((ri) => Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      '• ${ri['product_name'] ?? '-'} (${ri['quantity'] ?? 0}x)',
                                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                  Text(
                                    '-${_rp((ri['amount'] as num?) ?? 0)}',
                                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.error),
                                  ),
                                ],
                              )),
                        ],
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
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
          if (returnedTotal <= 0) ...[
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
      ],
    );
  }
}
