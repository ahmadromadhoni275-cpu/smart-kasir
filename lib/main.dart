import 'package:flutter/material.dart';
import 'core/services/app_update_service.dart';
import 'core/services/auth_service.dart';
import 'core/services/permission_service.dart';
import 'core/services/store_service.dart';
import 'core/storage/session_storage.dart';
import 'core/theme/tema.dart';
import 'pages/halaman_beranda.dart';
import 'pages/halaman_login.dart';
import 'pages/halaman_pilih_cabang.dart';
import 'widgets/glass_card.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SmartKasirApp());
}

class SmartKasirApp extends StatelessWidget {
  const SmartKasirApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Kasir',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.crystalGlassTheme,
      home: const SplashScreen(),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  final _authService = AuthService();
  final _storeService = StoreService();
  late final AnimationController _animCtrl;
  late final Animation<double> _scaleAnim;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _scaleAnim = Tween<double>(begin: 0.86, end: 1.0).animate(
      CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutBack),
    );
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _animCtrl.forward();
    _checkSession();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  Future<void> _checkSession() async {
    await PermissionService.requestInitialPermissions();
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;

    // Cek pembaruan langsung saat APK dibuka (sebelum masuk Login / Beranda)
    await AppUpdateService.checkForUpdate(context);
    if (!mounted) return;

    final token = await SessionStorage.getToken();

    if (token == null || token.isEmpty) {
      _goTo(const HalamanLogin());
      return;
    }

    try {
      final session = await _authService.me();
      final savedStore = await SessionStorage.getActiveStore();

      if (session.stores.isEmpty) {
        _goTo(HalamanPilihCabang(initialStores: session.stores));
        return;
      }

      if (session.stores.length == 1) {
        final selected = await _storeService.selectStore(session.stores.first.storeId);
        _goTo(HalamanBeranda(user: session.user, store: selected));
        return;
      }

      if (savedStore != null &&
          session.stores.any((s) => s.storeId == savedStore.storeId)) {
        final selected = await _storeService.selectStore(savedStore.storeId);
        _goTo(HalamanBeranda(user: session.user, store: selected));
        return;
      }

      _goTo(HalamanPilihCabang(initialStores: session.stores));
    } catch (_) {
      await SessionStorage.clearAll();
      _goTo(const HalamanLogin());
    }
  }

  void _goTo(Widget page) {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 320),
        pageBuilder: (_, __, ___) => page,
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CrystalBackground(
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(),
              FadeTransition(
                opacity: _fadeAnim,
                child: ScaleTransition(
                  scale: _scaleAnim,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: GlassCard(
                      padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 34),
                      borderRadius: 28,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SmartKasirLogo(
                            iconSize: 88,
                            titleSize: 30,
                            subtitle: 'Solusi Kasir Modern untuk Bisnis Anda',
                          ),
                          const SizedBox(height: 26),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: const SizedBox(
                              width: 170,
                              child: LinearProgressIndicator(
                                minHeight: 5,
                                backgroundColor: AppColors.border,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  AppColors.smartBlue,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Memvalidasi sesi...',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const Spacer(),
              const Padding(
                padding: EdgeInsets.only(bottom: 18),
                child: Text(
                  'Smart Kasir v1.0 © 2026',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
