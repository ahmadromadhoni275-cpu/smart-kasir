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
  final _authService = AuthService();
  bool _obscure = true;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _businessCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passwordCtrl.dispose();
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
    return Scaffold(
      body: CrystalBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: GlassCard(
                  padding: const EdgeInsets.all(24),
                  borderRadius: 26,
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SmartKasirLogo(
                          iconSize: 58,
                          titleSize: 24,
                          subtitle: 'Buat akun bisnis Smart Kasir Anda',
                        ),
                        const SizedBox(height: 18),
                        AuthSegmentTabs(
                          isLoginActive: false,
                          onTapLogin: _openLogin,
                          onTapRegister: () {},
                        ),
                        const SizedBox(height: 18),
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
                        const SizedBox(height: 20),
                        GradientButton(
                          label: 'Daftar Sekarang',
                          icon: Icons.how_to_reg_rounded,
                          onPressed: _submit,
                        ),
                        const SizedBox(height: 14),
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
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
