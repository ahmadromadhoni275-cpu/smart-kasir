import 'package:flutter/material.dart';
import '../core/network/dio_client.dart';
import '../core/services/payment_method_service.dart';
import '../core/theme/tema.dart';
import '../models/auth_models.dart';
import '../models/payment_method_models.dart';
import '../widgets/glass_card.dart';
import '../widgets/popup_notifikasi.dart';
import 'halaman_edit_metode_pembayaran.dart';
import 'halaman_tambah_metode_pembayaran.dart';

class HalamanMetodePembayaran extends StatefulWidget {
  final StoreModel store;
  const HalamanMetodePembayaran({super.key, required this.store});

  @override
  State<HalamanMetodePembayaran> createState() => _HalamanMetodePembayaranState();
}

class _HalamanMetodePembayaranState extends State<HalamanMetodePembayaran> {
  final _service = PaymentMethodService();
  List<PaymentMethodModel> _items = [];
  bool _loading = true;
  String? _error;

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
      final list = await _service.getPaymentMethods();
      if (!mounted) return;
      setState(() {
        _items = list;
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

  Future<void> _toggleStatus(PaymentMethodModel item, bool newVal) async {
    final targetStatus = newVal ? 'ACTIVE' : 'INACTIVE';
    PopupNotifikasi.showLoading(context, title: 'Memperbarui Status...');
    try {
      await _service.toggleStatus(item.paymentMethodId, targetStatus);
      if (!mounted) return;
      PopupNotifikasi.close(context);
      _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(context, type: NotificationType.error, title: 'Gagal', message: e.message);
    }
  }

  Future<void> _delete(PaymentMethodModel item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Metode Pembayaran?'),
        content: Text('Metode "${item.name}" (${item.method}) akan dinonaktifkan dari cabang ini.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    PopupNotifikasi.showLoading(context, title: 'Menghapus Metode...');
    try {
      await _service.delete(item.paymentMethodId);
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.success,
        title: 'Berhasil Dihapus',
        message: 'Metode pembayaran berhasil dihapus.',
      );
      _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(context, type: NotificationType.error, title: 'Gagal', message: e.message);
    }
  }

  IconData _iconFor(String method) {
    switch (method) {
      case 'QRIS':
        return Icons.qr_code_2_rounded;
      case 'EWALLET':
        return Icons.account_balance_wallet_rounded;
      default:
        return Icons.account_balance_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Metode Pembayaran', style: TextStyle(fontWeight: FontWeight.w800))),
      floatingActionButton: _canManage
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.smartBlue,
              foregroundColor: AppColors.textOnPrimary,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Metode'),
              onPressed: () async {
                final ok = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(builder: (_) => HalamanTambahMetodePembayaran(store: widget.store)),
                );
                if (ok == true) _load();
              },
            )
          : null,
      body: CrystalBackground(
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: AppColors.smartBlue))
              : _error != null
                  ? Center(child: Text(_error!))
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
                        children: [
                          // Metode CASH bawaan sistem
                          GlassCard(
                            padding: const EdgeInsets.all(14),
                            borderRadius: 18,
                            child: Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: AppColors.successBackground,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(Icons.payments_rounded, color: AppColors.primaryEmerald),
                                ),
                                const SizedBox(width: 12),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Tunai (CASH)',
                                          style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                                      Text('Metode bawaan sistem • Selalu aktif',
                                          style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppColors.successBackground,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Text(
                                    'BAWAAN',
                                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: AppColors.primaryEmerald),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          if (_items.isEmpty)
                            const Padding(
                              padding: EdgeInsets.only(top: 32),
                              child: Center(
                                child: Text(
                                  'Belum ada metode non-tunai (QRIS / Transfer / E-Wallet)',
                                  style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                                ),
                              ),
                            )
                          else
                            ..._items.map((item) => Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: GlassCard(
                                    padding: const EdgeInsets.all(14),
                                    borderRadius: 18,
                                    child: Column(
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              width: 44,
                                              height: 44,
                                              decoration: BoxDecoration(
                                                color: AppColors.lightGray,
                                                borderRadius: BorderRadius.circular(12),
                                              ),
                                              child: Icon(_iconFor(item.method), color: AppColors.smartBlue),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    '${item.name} (${item.method})',
                                                    style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                                                  ),
                                                  if (item.accountNumber != null && item.accountNumber!.isNotEmpty)
                                                    Text(
                                                      '${item.accountNumber} • a.n ${item.accountName ?? '-'}',
                                                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                                    ),
                                                  if (item.qrisImageUrl != null)
                                                    const Text(
                                                      'Gambar QRIS terpasang',
                                                      style: TextStyle(fontSize: 11, color: AppColors.primaryEmerald, fontWeight: FontWeight.w700),
                                                    ),
                                                ],
                                              ),
                                            ),
                                            if (_canManage)
                                              Switch(
                                                value: item.isActive,
                                                activeColor: AppColors.primaryEmerald,
                                                onChanged: (v) => _toggleStatus(item, v),
                                              ),
                                          ],
                                        ),
                                        if (_canManage) ...[
                                          const Divider(height: 16),
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.end,
                                            children: [
                                              TextButton.icon(
                                                icon: const Icon(Icons.edit_rounded, size: 17),
                                                label: const Text('Edit'),
                                                onPressed: () async {
                                                  final ok = await Navigator.of(context).push<bool>(
                                                    MaterialPageRoute(
                                                      builder: (_) => HalamanEditMetodePembayaran(
                                                        store: widget.store,
                                                        item: item,
                                                      ),
                                                    ),
                                                  );
                                                  if (ok == true) _load();
                                                },
                                              ),
                                              TextButton.icon(
                                                icon: const Icon(Icons.delete_outline_rounded, size: 17, color: AppColors.error),
                                                label: const Text('Hapus', style: TextStyle(color: AppColors.error)),
                                                onPressed: () => _delete(item),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                )),
                        ],
                      ),
                    ),
        ),
      ),
    );
  }
}
