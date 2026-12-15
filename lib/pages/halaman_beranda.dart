import 'dart:async';
import 'package:flutter/material.dart';
import '../core/services/auth_service.dart';
import '../core/services/device_notification_service.dart';
import '../core/services/notification_service.dart';
import '../core/services/report_service.dart';
import '../core/services/shift_service.dart';
import '../core/services/app_update_service.dart';
import '../core/theme/tema.dart';
import '../models/auth_models.dart';
import '../widgets/glass_card.dart';
import '../widgets/popup_notifikasi.dart';
import 'halaman_detail_transaksi.dart';
import 'halaman_kasir.dart';
import 'halaman_kategori.dart';
import 'halaman_laporan.dart';
import 'halaman_layanan.dart';
import 'halaman_login.dart';
import 'halaman_metode_pembayaran.dart';
import 'halaman_pengaturan_fitur.dart';
import 'halaman_pengaturan_toko.dart';
import 'halaman_pengguna.dart';
import 'halaman_pilih_cabang.dart';
import 'halaman_printer.dart';
import 'halaman_produk.dart';
import 'halaman_profil.dart';
import 'halaman_riwayat_retur.dart';
import 'halaman_riwayat_stok.dart';
import 'halaman_riwayat_transaksi.dart';
import 'halaman_shift.dart';
import 'halaman_langganan.dart';
import 'halaman_notifikasi.dart';
import 'halaman_tentang.dart';
import 'halaman_referral.dart';
import 'halaman_kasbon.dart';

