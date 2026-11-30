import 'package:flutter/material.dart';
import '../core/network/dio_client.dart';
import '../core/services/settings_service.dart';
import '../core/theme/tema.dart';
import '../models/auth_models.dart';
import '../widgets/glass_card.dart';
import '../widgets/popup_notifikasi.dart';

class HalamanPengguna extends StatefulWidget {
  final StoreModel store;
  const HalamanPengguna({super.key, required this.store});

  @override
  State<HalamanPengguna> createState() => _HalamanPenggunaState();
}

class _HalamanPenggunaState extends State<HalamanPengguna> {
  final _service = SettingsService();
  List<dynamic> _users = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await _service.getStoreUsers();
      if (mounted) {
        setState(() {
          _users = list;
          _loading = false;
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _loading = false;
        });
      }
    }
  }

  Future<void> _showAddUserDialog() async {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    String role = 'KASIR';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Tambah Pengguna Cabang'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama Lengkap *')),
                const SizedBox(height: 10),
                TextField(controller: emailCtrl, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email *')),
                const SizedBox(height: 10),
                TextField(controller: passCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Password (min. 8) *')),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: role,
                  decoration: const InputDecoration(labelText: 'Role'),
                  items: [
                    const DropdownMenuItem(value: 'KASIR', child: Text('KASIR')),
                    if (widget.store.role == 'OWNER')
                      const DropdownMenuItem(value: 'MANAGER', child: Text('MANAGER')),
                  ],
                  onChanged: (v) => setModal(() => role = v ?? 'KASIR'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () {
                if (nameCtrl.text.trim().length < 2 || passCtrl.text.length < 8) return;
                Navigator.pop(ctx, true);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (ok != true || !mounted) return;
    PopupNotifikasi.showLoading(context, title: 'Menambahkan Pengguna...');
    try {
      await _service.createStoreUser(
        name: nameCtrl.text,
        email: emailCtrl.text,
        password: passCtrl.text,
        role: role,
      );
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(context, type: NotificationType.success, title: 'Berhasil', message: 'Akun pengguna cabang siap digunakan.');
      _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(context, type: NotificationType.error, title: 'Gagal', message: e.message);
    }
  }

  Future<void> _toggleActive(Map<String, dynamic> u, bool active) async {
    try {
      await _service.updateStoreUser(
        (u['user_id'] as num).toInt(),
        status: active ? 'ACTIVE' : 'INACTIVE',
      );
      _load();
    } on ApiException catch (e) {
      if (mounted) {
        PopupNotifikasi.show(context, type: NotificationType.error, title: 'Gagal', message: e.message);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Pengguna Cabang', style: TextStyle(fontWeight: FontWeight.w800))),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.smartBlue,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_rounded),
        label: const Text('Pengguna'),
        onPressed: _showAddUserDialog,
      ),
      body: CrystalBackground(
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: AppColors.smartBlue))
              : _error != null
                  ? Center(child: Text(_error!))
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
                        itemCount: _users.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, i) {
                          final u = _users[i];
                          final isOwner = u['role'] == 'OWNER';
                          final isActive = u['status'] == 'ACTIVE';
                          return GlassCard(
                            padding: const EdgeInsets.all(14),
                            borderRadius: 16,
                            child: Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: AppColors.lightGray,
                                  child: const Icon(Icons.person_rounded, color: AppColors.smartBlue),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(u['name']?.toString() ?? '-', style: const TextStyle(fontWeight: FontWeight.w800)),
                                      Text('${u['email']} • ${u['role']}',
                                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                    ],
                                  ),
                                ),
                                if (!isOwner)
                                  Switch(
                                    value: isActive,
                                    activeColor: AppColors.primaryEmerald,
                                    onChanged: (v) => _toggleActive(u, v),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
        ),
      ),
    );
  }
}
