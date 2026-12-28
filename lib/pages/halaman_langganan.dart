import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  static const _deviceChannel = MethodChannel('com.smartkasir.app/device_info');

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

  String _buildDynamicQrImageUrl(String qrisPayload) {
    return 'https://api.qrserver.com/v1/create-qr-code/?size=700x700&margin=16&ecc=M&data=${Uri.encodeComponent(qrisPayload)}';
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

  Future<String> _saveQrImageFile(
    String imageUrl,
    String fileStem, {
    String title = 'Smart Kasir',
    String amountText = '',
    String subtitle = '',
  }) async {
    final res = await Dio().get(
      imageUrl,
      options: Options(responseType: ResponseType.bytes),
    );
    final bytes = Uint8List.fromList(List<int>.from(res.data as List));
    final safeName = fileStem.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final fileName = 'QRIS_$safeName.png';

    if (Platform.isAndroid) {
      final saved = await _deviceChannel.invokeMethod('saveQrisToGallery', {
        'bytes': bytes,
        'fileName': fileName,
        'title': title,
        'amount': amountText,
        'subtitle': subtitle,
      });
      return saved?.toString() ?? 'Galeri → Pictures/SmartKasir/$fileName';
    }

    final candidates = <Directory>[];
    if (Platform.isWindows) {
      final home = Platform.environment['USERPROFILE'];
      if (home != null && home.isNotEmpty) {
        candidates.add(Directory('$home\\Downloads'));
      }
    } else if (Platform.isMacOS || Platform.isLinux) {
      final home = Platform.environment['HOME'];
      if (home != null && home.isNotEmpty) {
        candidates.add(Directory('$home/Downloads'));
      }
    }
    candidates.add(Directory.systemTemp);

    for (final dir in candidates) {
      try {
        if (!await dir.exists()) {
          await dir.create(recursive: true);
        }
        final file = File('${dir.path}${Platform.pathSeparator}$fileName');
        await file.writeAsBytes(bytes, flush: true);
        return file.path;
      } catch (_) {
        continue;
      }
    }
    throw Exception('Tidak dapat menyimpan file QRIS di perangkat ini.');
  }

  Future<void> _handleDownloadQr(
    String imageUrl,
    String fileStem, {
    String title = 'Smart Kasir',
    String amountText = '',
    String subtitle = '',
  }) async {
    PopupNotifikasi.showLoading(context, title: 'Menyimpan QRIS ke Galeri...');
    try {
      final savedPath = await _saveQrImageFile(
        imageUrl,
        fileStem,
        title: title,
        amountText: amountText,
        subtitle: subtitle,
      );
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.success,
        title: 'QRIS Tersimpan di Galeri',
        message: 'Tersimpan di:\n$savedPath',
      );
    } catch (e) {
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.error,
        title: 'Gagal Menyimpan',
        message: '$e',
      );
    }
  }

  void _showQrisZoomDialog(
    String qrisUrl,
    String qrisName,
    String amountText,
    String fileStem, {
    String subtitle = '',
  }) {
    final screenW = MediaQuery.of(context).size.width;
    final screenH = MediaQuery.of(context).size.height;
    final maxDialogW = screenW >= 720 ? 520.0 : screenW - 28;
    final maxQrSize = (screenH * 0.48).clamp(220.0, 420.0);

    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        insetPadding: const EdgeInsets.all(14),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxDialogW),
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
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: AppColors.smartBlue),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: InteractiveViewer(
                    minScale: 1.0,
                    maxScale: 4.0,
                    child: SizedBox(
                      height: maxQrSize,
                      width: maxQrSize,
                      child: Image.network(
                        qrisUrl,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Center(
                          child: Text('Gagal memuat gambar QRIS.'),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Cubit layar untuk memperbesar, atau unduh gambar QRIS lalu scan dari galeri aplikasi m-banking / e-wallet.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 40),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(Icons.download_rounded, size: 18),
                        label: const Text('Download QRIS'),
                        onPressed: () => _handleDownloadQr(
                          qrisUrl,
                          fileStem,
                          title: qrisName,
                          amountText: amountText,
                          subtitle: subtitle.isNotEmpty ? subtitle : fileStem,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        backgroundColor: AppColors.smartBlue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Tutup'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _onSelectPlan(dynamic plan) async {
    final autoEnabled = _data?['auto_qris_enabled'] == true;
    if (autoEnabled) {
      await _startAutoQrisPayment(plan);
    } else {
      await _showManualSubscribeDialog(plan);
    }
  }

  Future<void> _startAutoQrisPayment(dynamic plan) async {
    PopupNotifikasi.showLoading(context, title: 'Membuat QRIS Otomatis...');
    try {
      final res = await _service.requestAutoQris(
        planId: (plan['plan_id'] as num).toInt(),
      );
      if (!mounted) return;
      PopupNotifikasi.close(context);
      await _openAutoQrisDialog(Map<String, dynamic>.from(res as Map));
    } on ApiException catch (e) {
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.error,
        title: 'Gagal Membuat QRIS',
        message: e.message,
      );
    } catch (e) {
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.error,
        title: 'Gagal Membuat QRIS',
        message: '$e',
      );
    }
  }

  Future<void> _openAutoQrisDialog(Map<String, dynamic> paymentData) async {
    final qrisName = (_data?['payment_qris_name'] ?? 'Smart Kasir').toString().trim();
    final qrisPayload = (paymentData['qris_payload'] ?? '').toString().trim();
    if (qrisPayload.isEmpty) {
      PopupNotifikasi.show(
        context,
        type: NotificationType.error,
        title: 'QRIS Tidak Tersedia',
        message: 'Data QRIS kosong. Silakan coba buat ulang tagihan.',
      );
      return;
    }

    final qrUrl = _buildDynamicQrImageUrl(qrisPayload);
    final planName = (paymentData['plan_name'] ?? 'Langganan').toString();
    final totalText = _rp(paymentData['total_amount']);

    final paid = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _AutoQrisPaymentDialog(
        service: _service,
        paymentData: paymentData,
        qrisName: qrisName,
        qrImageUrl: qrUrl,
        formatRp: _rp,
        onZoom: (amountText, orderId) => _showQrisZoomDialog(
          qrUrl,
          qrisName,
          amountText,
          orderId,
          subtitle: 'Paket $planName • $orderId',
        ),
        onDownload: (orderId) => _handleDownloadQr(
          qrUrl,
          orderId,
          title: qrisName,
          amountText: totalText,
          subtitle: 'Paket $planName • $orderId',
        ),
      ),
    );

    if (!mounted) return;
    if (paid == true) {
      PopupNotifikasi.show(
        context,
        type: NotificationType.success,
        title: 'Pembayaran Lunas!',
        message: 'Paket langganan Anda telah aktif secara otomatis.',
      );
    }
    _load();
  }

  Future<void> _showManualSubscribeDialog(dynamic plan) async {
    String? proofPath;
    final noteCtrl = TextEditingController();
    final instructions = _data?['payment_instructions']?.toString() ?? '';
    final qrisUrl = (_data?['payment_qris_url'] ?? '').toString().trim();
    final qrisName = (_data?['payment_qris_name'] ?? 'Smart Kasir').toString().trim();
    final priceText = _rp(plan['price']);
    final planStem = 'paket_${plan['code'] ?? plan['plan_id']}';
    final planSub = 'Paket ${plan['name']}';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('Pilih Paket ${plan['name']}'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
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
                            onTap: () => _showQrisZoomDialog(
                              qrisUrl,
                              qrisName,
                              priceText,
                              planStem,
                              subtitle: planSub,
                            ),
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
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 36)),
                                  icon: const Icon(Icons.zoom_in_rounded, size: 16),
                                  label: const Text('Perbesar', style: TextStyle(fontSize: 12)),
                                  onPressed: () => _showQrisZoomDialog(
                                    qrisUrl,
                                    qrisName,
                                    priceText,
                                    planStem,
                                    subtitle: planSub,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 36)),
                                  icon: const Icon(Icons.download_rounded, size: 16),
                                  label: const Text('Download', style: TextStyle(fontSize: 12)),
                                  onPressed: () => _handleDownloadQr(
                                    qrisUrl,
                                    planStem,
                                    title: qrisName,
                                    amountText: priceText,
                                    subtitle: planSub,
                                  ),
                                ),
                              ),
                            ],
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
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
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
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama Cabang *')),
              const SizedBox(height: 10),
              TextField(controller: addrCtrl, decoration: const InputDecoration(labelText: 'Alamat')),
              const SizedBox(height: 10),
              TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Telepon')),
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

  Widget _buildPlanCard(dynamic p, bool autoEnabled) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      borderRadius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  p['name'].toString().toUpperCase(),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
                ),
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
            label: autoEnabled ? 'Bayar QRIS Otomatis' : 'Pilih Paket Ini',
            icon: autoEnabled ? Icons.qr_code_2_rounded : null,
            height: 42,
            onPressed: () => _onSelectPlan(p),
          ),
        ],
      ),
    );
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
                final gatewayOrderId = (h['gateway_order_id'] ?? '').toString().trim();
                final qrisPayload = (h['qris_payload'] ?? '').toString().trim();
                final canResumeQris = status == 'PENDING' && gatewayOrderId.isNotEmpty && qrisPayload.isNotEmpty;

                Color badgeBg;
                Color badgeFg;
                String statusLabel;
                IconData statusIcon;

                if (status == 'APPROVED' || status == 'SUCCESS') {
                  badgeBg = AppColors.successBackground;
                  badgeFg = AppColors.primaryEmerald;
                  statusLabel = 'Lunas';
                  statusIcon = Icons.check_circle_rounded;
                } else if (status == 'REJECTED' || status == 'FAILED') {
                  badgeBg = AppColors.error.withAlpha(28);
                  badgeFg = AppColors.error;
                  statusLabel = 'Ditolak / Expired';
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
                                gatewayOrderId.isNotEmpty
                                    ? '${h['invoice_number'] ?? '-'} • $gatewayOrderId'
                                    : '${h['invoice_number'] ?? '-'}',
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
                    if (canResumeQris) ...[
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 36),
                            foregroundColor: AppColors.smartBlue,
                            side: const BorderSide(color: AppColors.smartBlue),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          icon: const Icon(Icons.qr_code_2_rounded, size: 16),
                          label: const Text('Lanjutkan Bayar QRIS', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          onPressed: () => _openAutoQrisDialog({
                            'gateway_order_id': gatewayOrderId,
                            'plan_name': h['plan_name'],
                            'total_amount': h['amount'],
                            'unique_code': h['unique_code'] ?? 0,
                            'qris_payload': qrisPayload,
                            'expired_at': h['expired_at'],
                          }),
                        ),
                      ),
                    ],
                    if (notes.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: (status == 'REJECTED' || status == 'FAILED')
                              ? AppColors.error.withAlpha(18)
                              : AppColors.lightGray.withAlpha(160),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          (status == 'REJECTED' || status == 'FAILED') ? 'Keterangan: $notes' : 'Catatan: $notes',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: (status == 'REJECTED' || status == 'FAILED') ? AppColors.error : AppColors.textSecondary,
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
    final autoEnabled = _data?['auto_qris_enabled'] == true;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.smartBlue))
          : _error != null
              ? Center(child: Text(_error!))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide = constraints.maxWidth >= 760;
                      final colCount = constraints.maxWidth >= 1040 ? 3 : (isWide ? 2 : 1);

                      return Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1120),
                          child: ListView(
                            padding: EdgeInsets.all(isWide ? 24 : 16),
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
                              const SizedBox(height: 18),
                              Row(
                                children: [
                                  const Expanded(
                                    child: Text(
                                      'Pilihan Paket Langganan',
                                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
                                    ),
                                  ),
                                  if (autoEnabled)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: AppColors.successBackground,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.bolt_rounded, size: 14, color: AppColors.primaryEmerald),
                                          SizedBox(width: 4),
                                          Text(
                                            'QRIS Otomatis',
                                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.primaryEmerald),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              if (colCount == 1)
                                ...plans.map((p) => Padding(
                                      padding: const EdgeInsets.only(bottom: 10),
                                      child: _buildPlanCard(p, autoEnabled),
                                    ))
                              else
                                Wrap(
                                  spacing: 12,
                                  runSpacing: 12,
                                  children: plans.map((p) {
                                    final totalGap = 12 * (colCount - 1);
                                    final availW = (constraints.maxWidth.clamp(0, 1120) - (isWide ? 48 : 32) - totalGap) / colCount;
                                    return SizedBox(
                                      width: availW,
                                      child: _buildPlanCard(p, autoEnabled),
                                    );
                                  }).toList(),
                                ),
                              _buildHistorySection(history),
                              const SizedBox(height: 20),
                            ],
                          ),
                        ),
                      );
                    },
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