class _NavMenu {
  final String id;
  final String label;
  final IconData icon;
  const _NavMenu(this.id, this.label, this.icon);
}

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
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _reportService = ReportService();
  final _shiftService = ShiftService();

  late UserModel _user;
  late StoreModel _store;
  String _activeMenuId = 'beranda';
  bool _sidebarOpen = true;
  int _unreadNotifCount = 0;

  late DateTime _now;
  Timer? _clockTimer;
  dynamic _summary;
  bool _loading = true;

  bool get _canManage => _store.role == 'OWNER' || _store.role == 'MANAGER';
  bool get _isOwner => _store.role == 'OWNER';

  List<_NavMenu> get _sidebarMenus => [
        const _NavMenu('beranda', 'Beranda', Icons.home_rounded),
        const _NavMenu('kasir', 'Kasir', Icons.point_of_sale_rounded),
        const _NavMenu('transaksi', 'Transaksi', Icons.receipt_long_rounded),
        const _NavMenu('kasbon', 'Kasbon & Piutang', Icons.account_balance_wallet_rounded),
        const _NavMenu('retur', 'Retur', Icons.assignment_return_rounded),
        const _NavMenu('shift', 'Shift Kasir', Icons.access_time_filled_rounded),
        const _NavMenu('produk', 'Produk & Stok', Icons.inventory_2_rounded),
        if (_canManage) const _NavMenu('kategori', 'Kategori', Icons.category_rounded),
        if (_store.enableServices) const _NavMenu('layanan', 'Layanan', Icons.design_services_rounded),
        if (_canManage) const _NavMenu('riwayat_stok', 'Riwayat Stok', Icons.history_rounded),
        if (_canManage) const _NavMenu('laporan', 'Laporan', Icons.bar_chart_rounded),
        if (_canManage) const _NavMenu('pembayaran', 'Metode Bayar', Icons.payments_rounded),
        if (_canManage) const _NavMenu('pengguna', 'Pengguna', Icons.group_rounded),
        if (_canManage) const _NavMenu('toko', 'Pengaturan Toko', Icons.storefront_rounded),
        if (_isOwner) const _NavMenu('fitur', 'Fitur Cabang', Icons.tune_rounded),
        if (_isOwner) const _NavMenu('langganan', 'Langganan', Icons.workspace_premium_rounded),
        if (_isOwner) const _NavMenu('referral', 'Referral & Hadiah', Icons.card_giftcard_rounded),
        const _NavMenu('notifikasi', 'Pesan', Icons.notifications_rounded),
        const _NavMenu('printer', 'Printer', Icons.print_rounded),
        const _NavMenu('profil', 'Profil Saya', Icons.person_rounded),
        const _NavMenu('tentang', 'Tentang & Bantuan', Icons.info_outline_rounded),
      ];

  @override
  void initState() {
    super.initState();
    _user = widget.user;
    _store = widget.store;
    _now = DateTime.now();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
    _loadDashboard();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      AppUpdateService.checkForUpdate(context);
      DeviceNotificationService.instance.startListening(
        context,
        onUnreadChanged: (count) {
          if (mounted && _unreadNotifCount != count) {
            setState(() => _unreadNotifCount = count);
          }
        },
        onNotificationTap: () {
          if (mounted) _selectMenu('notifikasi');
        },
      );
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    DeviceNotificationService.instance.stopListening();
    super.dispose();
  }

  Future<void> _loadDashboard() async {
    setState(() => _loading = true);
    try {
      final data = await _reportService.getDashboardSummary();
      if (mounted) {
        setState(() {
          _summary = data;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _selectMenu(String menuId, {bool closeDrawer = false}) {
    if (closeDrawer && (_scaffoldKey.currentState?.isDrawerOpen ?? false)) {
      Navigator.of(context).pop();
    }
    setState(() => _activeMenuId = menuId);
    if (menuId == 'beranda') {
      _loadDashboard();
    }
  }

  void _switchStore() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const HalamanPilihCabang()),
    );
  }

  Future<void> _prosesLogout() async {
    PopupNotifikasi.showLoading(context, title: 'Memeriksa Shift...', message: 'Memastikan tidak ada shift aktif.');
    try {
      final activeShift = await _shiftService.getActiveShift();
      if (!mounted) return;
      PopupNotifikasi.close(context);

      if (activeShift != null && activeShift.status == 'OPEN') {
        PopupNotifikasi.show(
          context,
          type: NotificationType.warning,
          title: 'Shift Masih Aktif!',
          message: 'Tutup shift Anda terlebih dahulu sebelum keluar dari aplikasi agar saldo kas tercatat rapi.',
          buttonText: 'Buka Menu Shift',
          onConfirm: () => _selectMenu('shift'),
        );
        return;
      }
    } catch (_) {
      if (mounted) PopupNotifikasi.close(context);
    }

    DeviceNotificationService.instance.stopListening();
    await AuthService().logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const HalamanLogin()),
      (_) => false,
    );
  }

  Widget _buildActivePage(bool isDesktop) {
    switch (_activeMenuId) {
      case 'kasir':
        return HalamanKasir(
          key: ValueKey('kasir_${_store.storeId}'),
          store: _store,
          onOpenSubscription: () => _selectMenu('langganan'),
        );
      case 'transaksi':
        return HalamanRiwayatTransaksi(key: ValueKey('tx_${_store.storeId}'), store: _store);
      case 'kasbon':
        return HalamanKasbon(key: ValueKey('kasbon_${_store.storeId}'), store: _store);
      case 'retur':
        return HalamanRiwayatRetur(key: ValueKey('ret_${_store.storeId}'), store: _store);
      case 'shift':
        return HalamanShift(
          key: ValueKey('shift_${_store.storeId}'),
          store: _store,
          onOpenSubscription: () => _selectMenu('langganan'),
        );
      case 'produk':
        return HalamanProduk(key: ValueKey('prod_${_store.storeId}'), store: _store);
      case 'kategori':
        return HalamanKategori(key: ValueKey('kat_${_store.storeId}'), store: _store);
      case 'layanan':
        return HalamanLayanan(key: ValueKey('lay_${_store.storeId}'), store: _store);
      case 'riwayat_stok':
        return HalamanRiwayatStok(key: ValueKey('rstok_${_store.storeId}'), store: _store);
      case 'laporan':
        return HalamanLaporan(key: ValueKey('lap_${_store.storeId}'), store: _store);
      case 'pembayaran':
        return HalamanMetodePembayaran(key: ValueKey('pm_${_store.storeId}'), store: _store);
      case 'pengguna':
        return HalamanPengguna(key: ValueKey('usr_${_store.storeId}'), store: _store);
      case 'toko':
        return HalamanPengaturanToko(
          key: ValueKey('toko_${_store.storeId}'),
          store: _store,
          onUpdated: (updated) => setState(() => _store = updated),
        );
      case 'fitur':
        return HalamanPengaturanFitur(
          key: ValueKey('fitur_${_store.storeId}'),
          store: _store,
          onUpdated: (updated) => setState(() => _store = updated),
        );
      case 'printer':
        return const HalamanPrinter();
      case 'profil':
        return HalamanProfil(
          user: _user,
          onUpdated: (updated) => setState(() => _user = updated),
        );
      case 'langganan':
        return HalamanLangganan(key: ValueKey('sub_${_store.storeId}'), store: _store);
      case 'notifikasi':
        return HalamanNotifikasi(
          onReadChanged: () async {
            final c = await NotificationService().getUnreadCount();
            if (mounted) setState(() => _unreadNotifCount = c);
          },
        );
      case 'tentang':
        return const HalamanTentang();
      case 'referral':
        return const HalamanReferral();
      case 'beranda':
      default:
        return _buildDashboardContent(isDesktop);
    }
  }

  String _rp(num v) {
    final neg = v < 0;
    final s = v.abs().toStringAsFixed(0);
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      final idx = s.length - i;
      buf.write(s[i]);
      if (idx > 1 && idx % 3 == 1) buf.write('.');
    }
    return '${neg ? '-' : ''}Rp $buf';
  }

  String _formatTime(DateTime dt) {
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}:${dt.second.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= 780;

    return Scaffold(
      key: _scaffoldKey,
      drawer: isDesktop
          ? null
          : Drawer(
              width: 265,
              backgroundColor: AppColors.background,
              child: SafeArea(child: _buildSidebarInner(isDrawer: true)),
            ),
      body: CrystalBackground(
        child: SafeArea(
          child: Stack(
            children: [
              Row(
                children: [
                  if (isDesktop)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      width: _sidebarOpen ? 240 : 0,
                      child: _sidebarOpen
                          ? Container(
                              decoration: const BoxDecoration(
                                color: AppColors.card,
                                border: Border(right: BorderSide(color: AppColors.glassBorder)),
                              ),
                              child: _buildSidebarInner(isDrawer: false),
                            )
                          : const SizedBox.shrink(),
                    ),
                  Expanded(
                    child: Column(
                      children: [
                        _buildPersistentHeader(isDesktop),
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(bottom: isDesktop ? 0 : 78),
                            child: _buildActivePage(isDesktop),
                          ),
                        ),
                      ],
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

  Widget _buildPersistentHeader(bool isDesktop) {
    final activeShift = _summary?['active_shift'];
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      child: Row(
        children: [
          GlassCard(
            padding: const EdgeInsets.all(10),
            borderRadius: 16,
            onTap: () {
              if (isDesktop) {
                setState(() => _sidebarOpen = !_sidebarOpen);
              } else {
                _scaffoldKey.currentState?.openDrawer();
              }
            },
            child: Icon(
              isDesktop && _sidebarOpen ? Icons.menu_open_rounded : Icons.menu_rounded,
              size: 22,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              borderRadius: 20,
              onTap: _switchStore,
              child: Row(
                children: [
                  const Icon(Icons.store_rounded, size: 17, color: AppColors.smartBlue),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _store.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                    ),
                  ),
                  const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: AppColors.textSecondary),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            borderRadius: 20,
            onTap: () => _selectMenu('shift'),
            child: Row(
              children: [
                Icon(
                  Icons.circle,
                  size: 9,
                  color: activeShift != null ? AppColors.primaryEmerald : AppColors.warning,
                ),
                const SizedBox(width: 5),
                Text(
                  activeShift != null ? 'Shift Aktif' : 'Buka Shift',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebarInner({required bool isDrawer}) {
    final menus = _sidebarMenus;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: SmartKasirLogo(iconSize: 50, titleSize: 21, subtitle: 'Mudah • Cepat • Aman'),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.separated(
              itemCount: menus.length,
              separatorBuilder: (_, __) => const SizedBox(height: 4),
              itemBuilder: (_, i) {
                final m = menus[i];
                final active = _activeMenuId == m.id;
                final showBadge = m.id == 'notifikasi' && _unreadNotifCount > 0;
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _selectMenu(m.id, closeDrawer: isDrawer),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                    decoration: BoxDecoration(
                      gradient: active
                          ? const LinearGradient(colors: [AppColors.menuActiveStart, AppColors.menuActiveEnd])
                          : null,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Icon(m.icon, size: 19, color: active ? Colors.white : AppColors.textPrimary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            m.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                              color: active ? Colors.white : AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (showBadge)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: active ? Colors.white : AppColors.error,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              _unreadNotifCount > 99 ? '99+' : '$_unreadNotifCount',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: active ? AppColors.smartBlue : Colors.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          GlassCard(
            padding: const EdgeInsets.all(10),
            borderRadius: 16,
            child: Column(
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: AppColors.lightGray,
                      child: Text(
                        _user.name.isNotEmpty ? _user.name[0].toUpperCase() : 'U',
                        style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.smartBlue),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _user.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                          ),
                          Text(_store.role, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _prosesLogout,
                    icon: const Icon(Icons.logout_rounded, size: 16, color: AppColors.error),
                    label: const Text('Keluar', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardContent(bool isDesktop) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final contentWidth = constraints.maxWidth;
        final statCols = contentWidth >= 880 ? 4 : 2;
        final heroWide = contentWidth >= 560;

        return RefreshIndicator(
          onRefresh: _loadDashboard,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeroAndClock(heroWide),
                const SizedBox(height: 12),
                _buildStatGrid(statCols),
                const SizedBox(height: 12),
                _buildChartCard(),
                const SizedBox(height: 12),
                _buildRecentTransactions(),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeroAndClock(bool heroWide) {
    final heroCard = GlassCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Selamat Datang,', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          Text(
            '${_user.name} 👋',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.smartBlue),
          ),
          const SizedBox(height: 4),
          Text(
            '${_store.businessName} • Role ${_store.role}',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: 205,
            child: GradientButton(
              label: 'Mulai Transaksi',
              icon: Icons.shopping_cart_checkout_rounded,
              height: 44,
              onPressed: () => _selectMenu('kasir'),
            ),
          ),
        ],
      ),
    );

    final clockCard = GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Waktu Cabang', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
          const SizedBox(height: 4),
          Text(
            _formatTime(_now),
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(color: AppColors.successBackground, borderRadius: BorderRadius.circular(18)),
            child: const Text(
              '●  Online',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.primaryEmerald),
            ),
          ),
        ],
      ),
    );

    if (heroWide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: heroCard),
          const SizedBox(width: 12),
          SizedBox(width: 215, child: clockCard),
        ],
      );
    }
    return Column(children: [heroCard, const SizedBox(height: 10), clockCard]);
  }

  Widget _buildStatGrid(int cols) {
    final today = _summary != null && _summary['today'] != null ? _summary['today'] : {};
    final omzet = (today['omzet'] as num?) ?? 0;
    final txCount = (today['transaction_count'] as num?) ?? 0;
    final itemsSold = (today['items_sold'] as num?) ?? 0;
    final profit = today['gross_profit'] as num?;

    final stats = [
      ('Omzet Hari Ini', _loading ? '...' : _rp(omzet), Icons.payments_rounded, AppColors.salesBlue),
      ('Transaksi', _loading ? '...' : '$txCount', Icons.receipt_long_rounded, AppColors.transactionGreen),
      ('Produk Terjual', _loading ? '...' : '$itemsSold Item', Icons.shopping_bag_rounded, AppColors.productPurple),
      ('Laba Kotor', _loading ? '...' : (profit != null ? _rp(profit) : 'Terkunci'), Icons.trending_up_rounded, AppColors.profitOrange),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: stats.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: cols,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        mainAxisExtent: 86,
      ),
      itemBuilder: (_, i) {
        final item = stats[i];
        return GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          borderRadius: 18,
          child: Row(
            children: [
              CircleAvatar(radius: 19, backgroundColor: item.$4, child: Icon(item.$3, color: Colors.white, size: 18)),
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
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.$2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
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

  Widget _buildChartCard() {
    final raw = (_summary?['sales_chart'] as List<dynamic>?) ?? [];
    final maxVal = raw.fold<double>(
      1,
      (m, e) => ((e['total'] as num?)?.toDouble() ?? 0) > m ? (e['total'] as num).toDouble() : m,
    );

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Grafik Penjualan (7 Hari)',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 120,
            child: raw.isEmpty
                ? const Center(child: Text('Belum ada data grafik'))
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: raw.map((e) {
                      final total = (e['total'] as num?)?.toDouble() ?? 0;
                      final ratio = (total / maxVal).clamp(0.06, 1.0);
                      return Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: FractionallySizedBox(
                                  heightFactor: ratio,
                                  child: Container(
                                    width: 22,
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        begin: Alignment.bottomCenter,
                                        end: Alignment.topCenter,
                                        colors: [AppColors.smartBlue, AppColors.iceCyan],
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              e['label']?.toString() ?? '',
                              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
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
  }

  Widget _buildRecentTransactions() {
    final recent = (_summary?['recent_transactions'] as List<dynamic>?) ?? [];
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Transaksi Terbaru',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
              ),
              TextButton(
                onPressed: () => _selectMenu('transaksi'),
                child: const Text('Lihat Semua →'),
              ),
            ],
          ),
          if (recent.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: Text('Belum ada transaksi di cabang ini')),
            )
          else
            ...recent.map((r) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    r['invoice_number']?.toString() ?? '-',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                  subtitle: Text(
                    '${r['cashier_name']} • ${r['created_at']}',
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                  trailing: Text(
                    _rp((r['grand_total'] as num?) ?? 0),
                    style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.smartBlue),
                  ),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => HalamanDetailTransaksi(
                          store: _store,
                          transactionId: (r['transaction_id'] as num).toInt(),
                        ),
                      ),
                    );
                  },
                )),
        ],
      ),
    );
  }

  Widget _buildMobileBottomNav() {
    final tabs = _store.role == 'KASIR'
        ? const [
            _NavMenu('beranda', 'Beranda', Icons.home_rounded),
            _NavMenu('kasir', 'Kasir', Icons.point_of_sale_rounded),
            _NavMenu('transaksi', 'Transaksi', Icons.receipt_long_rounded),
            _NavMenu('shift', 'Shift', Icons.access_time_filled_rounded),
            _NavMenu('drawer', 'Menu', Icons.menu_rounded),
          ]
        : const [
            _NavMenu('beranda', 'Beranda', Icons.home_rounded),
            _NavMenu('kasir', 'Kasir', Icons.point_of_sale_rounded),
            _NavMenu('produk', 'Produk', Icons.inventory_2_rounded),
            _NavMenu('laporan', 'Laporan', Icons.bar_chart_rounded),
            _NavMenu('drawer', 'Menu', Icons.menu_rounded),
          ];

    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      borderRadius: 24,
      color: const Color(0xD6EBF7FF),
      child: Row(
        children: tabs.map((t) {
          final active = _activeMenuId == t.id;
          return Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                if (t.id == 'drawer') {
                  _scaffoldKey.currentState?.openDrawer();
                } else {
                  _selectMenu(t.id);
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  gradient: active ? const LinearGradient(colors: [AppColors.smartBlue, AppColors.skyBlue]) : null,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(t.icon, size: 20, color: active ? Colors.white : AppColors.textSecondary),
                    const SizedBox(height: 2),
                    Text(
                      t.label,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: active ? Colors.white : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
