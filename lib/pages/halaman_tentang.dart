import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/network/dio_client.dart';
import '../core/theme/tema.dart';
import '../widgets/glass_card.dart';
import '../widgets/popup_notifikasi.dart';

class HalamanTentang extends StatefulWidget {
  const HalamanTentang({super.key});

  @override
  State<HalamanTentang> createState() => _HalamanTentangState();
}

class _HalamanTentangState extends State<HalamanTentang> {
  dynamic _info;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadInfo();
  }

  Future<void> _loadInfo() async {
    setState(() => _loading = true);
    try {
      final res = await DioClient.instance.get('/app/info');
      if (mounted) {
        setState(() {
          _info = res.data?['data'];
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _normalizeWa(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('0')) {
      return '62${digits.substring(1)}';
    }
    return digits;
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!mounted) return;
      PopupNotifikasi.show(
        context,
        type: NotificationType.error,
        title: 'Gagal Membuka Tautan',
        message: 'Tidak dapat membuka $url di perangkat ini.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final appName = _info?['app_name']?.toString() ?? 'Smart Kasir';
    final company = _info?['company_name']?.toString() ?? 'PT Smart Kasir Indonesia';
    final version = _info?['app_version']?.toString() ?? '1.0.0';
    final webUrl = _info?['website_url']?.toString() ?? 'https://smartkasir.shop';
    final catalogUrl = _info?['catalog_url']?.toString() ?? 'https://smartkasir.shop/#katalog';
    final supportEmail = (_info?['support_email']?.toString() ?? '').trim();
    final supportWa = _normalizeWa((_info?['support_wa']?.toString() ?? '').trim());
    final faqs = (_info?['faqs'] as List<dynamic>?) ?? [];

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.smartBlue))
          : RefreshIndicator(
              onRefresh: _loadInfo,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  GlassCard(
                    child: Column(
                      children: [
                        const SmartKasirLogo(
                          iconSize: 72,
                          titleSize: 26,
                          subtitle: 'Solusi Kasir Modern untuk Bisnis Anda',
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.lightGray,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            '$appName v$version • $company',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
                          ),
                        ),
                        const SizedBox(height: 16),
                        GradientButton(
                          label: 'Kunjungi Website smartkasir.shop',
                          icon: Icons.language_rounded,
                          height: 46,
                          onPressed: () => _openUrl(webUrl),
                        ),
                        const SizedBox(height: 10),
                        GradientButton(
                          label: 'Beli Printer & Perangkat Kasir',
                          icon: Icons.print_rounded,
                          height: 46,
                          colors: const [AppColors.primaryEmerald, AppColors.iceCyan],
                          onPressed: () => _openUrl(catalogUrl),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Kontak Dukungan',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
                        ),
                        const SizedBox(height: 8),
                        if (supportWa.isNotEmpty)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const CircleAvatar(
                              backgroundColor: AppColors.successBackground,
                              child: Icon(Icons.chat_rounded, color: AppColors.primaryEmerald),
                            ),
                            title: const Text('WhatsApp Dukungan', style: TextStyle(fontWeight: FontWeight.w800)),
                            subtitle: Text('+$supportWa'),
                            trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                            onTap: () => _openUrl('https://wa.me/$supportWa?text=Halo%20Tim%20Smart%20Kasir,%20saya%20butuh%20bantuan.'),
                          ),
                        if (supportEmail.isNotEmpty)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const CircleAvatar(
                              backgroundColor: AppColors.lightGray,
                              child: Icon(Icons.email_rounded, color: AppColors.smartBlue),
                            ),
                            title: const Text('Email Dukungan', style: TextStyle(fontWeight: FontWeight.w800)),
                            subtitle: Text(supportEmail),
                            trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                            onTap: () => _openUrl('mailto:$supportEmail?subject=Bantuan%20Smart%20Kasir'),
                          ),
                        if (supportWa.isEmpty && supportEmail.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Text(
                              'Kontak dukungan belum diatur oleh admin.',
                              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Pertanyaan Umum (FAQ)',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
                        ),
                        const SizedBox(height: 8),
                        if (faqs.isEmpty) ...[
                          _faqTile(
                            'Bagaimana cara menghubungkan printer Bluetooth?',
                            'Pasangkan (pair) printer di pengaturan Bluetooth HP, lalu buka menu Printer → pilih Bluetooth → tekan Cari Perangkat → simpan & Tes Printer.',
                          ),
                          _faqTile(
                            'Kenapa halaman Kasir terkunci?',
                            'Halaman Kasir otomatis terkunci apabila masa aktif langganan habis atau shift belum dibuka. Owner dapat memperpanjang paket dari menu Langganan.',
                          ),
                          _faqTile(
                            'Apakah data transaksi aman jika internet terputus?',
                            'Setiap checkout dilengkapi Idempotency-Key sehingga sistem mengecek status transaksi secara otomatis sebelum mencoba ulang untuk mencegah transaksi ganda.',
                          ),
                        ] else
                          ...faqs.map((f) => _faqTile(
                                f['question']?.toString() ?? '-',
                                f['answer']?.toString() ?? '-',
                              )),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _faqTile(String q, String a) {
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text(q, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(a, style: const TextStyle(fontSize: 12, height: 1.5, color: AppColors.textSecondary)),
          ),
        ),
      ],
    );
  }
}
