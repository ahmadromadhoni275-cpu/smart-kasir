import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/network/dio_client.dart';
import '../core/services/subscription_service.dart';
import '../core/theme/tema.dart';
import '../models/auth_models.dart';
import '../widgets/glass_card.dart';
import '../widgets/popup_notifikasi.dart';

class HalamanLangganan extends StatefulWidget {
  final StoreModel store;
  const HalamanLangganan({super.key, required this.store});

  @override
  State<HalamanLangganan> createState() => _HalamanLanggananState();
}

class _HalamanLanggananState extends State<HalamanLangganan> {
  final _service = SubscriptionService();
  dynamic _data;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _rp(dynamic value) {
    final num v = (value is num) ? value : (num.tryParse('${value ?? 0}') ?? 0);
    final neg = v < 0;
    final s = v.abs().toStringAsFixed(0);
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      final idx = s.length - i;
      buf.write(s[i]);
      if (idx > 1 && idx % 3 == 1) buf.write('.');
    }
    return '${neg ? '-' : ''}Rp $buf';
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await _service.getOverview();
      if (mounted) {
        setState(() {
          _data = res;
          _loading = false;
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Gagal memuat data langganan: $e';
          _loading = false;
        });
      }
    }
  }

  void _showQrisZoomDialog(String qrisUrl, String qrisName, String amountText) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        insetPadding: const EdgeInsets.all(18),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Icon(Icons.qr_code_2_rounded, color: AppColors.smartBlue),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'QRIS $qrisName',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              Text(
                'Nominal: $amountText',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.smartBlue),
              ),
              const SizedBox(height: 10),
              InteractiveViewer(
                minScale: 1.0,
                maxScale: 3.0,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.network(
                    qrisUrl,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('Gagal memuat gambar QRIS.'),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Screenshot layar ini lalu pilih dari galeri pada aplikasi m-banking / e-wallet Anda.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showSubscribeDialog(dynamic plan) async {
    String? proofPath;
    final noteCtrl = TextEditingController();
    final instructions = _data?['payment_instructions']?.toString() ?? '';
    final qrisUrl = (_data?['payment_qris_url'] ?? '').toString().trim();
    final qrisName = (_data?['payment_qris_name'] ?? 'Smart Kasir').toString().trim();
    final priceText = _rp(plan['price']);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('Pilih Paket ${plan['name']}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.smartBlue.withAlpha(22),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Total Bayar: $priceText / ${plan['billing_cycle']}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.smartBlue, fontSize: 14),
                  ),
                ),
                if (qrisUrl.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.qr_code_scanner_rounded, size: 16, color: AppColors.primaryEmerald),
                            const SizedBox(width: 6),
                            Text(
                              'Bayar via QRIS ($qrisName)',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => _showQrisZoomDialog(qrisUrl, qrisName, priceText),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.network(
                              qrisUrl,
                              height: 210,
                              fit: BoxFit.contain,
                              loadingBuilder: (_, child, progress) {
                                if (progress == null) return child;
                                return const SizedBox(
                                  height: 140,
                                  child: Center(child: CircularProgressIndicator(color: AppColors.smartBlue)),
                                );
                              },
                              errorBuilder: (_, __, ___) => const Padding(
                                padding: EdgeInsets.all(16),
                                child: Text(
                                  'Gambar QRIS belum tersedia.',
                                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Tap QRIS untuk perbesar / screenshot',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.smartBlue),
                        ),
                      ],
                    ),
                  ),
                ],
                if (instructions.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(instructions, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ],
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  icon: const Icon(Icons.upload_file_rounded),
                  label: Text(proofPath == null ? 'Unggah Bukti Pembayaran' : 'Ganti Bukti Pembayaran'),
                  onPressed: () async {
                    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 80);
                    if (picked != null) setModal(() => proofPath = picked.path);
                  },
                ),
                if (proofPath != null) ...[
                  const SizedBox(height: 8),
                  Image.file(File(proofPath!), height: 130, fit: BoxFit.contain),
                ],
                const SizedBox(height: 10),
                TextField(controller: noteCtrl, decoration: const InputDecoration(labelText: 'Catatan (Opsional)')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                backgroundColor: AppColors.smartBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Kirim Pengajuan'),
            ),
          ],
        ),
      ),
    );

    if (ok != true || !mounted) return;
    PopupNotifikasi.showLoading(context, title: 'Mengirim Pengajuan...');
    try {
      await _service.requestSubscribe(
        planId: (plan['plan_id'] as num).toInt(),
        proofFilePath: proofPath,
        notes: noteCtrl.text,
      );
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.success,
        title: 'Pengajuan Terkirim',
        message: 'Pembayaran Anda menunggu verifikasi dari Superadmin.',
      );
      _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(context, type: NotificationType.error, title: 'Gagal', message: e.message);
    }
  }

  Future<void> _showAddBranchDialog() async {
    final nameCtrl = TextEditingController();
    final addrCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Tambah Cabang Baru'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama Cabang *')),
            const SizedBox(height: 10),
            TextField(controller: addrCtrl, decoration: const InputDecoration(labelText: 'Alamat')),
            const SizedBox(height: 10),
            TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Telepon')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              backgroundColor: AppColors.smartBlue,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              if (nameCtrl.text.trim().length < 2) return;
              Navigator.pop(ctx, true);
            },
            child: const Text('Buat Cabang'),
          ),
        ],
      ),
    );

    if (ok != true || !mounted) return;
    PopupNotifikasi.showLoading(context, title: 'Membuat Cabang...');
    try {
      await _service.createStore(name: nameCtrl.text, address: addrCtrl.text, phone: phoneCtrl.text);
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.success,
        title: 'Cabang Ditambahkan',
        message: 'Cabang baru siap dipilih dari menu Ganti Cabang.',
      );
      _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(context, type: NotificationType.warning, title: 'Batas Paket', message: e.message);
    }
  }

  Widget _buildHistorySection(List<dynamic> history) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 10),
        const Text(
          'Riwayat Langganan & Pembayaran',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 8),
        if (history.isEmpty)
          const GlassCard(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Belum ada riwayat pengajuan langganan.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ),
          )
        else
          GlassCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: history.asMap().entries.map((entry) {
                final idx = entry.key;
                final h = entry.value is Map ? Map<String, dynamic>.from(entry.value) : <String, dynamic>{};
                final status = (h['status'] ?? 'PENDING').toString().toUpperCase();
                final notes = (h['notes'] ?? '').toString().trim();

                Color badgeBg;
                Color badgeFg;
                String statusLabel;
                IconData statusIcon;

                if (status == 'SUCCESS') {
                  badgeBg = AppColors.successBackground;
                  badgeFg = AppColors.primaryEmerald;
                  statusLabel = 'Disetujui';
                  statusIcon = Icons.check_circle_rounded;
                } else if (status == 'FAILED') {
                  badgeBg = AppColors.error.withAlpha(28);
                  badgeFg = AppColors.error;
                  statusLabel = 'Ditolak';
                  statusIcon = Icons.cancel_rounded;
                } else {
                  badgeBg = AppColors.warning.withAlpha(35);
                  badgeFg = AppColors.warning;
                  statusLabel = 'Menunggu';
                  statusIcon = Icons.hourglass_top_rounded;
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (idx > 0) const Divider(height: 18),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: badgeBg,
                          child: Icon(statusIcon, size: 18, color: badgeFg),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${h['plan_name'] ?? 'Paket'} • ${_rp(h['amount'])}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${h['invoice_number'] ?? '-'}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.smartBlue,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${h['created_at'] ?? ''}',
                                style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            statusLabel,
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: badgeFg),
                          ),
                        ),
                      ],
                    ),
                    if (notes.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: status == 'FAILED'
                              ? AppColors.error.withAlpha(18)
                              : AppColors.lightGray.withAlpha(160),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          status == 'FAILED' ? 'Alasan ditolak: $notes' : 'Catatan: $notes',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: status == 'FAILED' ? AppColors.error : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ],
                );
              }).toList(),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final current = _data?['current'] ?? {};
    final usage = _data?['usage'] ?? {};
    final plans = (_data?['plans'] as List<dynamic>?) ?? [];
    final history = (_data?['payment_history'] as List<dynamic>?) ?? [];

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.smartBlue))
          : _error != null
              ? Center(child: Text(_error!))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      GlassCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.workspace_premium_rounded, color: AppColors.goldPremium, size: 28),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    current['plan_name']?.toString() ?? '-',
                                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: current['status'] == 'ACTIVE' ? AppColors.successBackground : AppColors.warning.withAlpha(40),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    current['status']?.toString() ?? '-',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w900,
                                      color: current['status'] == 'ACTIVE' ? AppColors.primaryEmerald : AppColors.warning,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (current['expired_at'] != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Aktif hingga: ${current['expired_at']}',
                                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                              ),
                            ],
                            const Divider(height: 22),
                            _quotaRow('Cabang', usage['stores_used'] ?? 0, current['max_stores'] ?? 1),
                            _quotaRow('Pengguna', usage['users_used'] ?? 0, current['max_users'] ?? 1),
                            _quotaRow('Produk', usage['products_used'] ?? 0, current['max_products'] ?? 100),
                            if (widget.store.role == 'OWNER') ...[
                              const SizedBox(height: 14),
                              GradientButton(
                                label: 'Tambah Cabang Baru',
                                icon: Icons.add_business_rounded,
                                height: 44,
                                onPressed: _showAddBranchDialog,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Pilihan Paket Langganan',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 8),
                      ...plans.map((p) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: GlassCard(
                              padding: const EdgeInsets.all(16),
                              borderRadius: 18,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        p['name'].toString().toUpperCase(),
                                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
                                      ),
                                      Text(
                                        '${_rp(p['price'])}/${p['billing_cycle']}',
                                        style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.smartBlue),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Maks ${p['max_stores']} Cabang • ${p['max_users']} Pengguna • ${p['max_products']} Produk',
                                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 12),
                                  GradientButton(
                                    label: 'Pilih Paket Ini',
                                    height: 42,
                                    onPressed: () => _showSubscribeDialog(p),
                                  ),
                                ],
                              ),
                            ),
                          )),
                      _buildHistorySection(history),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
    );
  }

  Widget _quotaRow(String label, dynamic used, dynamic max) {
    final u = (used as num?)?.toInt() ?? 0;
    final m = (max as num?)?.toInt() ?? 1;
    final pct = (u / (m > 0 ? m : 1)).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              Text('$u / $m', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: AppColors.smartBlue)),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 7,
              backgroundColor: AppColors.border,
              valueColor: AlwaysStoppedAnimation<Color>(pct >= 1 ? AppColors.error : AppColors.primaryEmerald),
            ),
          ),
        ],
      ),
    );
  }
}
