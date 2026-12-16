import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import '../core/network/dio_client.dart';
import '../core/services/referral_service.dart';
import '../core/theme/tema.dart';
import '../widgets/glass_card.dart';
import '../widgets/popup_notifikasi.dart';

class HalamanReferral extends StatefulWidget {
  const HalamanReferral({super.key});

  @override
  State<HalamanReferral> createState() => _HalamanReferralState();
}

class _HalamanReferralState extends State<HalamanReferral> {
  final _service = ReferralService();
  final _picker = ImagePicker();
  dynamic _data;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  int _toInt(dynamic v, [int fallback = 0]) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse('${v ?? ''}') ?? fallback;
  }

  List<dynamic> _toList(dynamic v) => (v is List) ? v : <dynamic>[];

  Map<String, dynamic> _toMap(dynamic v) =>
      (v is Map) ? Map<String, dynamic>.from(v) : <String, dynamic>{};

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await _service.getOverview();
      if (!mounted) return;
      setState(() {
        _data = res;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat data referral: $e';
        _loading = false;
      });
    }
  }

  void _copyText(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$label berhasil disalin')),
    );
  }

  Future<void> _claimReward(dynamic reward) async {
    final rw = _toMap(reward);
    final rwId = _toInt(rw['referral_tier_reward_id']);
    if (rwId <= 0) return;
    final isPhysical = rw['reward_type']?.toString() == 'PHYSICAL_GIFT';

    String? rName;
    String? rPhone;
    String? rAddress;
    String? rPostal;

    if (isPhysical) {
      final nameCtrl = TextEditingController();
      final phoneCtrl = TextEditingController();
      final addrCtrl = TextEditingController();
      final postalCtrl = TextEditingController();

      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('Alamat Pengiriman (${rw['reward_name'] ?? 'Hadiah'})'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Nama Penerima *'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Nomor HP / WhatsApp *'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: addrCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Alamat Lengkap *'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: postalCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Kode Pos (Opsional)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(0, 40)),
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                backgroundColor: AppColors.smartBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty ||
                    phoneCtrl.text.trim().isEmpty ||
                    addrCtrl.text.trim().isEmpty) {
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: const Text('Kirim Klaim'),
            ),
          ],
        ),
      );

      if (ok != true || !mounted) return;
      rName = nameCtrl.text.trim();
      rPhone = phoneCtrl.text.trim();
      rAddress = addrCtrl.text.trim();
      rPostal = postalCtrl.text.trim();
    }

    PopupNotifikasi.showLoading(context, title: 'Memproses Klaim...');
    try {
      final res = await _service.claimReward(
        tierRewardId: rwId,
        recipientName: rName,
        recipientPhone: rPhone,
        recipientAddress: rAddress,
        recipientPostalCode: rPostal,
      );
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.success,
        title: 'Klaim Berhasil',
        message: res?['message']?.toString() ?? 'Hadiah berhasil diklaim.',
      );
      _loadData();
    } on ApiException catch (e) {
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.error,
        title: 'Klaim Gagal',
        message: e.message,
      );
    } catch (e) {
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.error,
        title: 'Klaim Gagal',
        message: '$e',
      );
    }
  }

  Future<void> _openConfirmDeliveredDialog(int claimId, String rewardName) async {
    int rating = 5;
    final reviewCtrl = TextEditingController();
    String? photoPath;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('Konfirmasi Terima ($rewardName)'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Beri rating & ulasan singkat setelah paket hadiah Anda sampai:',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (i) {
                    final star = i + 1;
                    return IconButton(
                      onPressed: () => setDlg(() => rating = star),
                      icon: Icon(
                        star <= rating ? Icons.star_rounded : Icons.star_border_rounded,
                        color: const Color(0xFFF59E0B),
                        size: 32,
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: reviewCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Ulasan Hadiah (Opsional)',
                    hintText: 'Contoh: Paket rapi, kaosnya nyaman dipakai!',
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
                  onPressed: () async {
                    final picked = await _picker.pickImage(
                      source: ImageSource.gallery,
                      imageQuality: 80,
                    );
                    if (picked != null) {
                      setDlg(() => photoPath = picked.path);
                    }
                  },
                  icon: const Icon(Icons.photo_camera_rounded, size: 18),
                  label: Text(photoPath == null ? 'Upload Foto Hadiah (Opsional)' : 'Ganti Foto Hadiah'),
                ),
                if (photoPath != null) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(File(photoPath!), height: 110, fit: BoxFit.cover),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(0, 40)),
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                backgroundColor: AppColors.primaryEmerald,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Paket Diterima'),
            ),
          ],
        ),
      ),
    );

    if (ok != true || !mounted) return;

    PopupNotifikasi.showLoading(context, title: 'Menyimpan Konfirmasi...');
    try {
      final res = await _service.confirmDelivered(
        claimId: claimId,
        rating: rating,
        reviewText: reviewCtrl.text.trim(),
        reviewPhotoPath: photoPath,
      );
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.success,
        title: 'Paket Diterima',
        message: res?['message']?.toString() ?? 'Konfirmasi penerimaan berhasil disimpan.',
      );
      _loadData();
    } on ApiException catch (e) {
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.error,
        title: 'Gagal',
        message: e.message,
      );
    } catch (e) {
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.error,
        title: 'Gagal',
        message: '$e',
      );
    }
  }

  Future<void> _openShareBonusDialog(
    int claimId,
    String rewardName,
    Map<String, dynamic> socialConfig,
  ) async {
    final photoDays = _toInt(socialConfig['photo_bonus_days'], 3);
    final videoDays = _toInt(socialConfig['video_bonus_days'], 7);
    final caption = socialConfig['review_caption_template']?.toString() ?? '';
    final ig = socialConfig['instagram']?.toString() ?? '';
    final tiktok = socialConfig['tiktok']?.toString() ?? '';
    final fb = socialConfig['facebook']?.toString() ?? '';
    final yt = socialConfig['youtube']?.toString() ?? '';

    String shareType = 'PHOTO';
    String? proofImagePath;
    final videoUrlCtrl = TextEditingController();
    String? localErr;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('Klaim Bonus Share ($rewardName)'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.smartBlue.withAlpha(18),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.smartBlue.withAlpha(60)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Akun Resmi Smart Kasir (Tag saat posting):',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.smartBlue),
                      ),
                      const SizedBox(height: 4),
                      if (ig.isNotEmpty) Text('• Instagram: $ig', style: const TextStyle(fontSize: 11)),
                      if (tiktok.isNotEmpty) Text('• TikTok: $tiktok', style: const TextStyle(fontSize: 11)),
                      if (fb.isNotEmpty) Text('• Facebook: $fb', style: const TextStyle(fontSize: 11)),
                      if (yt.isNotEmpty) Text('• YouTube: $yt', style: const TextStyle(fontSize: 11)),
                      if (caption.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 34),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          ),
                          onPressed: () => _copyText(caption, 'Template caption'),
                          icon: const Icon(Icons.copy_rounded, size: 15),
                          label: const Text('Salin Template Caption', style: TextStyle(fontSize: 11)),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Pilih Jenis Bukti Share:',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                RadioListTile<String>(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: 'PHOTO',
                  groupValue: shareType,
                  title: Text('Share Foto (+$photoDays Hari)', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  subtitle: const Text('Foto hadiah & penerima di sosmed', style: TextStyle(fontSize: 11)),
                  onChanged: (v) => setDlg(() {
                    shareType = v ?? 'PHOTO';
                    localErr = null;
                  }),
                ),
                RadioListTile<String>(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: 'VIDEO',
                  groupValue: shareType,
                  title: Text('Share Foto + Link Video (+$videoDays Hari)', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  subtitle: const Text('Wajib tempel link video TikTok / IG / FB / YouTube', style: TextStyle(fontSize: 11)),
                  onChanged: (v) => setDlg(() {
                    shareType = v ?? 'VIDEO';
                    localErr = null;
                  }),
                ),
                if (shareType == 'VIDEO') ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: videoUrlCtrl,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      labelText: 'Link Postingan Video *',
                      hintText: 'https://www.tiktok.com/... atau https://instagram.com/...',
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
                  onPressed: () async {
                    final picked = await _picker.pickImage(
                      source: ImageSource.gallery,
                      imageQuality: 80,
                    );
                    if (picked != null) {
                      setDlg(() {
                        proofImagePath = picked.path;
                        localErr = null;
                      });
                    }
                  },
                  icon: const Icon(Icons.upload_rounded, size: 18),
                  label: Text(proofImagePath == null ? 'Upload Screenshot Bukti *' : 'Ganti Screenshot Bukti'),
                ),
                if (proofImagePath != null) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(File(proofImagePath!), height: 110, fit: BoxFit.cover),
                  ),
                ],
                if (localErr != null) ...[
                  const SizedBox(height: 8),
                  Text(localErr!, style: const TextStyle(fontSize: 11, color: AppColors.error, fontWeight: FontWeight.w700)),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(0, 40)),
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                backgroundColor: AppColors.smartBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                if (proofImagePath == null) {
                  setDlg(() => localErr = 'Upload screenshot bukti share terlebih dahulu.');
                  return;
                }
                if (shareType == 'VIDEO' && !videoUrlCtrl.text.trim().startsWith('http')) {
                  setDlg(() => localErr = 'Masukkan link video yang valid (diawali https://).');
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: const Text('Kirim Bukti'),
            ),
          ],
        ),
      ),
    );

    if (ok != true || proofImagePath == null || !mounted) return;

    PopupNotifikasi.showLoading(context, title: 'Mengirim Bukti Share...');
    try {
      final res = await _service.submitShareReview(
        claimId: claimId,
        shareType: shareType,
        proofImagePath: proofImagePath!,
        videoUrl: shareType == 'VIDEO' ? videoUrlCtrl.text.trim() : null,
      );
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.success,
        title: 'Bukti Terkirim',
        message: res?['message']?.toString() ?? 'Bukti share sedang diverifikasi Admin.',
      );
      _loadData();
    } on ApiException catch (e) {
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.error,
        title: 'Gagal Mengirim',
        message: e.message,
      );
    } catch (e) {
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.error,
        title: 'Gagal Mengirim',
        message: '$e',
      );
    }
  }

  String _rewardTypeLabel(Map<String, dynamic> rw) {
    final type = rw['reward_type']?.toString() ?? '';
    if (type == 'SUBSCRIPTION_DAYS') {
      return 'Bonus +${_toInt(rw['subscription_days'])} Hari Masa Aktif';
    }
    if (type == 'PLAN') {
      return 'Gratis Paket ${rw['plan_name'] ?? ''}';
    }
    if (type == 'PHYSICAL_GIFT') {
      return 'Hadiah Fisik (Dikirim ke Alamat)';
    }
    return 'Benefit Khusus';
  }

  String _statusBadgeText(String claimStatus, bool isPhysical, String shipmentStatus) {
    if (isPhysical) {
      if (shipmentStatus == 'DELIVERED' || claimStatus == 'COMPLETED') return 'Diterima';
      if (claimStatus == 'SHIPPED' || shipmentStatus == 'SHIPPED') return 'Sedang Dikirim';
      if (claimStatus == 'PROCESSING') return 'Diproses';
    }
    switch (claimStatus) {
      case 'COMPLETED':
        return 'Selesai';
      case 'PENDING':
        return 'Menunggu';
      case 'PROCESSING':
        return 'Diproses';
      case 'REJECTED':
        return 'Ditolak';
      default:
        return claimStatus;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.smartBlue));
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: GlassCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_error!, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                GradientButton(label: 'Muat Ulang', onPressed: _loadData),
              ],
            ),
          ),
        ),
      );
    }

    try {
      final root = _toMap(_data);
      final code = root['referral_code']?.toString() ?? '-';
      final shareText = root['share_text']?.toString() ?? code;
      final socialConfig = _toMap(root['social_config']);
      final photoDays = _toInt(socialConfig['photo_bonus_days'], 3);
      final videoDays = _toInt(socialConfig['video_bonus_days'], 7);
      final program = root['program'] is Map ? _toMap(root['program']) : null;
      final stats = _toMap(root['stats']);
      final totalInvited = _toInt(stats['total_invited']);
      final qualifiedCount = _toInt(stats['qualified_count']);
      final pendingCount = _toInt(stats['pending_count']);
      final tiers = _toList(root['tiers']);
      final referrals = _toList(root['referrals']);

      return RefreshIndicator(
        onRefresh: _loadData,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
          children: [
            // Kartu Kode Referral
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const CircleAvatar(
                        radius: 22,
                        backgroundColor: AppColors.smartBlue,
                        child: Icon(Icons.card_giftcard_rounded, color: Colors.white),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              program?['name']?.toString() ?? 'Program Referral Smart Kasir',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              program?['description']?.toString() ??
                                  'Undang pemilik usaha untuk berlangganan dan dapatkan hadiah menarik.',
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.smartBlue.withAlpha(20),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.smartBlue.withAlpha(80)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Kode Referral Anda',
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                code,
                                style: const TextStyle(
                                  fontSize: 22,
                                  letterSpacing: 2,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.smartBlue,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Salin Kode',
                          icon: const Icon(Icons.copy_rounded, color: AppColors.smartBlue),
                          onPressed: () => _copyText(code, 'Kode referral "$code"'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                          onPressed: () => _copyText(code, 'Kode referral "$code"'),
                          icon: const Icon(Icons.copy_rounded, size: 18),
                          label: const Text('Salin Kode'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: GradientButton(
                          label: 'Bagikan',
                          icon: Icons.share_rounded,
                          height: 44,
                          onPressed: () => Share.share(shareText),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Statistik Undangan
            Row(
              children: [
                Expanded(child: _statBox('Total Diundang', '$totalInvited', AppColors.smartBlue)),
                const SizedBox(width: 8),
                Expanded(child: _statBox('Aktif Langganan', '$qualifiedCount', AppColors.primaryEmerald)),
                const SizedBox(width: 8),
                Expanded(child: _statBox('Menunggu Aktif', '$pendingCount', AppColors.warning)),
              ],
            ),
            const SizedBox(height: 16),

            // Daftar Target & Benefit
            const Text(
              'Target & Benefit Referral',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 8),
            if (tiers.isEmpty)
              const GlassCard(
                child: Text(
                  'Belum ada target hadiah referral yang aktif saat ini.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              )
            else
              ...tiers.map((rawTier) {
                final t = _toMap(rawTier);
                final requiredRef = _toInt(t['required_referrals'], 1);
                final double progress = requiredRef > 0
                    ? (qualifiedCount / requiredRef).clamp(0.0, 1.0).toDouble()
                    : 0.0;
                final isReached = t['is_reached'] == true || qualifiedCount >= requiredRef;
                final rewards = _toList(t['rewards']);

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Tier: ${t['name'] ?? '-'}',
                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: isReached ? AppColors.successBackground : AppColors.smartBlue.withAlpha(25),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                '$qualifiedCount / $requiredRef Aktif',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: isReached ? AppColors.primaryEmerald : AppColors.smartBlue,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 8,
                            backgroundColor: AppColors.lightGray,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              isReached ? AppColors.primaryEmerald : AppColors.smartBlue,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        ...rewards.map((rawRw) {
                          final rw = _toMap(rawRw);
                          final claim = rw['claim'] is Map ? _toMap(rw['claim']) : null;
                          final isPhysical = rw['reward_type']?.toString() == 'PHYSICAL_GIFT';
                          final canClaim = rw['can_claim'] == true;
                          final claimId = _toInt(claim?['claim_id']);
                          final claimStatus = claim?['status']?.toString() ?? '';
                          final shipmentStatus = claim?['shipment_status']?.toString() ?? '';
                          final tracking = claim?['tracking_number']?.toString() ?? '';
                          final shareStatus = claim?['share_status']?.toString() ?? '';
                          final shareBonusDays = _toInt(claim?['share_bonus_days']);
                          final shareAdminNote = claim?['share_admin_note']?.toString() ?? '';
                          final isShipped = isPhysical &&
                              tracking.isNotEmpty &&
                              shipmentStatus != 'DELIVERED';
                          final isDelivered = isPhysical && shipmentStatus == 'DELIVERED';

                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.cardSolid.withAlpha(190),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.glassBorder),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      isPhysical ? Icons.redeem_rounded : Icons.workspace_premium_rounded,
                                      color: AppColors.smartBlue,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            rw['reward_name']?.toString() ?? '-',
                                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                                          ),
                                          Text(
                                            _rewardTypeLabel(rw),
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: AppColors.primaryEmerald,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          if ((rw['reward_description']?.toString() ?? '').isNotEmpty)
                                            Text(
                                              rw['reward_description'].toString(),
                                              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                            ),
                                          if (tracking.isNotEmpty)
                                            InkWell(
                                              onTap: () => _copyText(tracking, 'No. resi $tracking'),
                                              child: Text(
                                                'Resi (${claim?['courier'] ?? '-'}): $tracking  (ketuk untuk salin)',
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.smartBlue,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    if (canClaim)
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          minimumSize: const Size(0, 36),
                                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                          backgroundColor: AppColors.smartBlue,
                                          foregroundColor: Colors.white,
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                        ),
                                        onPressed: () => _claimReward(rw),
                                        child: const Text('Klaim', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                                      )
                                    else if (claimStatus.isNotEmpty)
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                        decoration: BoxDecoration(
                                          color: isShipped
                                              ? AppColors.smartBlue.withAlpha(24)
                                              : isDelivered
                                                  ? AppColors.successBackground
                                                  : AppColors.lightGray,
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          _statusBadgeText(claimStatus, isPhysical, shipmentStatus),
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            color: isShipped
                                                ? AppColors.smartBlue
                                                : isDelivered
                                                    ? AppColors.primaryEmerald
                                                    : AppColors.textPrimary,
                                          ),
                                        ),
                                      )
                                    else
                                      const Icon(Icons.lock_outline_rounded, size: 18, color: AppColors.textSecondary),
                                  ],
                                ),

                                // Tombol Konfirmasi Paket Diterima (saat sedang dikirim)
                                if (isShipped && claimId > 0) ...[
                                  const SizedBox(height: 10),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        minimumSize: const Size(0, 38),
                                        backgroundColor: AppColors.primaryEmerald,
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      ),
                                      onPressed: () => _openConfirmDeliveredDialog(
                                        claimId,
                                        rw['reward_name']?.toString() ?? 'Hadiah',
                                      ),
                                      icon: const Icon(Icons.inventory_2_rounded, size: 17),
                                      label: const Text(
                                        'Konfirmasi Paket Diterima & Beri Review',
                                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                                      ),
                                    ),
                                  ),
                                ],

                                // Kotak Bonus Share Media Sosial (setelah paket diterima)
                                if (isDelivered && claimId > 0) ...[
                                  const SizedBox(height: 10),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: shareStatus == 'APPROVED'
                                          ? AppColors.successBackground
                                          : AppColors.smartBlue.withAlpha(16),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: shareStatus == 'APPROVED'
                                            ? AppColors.primaryEmerald.withAlpha(90)
                                            : AppColors.smartBlue.withAlpha(65),
                                      ),
                                    ),
                                    child: shareStatus == 'APPROVED'
                                        ? Row(
                                            children: [
                                              const Icon(Icons.verified_rounded, size: 18, color: AppColors.primaryEmerald),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  'Bonus Share Review Cair (+$shareBonusDays Hari Masa Aktif)',
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w800,
                                                    color: AppColors.primaryEmerald,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          )
                                        : shareStatus == 'PENDING'
                                            ? const Row(
                                                children: [
                                                  Icon(Icons.hourglass_top_rounded, size: 18, color: AppColors.warning),
                                                  SizedBox(width: 8),
                                                  Expanded(
                                                    child: Text(
                                                      'Bukti share media sosial sedang diverifikasi Admin.',
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        fontWeight: FontWeight.w700,
                                                        color: AppColors.textPrimary,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              )
                                            : Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    'Bonus Masa Aktif! Share foto (+$photoDays hari) atau foto + link video (+$videoDays hari) di sosmed.',
                                                    style: const TextStyle(
                                                      fontSize: 11.5,
                                                      fontWeight: FontWeight.w700,
                                                      color: AppColors.textPrimary,
                                                    ),
                                                  ),
                                                  if (shareStatus == 'REJECTED' && shareAdminNote.isNotEmpty) ...[
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      'Ditolak sebelumnya: $shareAdminNote',
                                                      style: const TextStyle(
                                                        fontSize: 11,
                                                        color: AppColors.error,
                                                        fontWeight: FontWeight.w700,
                                                      ),
                                                    ),
                                                  ],
                                                  const SizedBox(height: 8),
                                                  ElevatedButton.icon(
                                                    style: ElevatedButton.styleFrom(
                                                      minimumSize: const Size(0, 36),
                                                      backgroundColor: AppColors.smartBlue,
                                                      foregroundColor: Colors.white,
                                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                                    ),
                                                    onPressed: () => _openShareBonusDialog(
                                                      claimId,
                                                      rw['reward_name']?.toString() ?? 'Hadiah',
                                                      socialConfig,
                                                    ),
                                                    icon: const Icon(Icons.campaign_rounded, size: 16),
                                                    label: Text(
                                                      shareStatus == 'REJECTED'
                                                          ? 'Kirim Ulang Bukti Share'
                                                          : 'Klaim Bonus Share Sosmed',
                                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                );
              }),

            const SizedBox(height: 8),
            const Text(
              'Riwayat Pengguna yang Diundang',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 8),
            GlassCard(
              child: referrals.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14),
                      child: Text(
                        'Belum ada pengguna yang mendaftar dengan kode referral Anda.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                      ),
                    )
                  : Column(
                      children: referrals.map((rawRef) {
                        final r = _toMap(rawRef);
                        final isQualified = r['status']?.toString() == 'QUALIFIED';
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 18,
                                backgroundColor: isQualified ? AppColors.successBackground : AppColors.lightGray,
                                child: Icon(
                                  isQualified ? Icons.check_circle_rounded : Icons.hourglass_top_rounded,
                                  size: 18,
                                  color: isQualified ? AppColors.primaryEmerald : AppColors.warning,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      r['referred_name']?.toString() ?? '-',
                                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      r['created_at']?.toString() ?? '',
                                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: isQualified ? AppColors.successBackground : AppColors.lightGray,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  isQualified ? 'Aktif' : 'Menunggu',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: isQualified ? AppColors.primaryEmerald : AppColors.warning,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
            ),
          ],
        ),
      );
    } catch (e) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: GlassCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Terjadi kendala tampilan referral: $e', textAlign: TextAlign.center),
                const SizedBox(height: 12),
                GradientButton(label: 'Muat Ulang', onPressed: _loadData),
              ],
            ),
          ),
        ),
      );
    }
  }

  Widget _statBox(String label, String value, Color color) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      borderRadius: 16,
      child: Column(
        children: [
          Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: color)),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
