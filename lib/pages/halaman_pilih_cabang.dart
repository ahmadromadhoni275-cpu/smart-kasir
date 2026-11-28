import 'package:flutter/material.dart';
import '../core/network/dio_client.dart';
import '../core/services/auth_service.dart';
import '../core/services/store_service.dart';
import '../core/storage/session_storage.dart';
import '../core/theme/tema.dart';
import '../models/auth_models.dart';
import '../widgets/glass_card.dart';
import '../widgets/popup_notifikasi.dart';
import 'halaman_beranda.dart';
import 'halaman_login.dart';

class HalamanPilihCabang extends StatefulWidget {
  final List<StoreModel>? initialStores;
  const HalamanPilihCabang({super.key, this.initialStores});

  @override
  State<HalamanPilihCabang> createState() => _HalamanPilihCabangState();
}

class _HalamanPilihCabangState extends State<HalamanPilihCabang> {
  final _storeService = StoreService();
  final _authService = AuthService();

  List<StoreModel> _stores = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.initialStores != null) {
      _stores = widget.initialStores!;
      _loading = false;
    } else {
      _loadStores();
    }
  }

  Future<void> _loadStores() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _storeService.getStores();
      if (!mounted) return;
      setState(() {
        _stores = result;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _select(StoreModel store) async {
    PopupNotifikasi.showLoading(context, title: 'Membuka Cabang...', message: store.name);
    try {
      final validated = await _storeService.selectStore(store.storeId);
      final user = await SessionStorage.getUser();
      if (!mounted) return;
      PopupNotifikasi.close(context);

      if (user == null) {
        await _logout();
        return;
      }

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => HalamanBeranda(user: user, store: validated),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.error,
        title: 'Akses Ditolak',
        message: e.message,
      );
    }
  }

  Future<void> _logout() async {
    await _authService.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const HalamanLogin()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Pilih Cabang'),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout_rounded),
            onPressed: _logout,
          ),
        ],
      ),
      body: CrystalBackground(
        child: SafeArea(
          child: _buildBody(),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.smartBlue),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: GlassCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off_rounded, size: 48, color: AppColors.error),
                const SizedBox(height: 12),
                Text(_error!, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                ElevatedButton(onPressed: _loadStores, child: const Text('Coba Lagi')),
              ],
            ),
          ),
        ),
      );
    }

    if (_stores.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: GlassCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.store_mall_directory_outlined,
                    size: 48, color: AppColors.textSecondary),
                const SizedBox(height: 12),
                const Text(
                  'Belum ada cabang aktif yang terhubung ke akun Anda.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 16),
                ElevatedButton(onPressed: _loadStores, child: const Text('Muat Ulang')),
              ],
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadStores,
      child: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: _stores.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final s = _stores[index];
          return GlassCard(
            padding: const EdgeInsets.all(16),
            onTap: () => _select(s),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.lightGray,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.store_rounded, color: AppColors.smartBlue),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        s.address?.isNotEmpty == true ? s.address! : s.businessName,
                        style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: s.role == 'OWNER'
                        ? AppColors.successBackground
                        : AppColors.lightGray,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    s.role,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: s.role == 'OWNER'
                          ? AppColors.primaryEmerald
                          : AppColors.smartBlue,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
