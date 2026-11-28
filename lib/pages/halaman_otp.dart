import 'dart:async';
import 'package:flutter/material.dart';
import '../core/network/dio_client.dart';
import '../core/services/auth_service.dart';
import '../core/services/store_service.dart';
import '../core/theme/tema.dart';
import '../widgets/glass_card.dart';
import '../widgets/popup_notifikasi.dart';
import 'halaman_beranda.dart';
import 'halaman_pilih_cabang.dart';

class HalamanOtp extends StatefulWidget {
  final String email;
  const HalamanOtp({super.key, required this.email});

  @override
  State<HalamanOtp> createState() => _HalamanOtpState();
}

class _HalamanOtpState extends State<HalamanOtp> {
  final _otpCtrl = TextEditingController();
  final _authService = AuthService();
  final _storeService = StoreService();
  Timer? _timer;
  int _secondsLeft = 60;

  @override
  void initState() {
    super.initState();
    _startCooldown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpCtrl.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _secondsLeft = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_secondsLeft <= 1) {
        t.cancel();
        if (mounted) setState(() => _secondsLeft = 0);
      } else {
        if (mounted) setState(() => _secondsLeft--);
      }
    });
  }

  Future<void> _verify() async {
    final otp = _otpCtrl.text.trim();
    if (otp.length != 6) {
      PopupNotifikasi.show(
        context,
        type: NotificationType.warning,
        title: 'OTP Belum Lengkap',
        message: 'Masukkan 6 digit kode OTP yang dikirim ke email Anda.',
      );
      return;
    }

    PopupNotifikasi.showLoading(context, title: 'Memverifikasi OTP...');

    try {
      final session = await _authService.verifyOtp(email: widget.email, otp: otp);
      if (!mounted) return;
      PopupNotifikasi.close(context);

      PopupNotifikasi.show(
        context,
        type: NotificationType.success,
        title: 'Akun Aktif',
        message: 'Email berhasil diverifikasi. Selamat datang di Smart Kasir!',
        buttonText: 'Lanjutkan',
        onConfirm: () async {
          if (session.stores.length == 1) {
            final selected = await _storeService.selectStore(session.stores.first.storeId);
            if (!mounted) return;
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(
                builder: (_) => HalamanBeranda(user: session.user, store: selected),
              ),
              (_) => false,
            );
          } else {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(
                builder: (_) => HalamanPilihCabang(initialStores: session.stores),
              ),
              (_) => false,
            );
          }
        },
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.error,
        title: 'Verifikasi Gagal',
        message: e.message,
      );
    }
  }

  Future<void> _resend() async {
    if (_secondsLeft > 0) return;
    PopupNotifikasi.showLoading(context, title: 'Mengirim Ulang OTP...');
    try {
      await _authService.resendOtp(email: widget.email);
      if (!mounted) return;
      PopupNotifikasi.close(context);
      _startCooldown();
      PopupNotifikasi.show(
        context,
        type: NotificationType.info,
        title: 'OTP Terkirim',
        message: 'Silakan periksa kotak masuk atau folder spam email Anda.',
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.error,
        title: 'Gagal Mengirim OTP',
        message: e.message,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Verifikasi OTP')),
      body: CrystalBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(Icons.mark_email_read_outlined,
                          size: 54, color: AppColors.smartBlue),
                      const SizedBox(height: 12),
                      const Text(
                        'Masukkan Kode OTP',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Kode 6 digit dikirim ke ${widget.email}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                      ),
                      const SizedBox(height: 22),
                      TextField(
                        controller: _otpCtrl,
                        maxLength: 6,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 26,
                          letterSpacing: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                        decoration: const InputDecoration(
                          counterText: '',
                          hintText: '000000',
                        ),
                      ),
                      const SizedBox(height: 18),
                      ElevatedButton(
                        onPressed: _verify,
                        child: const Text('Verifikasi'),
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: _secondsLeft == 0 ? _resend : null,
                        child: Text(
                          _secondsLeft > 0
                              ? 'Kirim ulang OTP dalam ${_secondsLeft}d'
                              : 'Kirim Ulang Kode OTP',
                        ),
                      ),
                    ],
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