class _AutoQrisPaymentDialog extends StatefulWidget {
  final SubscriptionService service;
  final Map<String, dynamic> paymentData;
  final String qrisName;
  final String qrImageUrl;
  final String Function(dynamic) formatRp;
  final void Function(String amountText, String orderId) onZoom;
  final Future<void> Function(String orderId) onDownload;

  const _AutoQrisPaymentDialog({
    required this.service,
    required this.paymentData,
    required this.qrisName,
    required this.qrImageUrl,
    required this.formatRp,
    required this.onZoom,
    required this.onDownload,
  });

  @override
  State<_AutoQrisPaymentDialog> createState() => _AutoQrisPaymentDialogState();
}

class _AutoQrisPaymentDialogState extends State<_AutoQrisPaymentDialog> {
  Timer? _pollTimer;
  Timer? _countdownTimer;
  Duration _remaining = Duration.zero;
  bool _checking = false;
  bool _expired = false;
  String _statusNote = 'Menunggu pembayaran masuk (cek otomatis tiap 5 detik)...';

  String get _orderId => (widget.paymentData['gateway_order_id'] ?? '').toString();
  String get _planName => (widget.paymentData['plan_name'] ?? 'Langganan').toString();
  num get _totalAmount => (widget.paymentData['total_amount'] is num)
      ? widget.paymentData['total_amount'] as num
      : (num.tryParse('${widget.paymentData['total_amount'] ?? 0}') ?? 0);
  int get _uniqueCode => (widget.paymentData['unique_code'] is num)
      ? (widget.paymentData['unique_code'] as num).toInt()
      : (int.tryParse('${widget.paymentData['unique_code'] ?? 0}') ?? 0);

