import 'package:flutter/material.dart';
import '../core/network/dio_client.dart';
import '../core/services/auth_service.dart';
import '../core/theme/tema.dart';
import '../widgets/glass_card.dart';
import '../widgets/popup_notifikasi.dart';
import 'halaman_login.dart';
import 'halaman_otp.dart';

class HalamanRegistrasi extends StatefulWidget {
  const HalamanRegistrasi({super.key});

  @override
  State<HalamanRegistrasi> createState() => _HalamanRegistrasiState();
}

class _HalamanRegistrasiState extends State<HalamanRegistrasi> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _businessCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _referralCtrl = TextEditingController();
  final _authService = AuthService();
  bool _obscure = true;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _businessCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passwordCtrl.dispose();
    _referralCtrl.dispose();
    super.dispose();
  }

  void _openLogin() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (_, __, ___) => const HalamanLogin(),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    PopupNotifikasi.showLoading(
      context,
      title: 'Mendaftarkan Bisnis...',
      message: 'Menyiapkan akun pemilik dan mengirim kode OTP.',
    );

    try {
      await _authService.register(
        name: _nameCtrl.text,
        businessName: _businessCtrl.text,
        email: _emailCtrl.text,
        phone: _phoneCtrl.text,
        password: _passwordCtrl.text,
        referralCode: _referralCtrl.text,
      );
      if (!mounted) return;
      PopupNotifikasi.close(context);

      PopupNotifikasi.show(
        context,
        type: NotificationType.success,
        title: 'Registrasi Berhasil',
        message: 'Kode OTP 6 digit telah dikirim ke ${_emailCtrl.text.trim()}.',
        buttonText: 'Verifikasi OTP',
        onConfirm: () {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => HalamanOtp(email: _emailCtrl.text.trim()),
            ),
          );
        },
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.error,
        title: 'Registrasi Gagal',
        message: e.message,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 820;

    return Scaffold(
      body: CrystalBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: isWide ? 980 : 430),
                child: isWide
                    ? Row(
                        children: [
                          Expanded(child: _buildShowcasePanel()),
                          const SizedBox(width: 36),
                          SizedBox(width: 430, child: _buildRegisterCard()),
                        ],
                      )
                    : Column(
                        children: [
                          _buildRegisterCard(),
                          const SizedBox(height: 18),
                          _buildTrustPill(),
                          const SizedBox(height: 12),
                          const Text(
                            'Smart Kasir v1.0 © 2026 • All rights reserved.',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShowcasePanel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SmartKasirLogo(
          iconSize: 82,
          titleSize: 38,
          horizontal: true,
          subtitle: 'Solusi Kasir Modern untuk Bisnis Anda',
        ),
        const SizedBox(height: 28),
        GlassCard(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                'Satu Sistem untuk Semua Cabang',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Pantau omzet, shift kasir, stok barang, dan laporan laba secara real-time dengan tampilan Crystal Glass yang nyaman digunakan setiap hari.',
                style: TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _buildTrustPill(),
      ],
    );
  }

  Widget _buildRegisterCard() {
    return GlassCard(
      padding: const EdgeInsets.all(24),
      borderRadius: 26,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SmartKasirLogo(
              iconSize: 64,
              titleSize: 25,
              subtitle: 'Buat akun bisnis Smart Kasir Anda',
            ),
            const SizedBox(height: 20),
            AuthSegmentTabs(
              isLoginActive: false,
              onTapLogin: _openLogin,
              onTapRegister: () {},
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                hintText: 'Nama Lengkap Pemilik',
                prefixIcon: Icon(Icons.person_rounded, color: AppColors.textSecondary),
              ),
              validator: (v) =>
                  (v == null || v.trim().length < 2) ? 'Nama minimal 2 karakter' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _businessCtrl,
              decoration: const InputDecoration(
                hintText: 'Nama Bisnis / Toko',
                prefixIcon: Icon(Icons.storefront_rounded, color: AppColors.textSecondary),
              ),
              validator: (v) =>
                  (v == null || v.trim().length < 2) ? 'Nama bisnis wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                hintText: 'Email Aktif',
                prefixIcon: Icon(Icons.email_rounded, color: AppColors.textSecondary),
              ),
              validator: (v) =>
                  (v == null || !v.contains('@')) ? 'Email tidak valid' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                hintText: 'Nomor HP / WhatsApp',
                prefixIcon: Icon(Icons.phone_rounded, color: AppColors.textSecondary),
              ),
              validator: (v) => (v != null && v.isNotEmpty && v.length < 9)
                  ? 'Nomor HP minimal 9 digit'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _passwordCtrl,
              obscureText: _obscure,
              decoration: InputDecoration(
                hintText: 'Password (min. 8 karakter)',
                prefixIcon: const Icon(Icons.lock_rounded, color: AppColors.textSecondary),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscure ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                    color: AppColors.textSecondary,
                  ),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              validator: (v) => (v == null || v.length < 8)
                  ? 'Password minimal 8 karakter'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _referralCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                hintText: 'Kode Referral (Opsional)',
                prefixIcon: Icon(Icons.card_giftcard_rounded, color: AppColors.textSecondary),
              ),
            ),
            const SizedBox(height: 20),
            GradientButton(
              label: 'Daftar Sekarang',
              icon: Icons.how_to_reg_rounded,
              onPressed: _submit,
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Sudah punya akun? ',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
                GestureDetector(
                  onTap: _openLogin,
                  child: const Text(
                    'Masuk di sini',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.smartBlue,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrustPill() {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      borderRadius: 18,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: const [
          _TrustItem(icon: Icons.verified_user_rounded, color: AppColors.primaryEmerald, label: 'Aman'),
          _TrustItem(icon: Icons.bolt_rounded, color: AppColors.iceCyan, label: 'Cepat'),
          _TrustItem(icon: Icons.cloud_done_rounded, color: AppColors.smartBlue, label: 'Cloud SaaS'),
        ],
      ),
    );
  }
}

class _TrustItem extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  const _TrustItem({required this.icon, required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
