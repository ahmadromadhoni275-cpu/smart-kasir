import 'dart:async';
import 'package:flutter/material.dart';
import '../core/services/auth_service.dart';
import '../core/theme/tema.dart';
import '../models/auth_models.dart';
import '../widgets/glass_card.dart';
import '../widgets/popup_notifikasi.dart';
import 'halaman_login.dart';
import 'halaman_pilih_cabang.dart';
import 'halaman_produk.dart';
import 'halaman_shift.dart';
import 'halaman_kasir.dart';

class HalamanBeranda extends StatefulWidget {
  final UserModel user;
  final StoreModel store;

  const HalamanBeranda({
    super.key,
    required this.user,
    required this.store,
  });

  @override
  State<HalamanBeranda> createState() => _HalamanBerandaState();
}

class _HalamanBerandaState extends State<HalamanBeranda> {
  int _selectedNav = 0;
  late DateTime _now;
  Timer? _clockTimer;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  Future<void> _logout() async {
    await AuthService().logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const HalamanLogin()),
      (_) => false,
    );
  }

  void _switchStore() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const HalamanPilihCabang()),
    );
  }

  void _onNavSelected(int index, String label) {
    setState(() => _selectedNav = index);
    if (label == 'Produk') {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => HalamanProduk(store: widget.store)),
      );
      return;
    }
    if (label == 'Shift') {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => HalamanShift(store: widget.store)),
      );
      return;
    }
    if (label == 'Kasir') {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => HalamanKasir(store: widget.store)),
      );
      return;
    }
    if (index != 0) {
      PopupNotifikasi.show(
        context,
        type: NotificationType.info,
        title: 'Modul $label',
        message: 'Halaman $label akan dihubungkan pada tahap pengembangan berikutnya.',
      );
    }
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    final s = dt.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= 700;

    return Scaffold(
      body: CrystalBackground(
        child: SafeArea(
          child: Stack(
            children: [
              Row(
                children: [
                  if (isDesktop) _buildSidebar(),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        14,
                        16,
                        isDesktop ? 24 : 100,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildTopBar(),
                          const SizedBox(height: 14),
                          _buildHeroAndClock(isDesktop),
                          const SizedBox(height: 14),
                          _buildStatGrid(isDesktop),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              if (!isDesktop)
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 10,
                  child: _buildMobileBottomNav(),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSidebar() {
    final items = const [
      (Icons.home_rounded, 'Beranda'),
      (Icons.point_of_sale_rounded, 'Kasir'),
      (Icons.inventory_2_rounded, 'Produk'),
      (Icons.access_time_filled_rounded, 'Shift'),
      (Icons.bar_chart_rounded, 'Laporan'),
      (Icons.settings_rounded, 'Pengaturan'),
    ];

    return Container(
      width: 230,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: const Border(right: BorderSide(color: AppColors.glassBorder)),
      ),
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: SmartKasirLogo(
              iconSize: 52,
              titleSize: 22,
              subtitle: 'Mudah • Cepat • Aman',
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.separated(
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 4),
              itemBuilder: (_, i) {
                final active = _selectedNav == i;
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _onNavSelected(i, items[i].$2),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      gradient: active
                          ? const LinearGradient(
                              colors: [AppColors.menuActiveStart, AppColors.menuActiveEnd],
                            )
                          : null,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          items[i].$1,
                          size: 20,
                          color: active ? AppColors.textOnPrimary : AppColors.textPrimary,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          items[i].$2,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: active ? AppColors.textOnPrimary : AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          GlassCard(
            padding: const EdgeInsets.all(12),
            borderRadius: 16,
            child: Column(
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: AppColors.lightGray,
                      child: Text(
                        widget.user.name.isNotEmpty ? widget.user.name[0].toUpperCase() : 'U',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.smartBlue,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.user.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            widget.store.role,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _logout,
                    icon: const Icon(Icons.logout_rounded, size: 16),
                    label: const Text('Keluar'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Row(
      children: [
        Expanded(
          child: GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            borderRadius: 24,
            onTap: _switchStore,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.store_rounded, size: 18, color: AppColors.smartBlue),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.store.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textSecondary),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        GlassCard(
          padding: const EdgeInsets.all(10),
          borderRadius: 22,
          onTap: _logout,
          child: const Icon(Icons.logout_rounded, size: 20, color: AppColors.textPrimary),
        ),
      ],
    );
  }

  Widget _buildHeroAndClock(bool isDesktop) {
    final heroCard = GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Selamat Datang,',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          Text(
            '${widget.user.name} 👋',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: AppColors.smartBlue,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${widget.store.businessName} • Role ${widget.store.role}',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: 210,
            child: GradientButton(
              label: 'Mulai Transaksi',
              icon: Icons.shopping_cart_checkout_rounded,
              height: 44,
              onPressed: () => _onNavSelected(1, 'Kasir'),
            ),
          ),
        ],
      ),
    );

    final clockCard = GlassCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            'Waktu Cabang',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _formatTime(_now),
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              letterSpacing: -1,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.successBackground,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              '●  Online',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryEmerald,
              ),
            ),
          ),
        ],
      ),
    );

    if (isDesktop) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: heroCard),
          const SizedBox(width: 14),
          SizedBox(width: 240, child: clockCard),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heroCard,
        const SizedBox(height: 12),
        clockCard,
      ],
    );
  }

  Widget _buildStatGrid(bool isDesktop) {
    final stats = const [
      ('Omzet Hari Ini', 'Rp 0', Icons.payments_rounded, AppColors.salesBlue),
      ('Transaksi', '0', Icons.receipt_long_rounded, AppColors.transactionGreen),
      ('Produk Terjual', '0 Item', Icons.shopping_bag_rounded, AppColors.productPurple),
      ('Laba Kotor', 'Rp 0', Icons.trending_up_rounded, AppColors.profitOrange),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: stats.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isDesktop ? 4 : 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: isDesktop ? 2.1 : 1.75,
      ),
      itemBuilder: (_, i) {
        final item = stats[i];
        return GlassCard(
          padding: const EdgeInsets.all(14),
          borderRadius: 18,
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: item.$4,
                  shape: BoxShape.circle,
                ),
                child: Icon(item.$3, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.$1,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.$2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMobileBottomNav() {
    final tabs = const [
      (Icons.home_rounded, 'Beranda'),
      (Icons.point_of_sale_rounded, 'Kasir'),
      (Icons.inventory_2_rounded, 'Produk'),
      (Icons.bar_chart_rounded, 'Laporan'),
      (Icons.menu_rounded, 'Menu'),
    ];

    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      borderRadius: 24,
      color: const Color(0xD6EBF7FF),
      child: Row(
        children: List.generate(tabs.length, (i) {
          final active = _selectedNav == i;
          return Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => _onNavSelected(i, tabs[i].$2),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  gradient: active
                      ? const LinearGradient(
                          colors: [AppColors.smartBlue, AppColors.skyBlue],
                        )
                      : null,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      tabs[i].$1,
                      size: 20,
                      color: active ? AppColors.textOnPrimary : AppColors.textSecondary,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tabs[i].$2,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: active ? AppColors.textOnPrimary : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