  @override
  void initState() {
    super.initState();
    _initCountdown();
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) => _checkStatus(silent: true));
  }

  void _initCountdown() {
    final expStr = (widget.paymentData['expired_at'] ?? '').toString().trim();
    final expDt = DateTime.tryParse(expStr.replaceFirst(' ', 'T'));
    if (expDt == null) return;

    void tick() {
      final diff = expDt.difference(DateTime.now());
      if (!mounted) return;
      if (diff.isNegative || diff.inSeconds <= 0) {
        setState(() {
          _remaining = Duration.zero;
          _expired = true;
          _statusNote = 'Waktu pembayaran habis. Silakan buat tagihan baru.';
        });
        _countdownTimer?.cancel();
        _pollTimer?.cancel();
      } else {
        setState(() => _remaining = diff);
      }
    }

    tick();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
  }

  Future<void> _checkStatus({bool silent = false}) async {
    if (_checking || _orderId.isEmpty) return;
    if (mounted) setState(() => _checking = true);
    try {
      final res = await widget.service.getPaymentStatus(_orderId);
      if (!mounted) return;
      final isPaid = res?['is_paid'] == true;
      final isExp = res?['is_expired'] == true;
      if (isPaid) {
        _pollTimer?.cancel();
        _countdownTimer?.cancel();
        Navigator.pop(context, true);
        return;
      }
      if (isExp) {
        _pollTimer?.cancel();
        _countdownTimer?.cancel();
        setState(() {
          _expired = true;
          _statusNote = 'Tagihan sudah kedaluwarsa. Silakan buat tagihan baru.';
        });
      } else if (!silent) {
        setState(() {
          _statusNote = 'Pembayaran belum terdeteksi. Pastikan nominal sesuai hingga 3 digit terakhir.';
        });
      }
    } catch (_) {
      if (!silent && mounted) {
        setState(() => _statusNote = 'Gagal memeriksa status. Coba lagi beberapa saat.');
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  String _formatDuration(Duration d) {
    final mm = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final ss = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    final hh = d.inHours;
    return hh > 0 ? '$hh:$mm:$ss' : '$mm:$ss';
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _countdownTimer?.cancel();
    super.dispose();
  }

  Widget _buildQrPane(String amountText, bool isWide) {
    final qrSize = isWide ? 240.0 : 215.0;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.qr_code_scanner_rounded, size: 16, color: AppColors.primaryEmerald),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  'QRIS ${widget.qrisName}',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => widget.onZoom(amountText, _orderId),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                height: qrSize,
                width: qrSize,
                child: Image.network(
                  widget.qrImageUrl,
                  fit: BoxFit.contain,
                  loadingBuilder: (_, child, progress) {
                    if (progress == null) return child;
                    return const Center(child: CircularProgressIndicator(color: AppColors.smartBlue));
                  },
                  errorBuilder: (_, __, ___) => const Center(
                    child: Text('Gagal memuat QRIS.', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.zoom_in_rounded, size: 16),
                  label: const Text('Perbesar', style: TextStyle(fontSize: 12)),
                  onPressed: () => widget.onZoom(amountText, _orderId),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.download_rounded, size: 16),
                  label: const Text('Download', style: TextStyle(fontSize: 12)),
                  onPressed: () => widget.onDownload(_orderId),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoPane(String amountText) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.smartBlue.withAlpha(18),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.smartBlue.withAlpha(60)),
          ),
          child: Column(
            children: [
              const Text(
                'Total Transfer (Harus Persis)',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    amountText,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.smartBlue),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    tooltip: 'Salin nominal',
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(4),
                    icon: const Icon(Icons.copy_rounded, size: 18, color: AppColors.smartBlue),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: _totalAmount.toStringAsFixed(0)));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Nominal disalin ke clipboard'), duration: Duration(seconds: 2)),
                      );
                    },
                  ),
                ],
              ),
              if (_uniqueCode > 0)
                Text(
                  'Sudah termasuk kode unik +$_uniqueCode untuk verifikasi otomatis',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primaryEmerald),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: _expired ? AppColors.error.withAlpha(22) : AppColors.warning.withAlpha(28),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _expired ? 'Status Tagihan' : 'Batas Waktu Bayar',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: _expired ? AppColors.error : AppColors.textPrimary,
                ),
              ),
              Text(
                _expired ? 'KEDALUWARSA' : _formatDuration(_remaining),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: _expired ? AppColors.error : AppColors.warning,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Order ID: $_orderId',
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.lightGray.withAlpha(160),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              if (_checking)
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.smartBlue),
                )
              else
                Icon(
                  _expired ? Icons.error_outline_rounded : Icons.autorenew_rounded,
                  size: 16,
                  color: _expired ? AppColors.error : AppColors.smartBlue,
                ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _statusNote,
                  style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(0, 40)),
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Tutup'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(0, 42),
                  backgroundColor: AppColors.smartBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(_checking ? 'Mengecek...' : 'Cek Status'),
                onPressed: (_checking || _expired) ? null : () => _checkStatus(silent: false),
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final amountText = widget.formatRp(_totalAmount);
    final screenW = MediaQuery.of(context).size.width;
    final isWide = screenW >= 680;

    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      insetPadding: EdgeInsets.symmetric(horizontal: isWide ? 28 : 14, vertical: 18),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: isWide ? 700 : 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.bolt_rounded, color: AppColors.primaryEmerald),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Bayar Paket $_planName',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context, false),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 270, child: _buildQrPane(amountText, true)),
                    const SizedBox(width: 16),
                    Expanded(child: _buildInfoPane(amountText)),
                  ],
                )
              else ...[
                _buildQrPane(amountText, false),
                const SizedBox(height: 12),
                _buildInfoPane(amountText),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
