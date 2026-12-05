import 'package:flutter/material.dart';
import '../core/network/dio_client.dart';
import '../core/services/settings_service.dart';
import '../models/auth_models.dart';
import '../widgets/glass_card.dart';
import '../widgets/popup_notifikasi.dart';

class HalamanProfil extends StatefulWidget {
  final UserModel user;
  final ValueChanged<UserModel>? onUpdated;
  const HalamanProfil({super.key, required this.user, this.onUpdated});

  @override
  State<HalamanProfil> createState() => _HalamanProfilState();
}

class _HalamanProfilState extends State<HalamanProfil> {
  final _service = SettingsService();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  final _curPassCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.user.name);
    _phoneCtrl = TextEditingController(text: widget.user.phone ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _curPassCtrl.dispose();
    _newPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().length < 2) return;
    PopupNotifikasi.showLoading(context, title: 'Memperbarui Profil...');
    try {
      final updated = await _service.updateProfile(
        name: _nameCtrl.text,
        phone: _phoneCtrl.text,
        currentPassword: _curPassCtrl.text,
        newPassword: _newPassCtrl.text,
      );
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.success,
        title: 'Profil Diperbarui',
        message: 'Data akun Anda berhasil disimpan.',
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
      appBar: AppBar(title: const Text('Profil Saya', style: TextStyle(fontWeight: FontWeight.w800))),
      body: CrystalBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      enabled: false,
                      controller: TextEditingController(text: widget.user.email),
                      decoration: const InputDecoration(labelText: 'Email (Tetap)'),
                    ),
                    const SizedBox(height: 12),
                    TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Nama Lengkap *')),
                    const SizedBox(height: 12),
                    TextField(controller: _phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Nomor HP')),
                    const Divider(height: 28),
                    TextField(controller: _curPassCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Password Saat Ini (Jika Ganti Password)')),
                    const SizedBox(height: 12),
                    TextField(controller: _newPassCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Password Baru (Min. 8 Karakter)')),
                    const SizedBox(height: 20),
                    GradientButton(label: 'Simpan Profil', icon: Icons.save_rounded, onPressed: _save),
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
