import 'dart:async';
import 'package:flutter/material.dart';
import '../core/services/auth_service.dart';
import '../core/services/report_service.dart';
import '../core/theme/tema.dart';
import '../models/auth_models.dart';
import '../widgets/glass_card.dart';
import '../widgets/popup_notifikasi.dart';
import 'halaman_detail_transaksi.dart';
import 'halaman_kasir.dart';
import 'halaman_laporan.dart';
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
import 'halaman_riwayat_transaksi.dart';
import 'halaman_shift.dart';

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
  final _reportService = ReportService();
  late UserModel _user;
  late StoreModel _store;
  int _selectedNav = 0;
  late DateTime _now;
  Timer? _clockTimer;

  Map<String, dynamic>? _summary;
  bool _loading = true;

  bool get _canManage => _store.role == 'OWNER' || _store.role == 'MANAGER';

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
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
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

  Future<void> _pushAndRefresh(Widget page) async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => page),
    );
    if (mounted) {
      if (result is StoreModel) {
        setState(() => _store = result);
      } else if (result is UserModel) {
        setState(() => _user = result);
      }
    }
    _loadDashboard();
  }

  void _onNavSelected(int index, String label) {
    setState(() => _selectedNav = index);
    switch (label) {
      case 'Kasir':
        _pushAndRefresh(HalamanKasir(store: _store));
        return;
      case 'Produk':
        _pushAndRefresh(HalamanProduk(store: _store));
        return;
      case 'Shift':
        _pushAndRefresh(HalamanShift(store: _store));
        return;
      case 'Laporan':
        if (!_canManage) {
          PopupNotifikasi.show(
            context,
            type: NotificationType.warning,
            title: 'Akses Terbatas',
            message: 'Laporan cabang hanya tersedia untuk OWNER dan MANAGER. Gunakan menu Shift untuk laporan shift Anda.',
          );
          return;
        }
        _pushAndRefresh(HalamanLaporan(store: _store));
        return;
      case 'Menu':
      case 'Pengaturan':
        _showMoreMenu();
        return;
    }
  }

  void _showMoreMenu() {
    final isOwner = _store.role == 'OWNER';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Menu & Pengaturan',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 10),
              ListTile(
                leading: const Icon(Icons.access_time_filled_rounded, color: AppColors.smartBlue),
                title: const Text('Shift Kasir'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pushAndRefresh(HalamanShift(store: _store));
                },
              ),
              ListTile(
                leading: const Icon(Icons.receipt_long_rounded, color: AppColors.smartBlue),
                title: const Text('Riwayat Transaksi'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pushAndRefresh(HalamanRiwayatTransaksi(store: _store));
                },
              ),
              ListTile(
                leading: const Icon(Icons.assignment_return_rounded, color: AppColors.warning),
                title: const Text('Riwayat Retur'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pushAndRefresh(HalamanRiwayatRetur(store: _store));
                },
              ),
              ListTile(
                leading: const Icon(Icons.payments_rounded, color: AppColors.primaryEmerald),
                title: const Text('Metode Pembayaran'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pushAndRefresh(HalamanMetodePembayaran(store: _store));
                },
              ),
              const Divider(),
              if (_canManage)
                ListTile(
                  leading: const Icon(Icons.store_rounded, color: AppColors.smartBlue),
                  title: const Text('Pengaturan Toko'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pushAndRefresh(HalamanPengaturanToko(store: _store));
                  },
                ),
              if (isOwner)
                ListTile(
                  leading: const Icon(Icons.tune_rounded, color: AppColors.smartBlue),
                  title: const Text('Fitur Cabang'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pushAndRefresh(HalamanPengaturanFitur(store: _store));
                  },
                ),
              if (_canManage)
                ListTile(
                  leading: const Icon(Icons.group_rounded, color: AppColors.smartBlue),
                  title: const Text('Pengguna Cabang'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pushAndRefresh(HalamanPengguna(store: _store));
                  },
                ),
              ListTile(
                leading: const Icon(Icons.print_rounded, color: AppColors.textPrimary),
                title: const Text('Pengaturan Printer (58/80 mm)'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pushAndRefresh(const HalamanPrinter());
                },
              ),
              ListTile(
                leading: const Icon(Icons.person_rounded, color: AppColors.textPrimary),
                title: const Text('Profil Saya'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pushAndRefresh(HalamanProfil(user: _user));
                },
              ),
              ListTile(
                leading: const Icon(Icons.swap_horiz_rounded, color: AppColors.textPrimary),
                title: const Text('Ganti Cabang'),
                onTap: () {
                  Navigator.pop(ctx);
                  _switchStore();
                },
              ),
              ListTile(
                leading: const Icon(Icons.logout_rounded, color: AppColors.error),
                title: const Text('Keluar', style: TextStyle(color: AppColors.error)),
                onTap: () {
                  Navigator.pop(ctx);
                  _logout();
                },
              ),
            ],
          ),
        ),
      ),
    );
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
                    child: RefreshIndicator(
                      onRefresh: _loadDashboard,
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(16, 14, 16, isDesktop ? 24 : 100),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildTopBar(),
                            const SizedBox(height: 12),
                            _buildHeroAndClock(isDesktop),
                            const SizedBox(height: 12),
                            _buildStatGrid(isDesktop),
                            const SizedBox(height: 12),
                            _buildChartCard(),
                            const SizedBox(height: 12),
                            _buildRecentTransactions(),
                          ],
                        ),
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
      decoration: const BoxDecoration(
        color: AppColors.card,
        border: Border(right: BorderSide(color: AppColors.glassBorder)),
      ),
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: SmartKasirLogo(iconSize: 52, titleSize: 22, subtitle: 'Mudah • Cepat • Aman'),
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
                          ? const LinearGradient(colors: [AppColors.menuActiveStart, AppColors.menuActiveEnd])
                          : null,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Icon(items[i].$1, size: 20, color: active ? Colors.white : AppColors.textPrimary),
                        const SizedBox(width: 12),
                        Text(items[i].$2,
                            style: TextStyle(fontWeight: FontWeight.w700, color: active ? Colors.white : AppColors.textPrimary)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          OutlinedButton.icon(
            onPressed: _logout,
            icon: const Icon(Icons.logout_rounded, size: 16),
            label: const Text('Keluar'),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    final activeShift = _summary?['active_shift'];
    return Row(
      children: [
        Expanded(
          child: GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            borderRadius: 24,
            onTap: _switchStore,
            child: Row(
              children: [
                const Icon(Icons.store_rounded, size: 18, color: AppColors.smartBlue),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _store.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                  ),
                ),
                const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textSecondary),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          borderRadius: 22,
          onTap: () => _pushAndRefresh(HalamanShift(store: _store)),
          child: Row(
            children: [
              Icon(
                Icons.circle,
                size: 10,
                color: activeShift != null ? AppColors.primaryEmerald : AppColors.warning,
              ),
              const SizedBox(width: 6),
              Text(
                activeShift != null ? 'Shift Aktif' : 'Buka Shift',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
              ),
            ],
          ),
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
          const Text('Selamat Datang,', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          Text('${_user.name} 👋',
              style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900, color: AppColors.smartBlue)),
          const SizedBox(height: 4),
          Text('${_store.businessName} • Role ${_store.role}',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
          const SizedBox(height: 14),
          SizedBox(
            width: 210,
            child: GradientButton(
              label: 'Mulai Transaksi',
              icon: Icons.shopping_cart_checkout_rounded,
              height: 44,
              onPressed: () => _pushAndRefresh(HalamanKasir(store: _store)),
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
          Text(_formatTime(_now),
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(color: AppColors.successBackground, borderRadius: BorderRadius.circular(18)),
            child: const Text('●  Online',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.primaryEmerald)),
          ),
        ],
      ),
    );

    if (isDesktop) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: heroCard),
          const SizedBox(width: 12),
          SizedBox(width: 230, child: clockCard),
        ],
      );
    }
    return Column(children: [heroCard, const SizedBox(height: 10), clockCard]);
  }

  Widget _buildStatGrid(bool isDesktop) {
    final today = Map<String, dynamic>.from((_summary?['today'] as Map?) ?? {});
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
        crossAxisCount: isDesktop ? 4 : 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: isDesktop ? 2.1 : 1.75,
      ),
      itemBuilder: (_, i) {
        final item = stats[i];
        return GlassCard(
          padding: const EdgeInsets.all(12),
          borderRadius: 18,
          child: Row(
            children: [
              CircleAvatar(radius: 20, backgroundColor: item.$4, child: Icon(item.$3, color: Colors.white, size: 19)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.$1, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
                    Text(item.$2, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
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
          const Text('Grafik Penjualan (7 Hari)',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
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
                            Text(e['label']?.toString() ?? '',
                                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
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
              const Text('Transaksi Terbaru',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
              TextButton(
                onPressed: () => _pushAndRefresh(HalamanRiwayatTransaksi(store: _store)),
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
                  title: Text(r['invoice_number']?.toString() ?? '-',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                  subtitle: Text('${r['cashier_name']} • ${r['created_at']}',
                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                  trailing: Text(_rp((r['grand_total'] as num?) ?? 0),
                      style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.smartBlue)),
                  onTap: () => _pushAndRefresh(
                    HalamanDetailTransaksi(
                      store: _store,
                      transactionId: (r['transaction_id'] as num).toInt(),
                    ),
                  ),
                )),
        ],
      ),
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
                  gradient: active ? const LinearGradient(colors: [AppColors.smartBlue, AppColors.skyBlue]) : null,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(tabs[i].$1, size: 20, color: active ? Colors.white : AppColors.textSecondary),
                    const SizedBox(height: 2),
                    Text(tabs[i].$2,
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: active ? Colors.white : AppColors.textSecondary)),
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
