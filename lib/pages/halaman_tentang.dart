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

  static const List<List<String>> _defaultFaqs = [
    [
      'Bagaimana cara menghubungkan printer Bluetooth, WiFi/LAN, atau USB OTG?',
      'Buka menu Printer lalu pilih jenis koneksi:\n• Bluetooth: pasangkan (pair) printer di pengaturan Bluetooth HP, tekan Cari Perangkat, pilih printer, lalu Simpan & Tes Printer.\n• WiFi / LAN: masukkan alamat IP:Port printer (contoh 192.168.1.50:9100), pilih ukuran kertas 58mm/80mm, lalu Tes Printer.\n• USB OTG: sambungkan kabel OTG, pilih mode USB OTG, lalu pilih printer pada dialog cetak Android.',
    ],
    [
      'Kenapa halaman Kasir terkunci?',
      'Halaman Kasir otomatis terkunci apabila masa aktif langganan habis atau shift kasir belum dibuka. Buka shift terlebih dahulu di tombol Buka Shift, atau perpanjang paket melalui menu Langganan (khusus Owner).',
    ],
    [
      'Bagaimana cara buka/tutup shift dan cetak laporan shift?',
      'Tekan tombol Buka Shift di pojok kanan atas dan masukkan modal awal kasir. Setelah selesai bertugas, buka menu Shift Kasir → Tutup Shift → masukkan jumlah kas fisik di laci. Setelah ditutup, ringkasan kas & pembayaran langsung bisa dicetak ke printer aktif atau disimpan ke PDF.',
    ],
    [
      'Bagaimana cara memproses retur sebagian atau penuh?',
      'Buka menu Transaksi → pilih invoice yang ingin diretur → tekan Proses Retur Sebagian / Penuh (khusus Owner & Manager). Pilih item dan jumlah yang diretur beserta metode refund. Stok produk dan kas tunai akan otomatis disesuaikan, serta status transaksi berubah menjadi Retur Sebagian atau Diretur Penuh.',
    ],
    [
      'Bagaimana cara mencetak laporan penjualan lengkap atau simpan ke PDF?',
      'Buka menu Laporan → pilih periode (Hari Ini, Kemarin, 7 Hari, 30 Hari, atau pilih tanggal bebas) → tekan ikon Cetak di pojok kanan atas. Anda bisa mencetak langsung ke printer thermal aktif (58mm/80mm) atau menyimpan laporan tabel lengkap dalam format PDF A4.',
    ],
    [
      'Bagaimana cara menambah cabang baru dan akun Kasir / Manager?',
      'Owner dapat menambah cabang baru sesuai kuota paket langganan, lalu menambahkan akun staf (role MANAGER atau KASIR) di menu Pengguna. Setiap staf hanya dapat mengakses cabang dan fitur sesuai hak akses yang diberikan.',
    ],
    [
      'Bagaimana cara mengubah nama bisnis, alamat, dan tulisan footer di struk?',
      'Buka menu Pengaturan Toko untuk memperbarui nama bisnis, nama cabang, alamat, nomor telepon, dan pesan footer struk. Perubahan otomatis diterapkan pada struk kasir berikutnya.',
    ],
    [
      'Bagaimana cara perpanjang langganan dan cek status pembayaran?',
      'Masuk ke menu Langganan → pilih paket yang diinginkan → transfer sesuai nominal dan unggah bukti pembayaran. Status pembayaran (Menunggu, Disetujui, atau Ditolak beserta alasannya) dapat dipantau langsung pada bagian Riwayat Langganan & notifikasi aplikasi.',
    ],
    [
      'Bagaimana cara kerja Program Referral & klaim hadiah?',
      'Buka menu Referral & Hadiah lalu bagikan kode referral Anda. Setiap teman yang mendaftar dengan kode Anda dan mengaktifkan langganan akan dihitung sebagai referral aktif. Setelah mencapai target tier, Anda bisa langsung mengklaim hadiah bonus masa aktif maupun hadiah fisik.',
    ],
    [
      'Apakah data transaksi aman jika internet terputus saat checkout?',
      'Ya. Setiap transaksi checkout dilengkapi Idempotency-Key sehingga sistem memeriksa status transaksi terlebih dahulu sebelum mencoba ulang, mencegah terjadinya transaksi atau pemotongan stok ganda.',
    ],
  ];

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

  List<List<String>> _buildMergedFaqs(List<dynamic> serverFaqs) {
    final List<List<String>> merged = [];
    final Set<String> seen = {};

    for (final f in serverFaqs) {
      if (f is Map) {
        final q = (f['question']?.toString() ?? '').trim();
        final a = (f['answer']?.toString() ?? '').trim();
        if (q.isNotEmpty && a.isNotEmpty) {
          seen.add(q.toLowerCase());
          merged.add([q, a]);
        }
      }
    }

    for (final item in _defaultFaqs) {
      final key = item[0].toLowerCase();
      if (!seen.contains(key)) {
        seen.add(key);
        merged.add(item);
      }
    }

    return merged;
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
    final serverFaqs = (_info?['faqs'] as List<dynamic>?) ?? [];
    final allFaqs = _buildMergedFaqs(serverFaqs);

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
                        ...allFaqs.map((f) => _faqTile(f[0], f[1])),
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
