import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/network/dio_client.dart';
import '../core/services/app_update_service.dart';
import '../core/services/auth_service.dart';
import '../core/services/store_service.dart';
import '../core/theme/tema.dart';
import '../widgets/glass_card.dart';
import '../widgets/popup_notifikasi.dart';
import 'halaman_beranda.dart';
import 'halaman_otp.dart';
import 'halaman_pilih_cabang.dart';
import 'halaman_registrasi.dart';

class HalamanLogin extends StatefulWidget {
  const HalamanLogin({super.key});

  @override
  State<HalamanLogin> createState() => _HalamanLoginState();
}

class _HalamanLoginState extends State<HalamanLogin> {
  static const _rememberEmailKey = 'remembered_email';

  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _authService = AuthService();
  final _storeService = StoreService();
  bool _obscure = true;
  bool _rememberMe = true;

  @override
  void initState() {
    super.initState();
    _loadRememberedEmail();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AppUpdateService.checkForUpdate(context);
    });
  }

  Future<void> _loadRememberedEmail() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_rememberEmailKey);
    if (saved != null && saved.isNotEmpty && mounted) {
      setState(() {
        _emailCtrl.text = saved;
        _rememberMe = true;
      });
    }
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    PopupNotifikasi.showLoading(
      context,
      title: 'Masuk...',
      message: 'Memverifikasi akun Smart Kasir Anda.',
    );

    try {
      final session = await _authService.login(
        email: _emailCtrl.text,
        password: _passwordCtrl.text,
      );

      final prefs = await SharedPreferences.getInstance();
      if (_rememberMe) {
        await prefs.setString(_rememberEmailKey, _emailCtrl.text.trim());
      } else {
        await prefs.remove(_rememberEmailKey);
      }

      if (!mounted) return;
      PopupNotifikasi.close(context);

      if (session.stores.length == 1) {
        final selected = await _storeService.selectStore(session.stores.first.storeId);
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => HalamanBeranda(user: session.user, store: selected),
          ),
        );
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => HalamanPilihCabang(initialStores: session.stores),
          ),
        );
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      PopupNotifikasi.close(context);

      if (e.errorCode == 'EMAIL_UNVERIFIED') {
        PopupNotifikasi.show(
          context,
          type: NotificationType.warning,
          title: 'Verifikasi Diperlukan',
          message: e.message,
          buttonText: 'Masukkan OTP',
          onConfirm: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => HalamanOtp(email: _emailCtrl.text.trim()),
              ),
            );
          },
        );
        return;
      }

      PopupNotifikasi.show(
        context,
        type: NotificationType.error,
        title: 'Gagal Masuk',
        message: e.message,
      );
    }
  }

  void _openRegister() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (_, __, ___) => const HalamanRegistrasi(),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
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
                          SizedBox(width: 430, child: _buildLoginCard()),
                        ],
                      )
                    : Column(
                        children: [
                          _buildLoginCard(),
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

  Widget _buildLoginCard() {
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
              subtitle: 'Masuk ke akun Anda untuk melanjutkan',
            ),
            const SizedBox(height: 20),
            AuthSegmentTabs(
              isLoginActive: true,
              onTapLogin: () {},
              onTapRegister: _openRegister,
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                hintText: 'Email',
                prefixIcon: Icon(Icons.email_rounded, color: AppColors.textSecondary),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Email wajib diisi';
                if (!v.contains('@')) return 'Format email tidak valid';
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _passwordCtrl,
              obscureText: _obscure,
              decoration: InputDecoration(
                hintText: 'Password',
                prefixIcon: const Icon(Icons.lock_rounded, color: AppColors.textSecondary),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscure ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                    color: AppColors.textSecondary,
                  ),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'Password wajib diisi' : null,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Checkbox(
                  value: _rememberMe,
                  activeColor: AppColors.smartBlue,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                  onChanged: (val) => setState(() => _rememberMe = val ?? true),
                ),
                const Text(
                  'Ingat Saya',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () {
                    PopupNotifikasi.show(
                      context,
                      type: NotificationType.info,
                      title: 'Lupa Password',
                      message: 'Hubungi pemilik toko atau gunakan fitur reset password melalui email terdaftar.',
                    );
                  },
                  child: const Text(
                    'Lupa Password?',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.smartBlue,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            GradientButton(
              label: 'Masuk',
              icon: Icons.login_rounded,
              onPressed: _submit,
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Belum punya akun? ',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
                GestureDetector(
                  onTap: _openRegister,
                  child: const Text(
                    'Daftar sekarang',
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
