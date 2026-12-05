import 'package:flutter/material.dart';
import '../core/network/dio_client.dart';
import '../core/services/settings_service.dart';
import '../core/theme/tema.dart';
import '../models/auth_models.dart';
import '../widgets/glass_card.dart';
import '../widgets/popup_notifikasi.dart';

class HalamanPengaturanFitur extends StatefulWidget {
  final StoreModel store;
  final ValueChanged<StoreModel>? onUpdated;
  const HalamanPengaturanFitur({super.key, required this.store, this.onUpdated});

  @override
  State<HalamanPengaturanFitur> createState() => _HalamanPengaturanFiturState();
}

class _HalamanPengaturanFiturState extends State<HalamanPengaturanFitur> {
  final _service = SettingsService();
  late bool _products;
  late bool _services;
  late bool _tableNumber;
  late bool _orderType;

  @override
  void initState() {
    super.initState();
    _products = widget.store.enableProducts;
    _services = widget.store.enableServices;
    _tableNumber = widget.store.enableTableNumber;
    _orderType = widget.store.enableOrderType;
  }

  Future<void> _save() async {
    PopupNotifikasi.showLoading(context, title: 'Menyimpan Fitur...');
    try {
      final updated = await _service.updateStoreFeatures(
        enableProducts: _products,
        enableServices: _services,
        enableTableNumber: _tableNumber,
        enableOrderType: _orderType,
      );
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.success,
        title: 'Fitur Diperbarui',
        message: 'Pengaturan fitur cabang berhasil disimpan.',
        onConfirm: () {
          if (widget.onUpdated != null) {
            widget.onUpdated!(updated);
          } else if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop(updated);
          }
        },
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(context, type: NotificationType.error, title: 'Gagal', message: e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Fitur Cabang', style: TextStyle(fontWeight: FontWeight.w800))),
      body: CrystalBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              GlassCard(
                child: Column(
                  children: [
                    SwitchListTile(
                      activeColor: AppColors.primaryEmerald,
                      title: const Text('Aktifkan Modul Produk'),
                      value: _products,
                      onChanged: (v) => setState(() => _products = v),
                    ),
                    SwitchListTile(
                      activeColor: AppColors.primaryEmerald,
                      title: const Text('Aktifkan Modul Layanan / Jasa'),
                      subtitle: const Text('Item layanan tidak memotong stok produk'),
                      value: _services,
                      onChanged: (v) => setState(() => _services = v),
                    ),
                    SwitchListTile(
                      activeColor: AppColors.primaryEmerald,
                      title: const Text('Aktifkan Nomor Meja'),
                      subtitle: const Text('Untuk pesanan Dine-In'),
                      value: _tableNumber,
                      onChanged: (v) => setState(() => _tableNumber = v),
                    ),
                    SwitchListTile(
                      activeColor: AppColors.primaryEmerald,
                      title: const Text('Aktifkan Pilihan Dine-In / Takeaway'),
                      value: _orderType,
                      onChanged: (v) => setState(() => _orderType = v),
                    ),
                    const SizedBox(height: 16),
                    GradientButton(label: 'Simpan Fitur', icon: Icons.check_rounded, onPressed: _save),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
