import 'package:flutter/material.dart';
import '../core/network/dio_client.dart';
import '../core/services/settings_service.dart';
import '../models/auth_models.dart';
import '../widgets/glass_card.dart';
import '../widgets/popup_notifikasi.dart';

class HalamanPengaturanToko extends StatefulWidget {
  final StoreModel store;
  final ValueChanged<StoreModel>? onUpdated;
  const HalamanPengaturanToko({super.key, required this.store, this.onUpdated});

  @override
  State<HalamanPengaturanToko> createState() => _HalamanPengaturanTokoState();
}

class _HalamanPengaturanTokoState extends State<HalamanPengaturanToko> {
  final _service = SettingsService();
  late final TextEditingController _businessCtrl;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _footerCtrl;

  bool get _isOwner => widget.store.role == 'OWNER';

  @override
  void initState() {
    super.initState();
    _businessCtrl = TextEditingController(text: widget.store.businessName);
    _nameCtrl = TextEditingController(text: widget.store.name);
    _addressCtrl = TextEditingController(text: widget.store.address ?? '');
    _phoneCtrl = TextEditingController(text: widget.store.phone ?? '');
    _footerCtrl = TextEditingController(text: widget.store.receiptFooter ?? '');
  }

  @override
  void dispose() {
    _businessCtrl.dispose();
    _nameCtrl.dispose();
    _addressCtrl.dispose();
    _phoneCtrl.dispose();
    _footerCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().length < 2) return;
    if (_isOwner && _businessCtrl.text.trim().length < 2) return;

    PopupNotifikasi.showLoading(context, title: 'Menyimpan Pengaturan...');
    try {
      final updated = await _service.updateStoreInfo(
        businessName: _isOwner ? _businessCtrl.text.trim() : null,
        name: _nameCtrl.text.trim(),
        address: _addressCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        receiptFooter: _footerCtrl.text.trim(),
      );
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.success,
        title: 'Tersimpan',
        message: 'Informasi bisnis, cabang & footer struk berhasil diperbarui.',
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
      appBar: AppBar(title: const Text('Pengaturan Toko', style: TextStyle(fontWeight: FontWeight.w800))),
      body: CrystalBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_isOwner) ...[
                      TextField(
                        controller: _businessCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Nama Bisnis / Brand (Header Struk) *',
                          hintText: 'Contoh: Toko Berkah Jaya',
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Nama Cabang / Toko *')),
                    const SizedBox(height: 12),
                    TextField(controller: _addressCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Alamat Toko')),
                    const SizedBox(height: 12),
                    TextField(controller: _phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Nomor Telepon')),
                    const SizedBox(height: 12),
                    TextField(controller: _footerCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Teks Footer Struk')),
                    const SizedBox(height: 20),
                    GradientButton(label: 'Simpan Pengaturan', icon: Icons.save_rounded, onPressed: _save),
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
