import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  dynamic _data;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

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
    }
  }

  void _copyCode(String code) {
    Clipboard.setData(ClipboardData(text: code));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Kode referral "$code" berhasil disalin')),
    );
  }

  Future<void> _claimReward(dynamic reward) async {
    final rwId = (reward['referral_tier_reward_id'] as num).toInt();
    final isPhysical = reward['reward_type'] == 'PHYSICAL_GIFT';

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
          title: Text('Alamat Pengiriman (${reward['reward_name']})'),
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
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            ElevatedButton(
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
        message: res['message']?.toString() ?? 'Hadiah berhasil diklaim.',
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
    }
  }

  String _rewardTypeLabel(dynamic rw) {
    final type = rw['reward_type']?.toString() ?? '';
    if (type == 'SUBSCRIPTION_DAYS') {
      return 'Bonus +${rw['subscription_days'] ?? 0} Hari Masa Aktif';
    }
    if (type == 'PLAN') {
      return 'Gratis Paket ${rw['plan_name'] ?? ''}';
    }
    if (type == 'PHYSICAL_GIFT') {
      return 'Hadiah Fisik (Dikirim ke Alamat)';
    }
    return 'Benefit Khusus';
  }

  @override
  Widget build(BuildContext context) {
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

    final code = _data?['referral_code']?.toString() ?? '-';
    final shareText = _data?['share_text']?.toString() ?? code;
    final program = _data?['program'];
    final stats = _data?['stats'] ?? {};
    final totalInvited = (stats['total_invited'] as num?)?.toInt() ?? 0;
    final qualifiedCount = (stats['qualified_count'] as num?)?.toInt() ?? 0;
    final pendingCount = (stats['pending_count'] as num?)?.toInt() ?? 0;
    final tiers = (_data?['tiers'] as List<dynamic>?) ?? [];
    final referrals = (_data?['referrals'] as List<dynamic>?) ?? [];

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
                            const Text('Kode Referral Anda',
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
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
                        onPressed: () => _copyCode(code),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _copyCode(code),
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

          // Daftar Target & Benefit (Dinamis dari Superadmin)
          const Text(
            'Target & Benefit Referral',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 8),
          if (tiers.isEmpty)
            const GlassCard(
              child: Text('Belum ada target hadiah referral yang aktif saat ini.',
                  textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary)),
            )
          else
            ...tiers.map((t) {
              final requiredRef = (t['required_referrals'] as num?)?.toInt() ?? 1;
              final progress = (qualifiedCount / requiredRef).clamp(0.0, 1.0);
              final rewards = (t['rewards'] as List<dynamic>?) ?? [];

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
                              'Tier: ${t['name']}',
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: t['is_reached'] == true
                                  ? AppColors.successBackground
                                  : AppColors.smartBlue.withAlpha(25),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              '$qualifiedCount / $requiredRef Aktif',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: t['is_reached'] == true ? AppColors.primaryEmerald : AppColors.smartBlue,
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
                            t['is_reached'] == true ? AppColors.primaryEmerald : AppColors.smartBlue,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...rewards.map((rw) {
                        final claim = rw['claim'];
                        final canClaim = rw['can_claim'] == true;
                        final claimStatus = claim?['status']?.toString();

                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.cardSolid.withAlpha(190),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.glassBorder),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                rw['reward_type'] == 'PHYSICAL_GIFT'
                                    ? Icons.redeem_rounded
                                    : Icons.workspace_premium_rounded,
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
                                      style: const TextStyle(fontSize: 11, color: AppColors.primaryEmerald, fontWeight: FontWeight.w700),
                                    ),
                                    if (rw['reward_description'] != null && rw['reward_description'].toString().isNotEmpty)
                                      Text(
                                        rw['reward_description'].toString(),
                                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                      ),
                                    if (claim?['tracking_number'] != null && claim['tracking_number'].toString().isNotEmpty)
                                      Text(
                                        'Resi (${claim['courier'] ?? '-'}): ${claim['tracking_number']}',
                                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.smartBlue),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (canClaim)
                                ElevatedButton(
                                  onPressed: () => _claimReward(rw),
                                  child: const Text('Klaim', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                                )
                              else if (claimStatus != null)
                                Chip(
                                  label: Text(
                                    claimStatus == 'COMPLETED'
                                        ? 'Selesai'
                                        : claimStatus == 'PENDING'
                                            ? 'Menunggu'
                                            : claimStatus,
                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                                  ),
                                )
                              else
                                const Icon(Icons.lock_outline_rounded, size: 18, color: AppColors.textSecondary),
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
                    children: referrals.map((r) {
                      final isQualified = r['status'] == 'QUALIFIED';
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor: isQualified ? AppColors.successBackground : AppColors.lightGray,
                          child: Icon(
                            isQualified ? Icons.check_circle_rounded : Icons.hourglass_top_rounded,
                            size: 18,
                            color: isQualified ? AppColors.primaryEmerald : AppColors.warning,
                          ),
                        ),
                        title: Text(r['referred_name']?.toString() ?? '-',
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                        subtitle: Text(r['created_at']?.toString() ?? '',
                            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                        trailing: Text(
                          isQualified ? 'Aktif' : 'Menunggu',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: isQualified ? AppColors.primaryEmerald : AppColors.warning,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
          ),
        ],
      ),
    );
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
