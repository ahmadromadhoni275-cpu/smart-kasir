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
  List<StoreModel> _availableStores = [];
  bool _loading = true;
  String? _error;

  bool get _isOwner => widget.store.role.toUpperCase() == 'OWNER';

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
      final results = await Future.wait<dynamic>([
        _service.getStoreUsers(),
        if (_isOwner) _service.getAccessibleStores() else Future.value([widget.store]),
      ]);

      final list = results[0] as List<dynamic>;
      final rawStores = results[1] as List<StoreModel>;
      final ownedStores = _isOwner
          ? rawStores
              .where((s) =>
                  s.businessId == widget.store.businessId &&
                  s.role.toUpperCase() == 'OWNER')
              .toList()
          : [widget.store];

      if (mounted) {
        setState(() {
          _users = list;
          _availableStores = ownedStores.isNotEmpty ? ownedStores : [widget.store];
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

  List<int> _extractStoreIds(Map<String, dynamic> u) {
    final raw = u['store_ids'];
    if (raw is List) {
      return raw.map((e) => (e as num).toInt()).toList();
    }
    final stores = u['stores'];
    if (stores is List) {
      return stores
          .map((e) => ((e as Map)['store_id'] as num).toInt())
          .toList();
    }
    return [widget.store.storeId];
  }

  List<String> _extractStoreNames(Map<String, dynamic> u) {
    final stores = u['stores'];
    if (stores is List && stores.isNotEmpty) {
      return stores
          .map((e) => ((e as Map)['name'] ?? '').toString())
          .where((s) => s.isNotEmpty)
          .toList();
    }
    return [widget.store.name];
  }

  Future<void> _showUserFormDialog({Map<String, dynamic>? existing}) async {
    final isEdit = existing != null;
    final nameCtrl = TextEditingController(text: existing?['name']?.toString() ?? '');
    final emailCtrl = TextEditingController(text: existing?['email']?.toString() ?? '');
    final phoneCtrl = TextEditingController(text: existing?['phone']?.toString() ?? '');
    final passCtrl = TextEditingController();

    String role = (existing?['role']?.toString().toUpperCase() ?? 'KASIR');
    if (role != 'MANAGER' && role != 'KASIR') role = 'KASIR';
    if (!_isOwner) role = 'KASIR';

    String status = (existing?['status']?.toString().toUpperCase() ?? 'ACTIVE');
    bool obscurePass = true;
    String? formError;

    final allStoreIds = _availableStores.map((s) => s.storeId).toList();
    final Set<int> selectedStoreIds = isEdit
        ? _extractStoreIds(existing).where((id) => allStoreIds.contains(id)).toSet()
        : {widget.store.storeId};
    if (selectedStoreIds.isEmpty && allStoreIds.isNotEmpty) {
      selectedStoreIds.add(allStoreIds.first);
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) {
          final isAllSelected = allStoreIds.isNotEmpty &&
              selectedStoreIds.length == allStoreIds.length;

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(
              isEdit ? 'Edit Pengguna' : 'Tambah Pengguna',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            content: SizedBox(
              width: 400,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(labelText: 'Nama Lengkap *'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: emailCtrl,
                      enabled: !isEdit,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        labelText: isEdit ? 'Email (tidak dapat diubah)' : 'Email *',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'No. HP (opsional)'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: passCtrl,
                      obscureText: obscurePass,
                      decoration: InputDecoration(
                        labelText: isEdit
                            ? 'Password Baru (kosongkan jika tetap)'
                            : 'Password (min. 8 karakter) *',
                        suffixIcon: IconButton(
                          icon: Icon(
                            obscurePass
                                ? Icons.visibility_off_rounded
                                : Icons.visibility_rounded,
                            size: 20,
                          ),
                          onPressed: () => setModal(() => obscurePass = !obscurePass),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: role,
                      decoration: const InputDecoration(labelText: 'Role'),
                      items: [
                        const DropdownMenuItem(value: 'KASIR', child: Text('KASIR')),
                        if (_isOwner)
                          const DropdownMenuItem(value: 'MANAGER', child: Text('MANAGER')),
                      ],
                      onChanged: (v) => setModal(() => role = v ?? 'KASIR'),
                    ),
                    if (isEdit) ...[
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        value: status,
                        decoration: const InputDecoration(labelText: 'Status Akun'),
                        items: const [
                          DropdownMenuItem(value: 'ACTIVE', child: Text('ACTIVE (Aktif)')),
                          DropdownMenuItem(value: 'INACTIVE', child: Text('INACTIVE (Nonaktif)')),
                        ],
                        onChanged: (v) => setModal(() => status = v ?? 'ACTIVE'),
                      ),
                    ],
                    if (_isOwner && _availableStores.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Penempatan Cabang *',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          if (_availableStores.length > 1)
                            TextButton(
                              style: TextButton.styleFrom(
                                minimumSize: const Size(0, 32),
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              onPressed: () {
                                setModal(() {
                                  if (isAllSelected) {
                                    selectedStoreIds
                                      ..clear()
                                      ..add(widget.store.storeId);
                                  } else {
                                    selectedStoreIds
                                      ..clear()
                                      ..addAll(allStoreIds);
                                  }
                                });
                              },
                              child: Text(
                                isAllSelected ? 'Reset' : 'Pilih Semua',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.smartBlue,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.lightGray.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          children: _availableStores.map((st) {
                            final checked = selectedStoreIds.contains(st.storeId);
                            return CheckboxListTile(
                              dense: true,
                              controlAffinity: ListTileControlAffinity.leading,
                              activeColor: AppColors.smartBlue,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                              title: Text(
                                st.name,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              value: checked,
                              onChanged: _availableStores.length == 1
                                  ? null
                                  : (val) {
                                      setModal(() {
                                        if (val == true) {
                                          selectedStoreIds.add(st.storeId);
                                        } else {
                                          selectedStoreIds.remove(st.storeId);
                                        }
                                        formError = null;
                                      });
                                    },
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        selectedStoreIds.length <= 1
                            ? 'Login langsung masuk ke Beranda tanpa pilih cabang.'
                            : 'Dipilih ${selectedStoreIds.length} cabang — saat login akan muncul pilihan cabang.',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                    if (formError != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        formError!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.redAccent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(0, 38)),
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Batal'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(0, 38),
                  backgroundColor: AppColors.smartBlue,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  if (nameCtrl.text.trim().length < 2) {
                    setModal(() => formError = 'Nama lengkap minimal 2 karakter.');
                    return;
                  }
                  if (!isEdit && !emailCtrl.text.trim().contains('@')) {
                    setModal(() => formError = 'Format email tidak valid.');
                    return;
                  }
                  if (!isEdit && passCtrl.text.length < 8) {
                    setModal(() => formError = 'Password minimal 8 karakter.');
                    return;
                  }
                  if (isEdit && passCtrl.text.isNotEmpty && passCtrl.text.length < 8) {
                    setModal(() => formError = 'Password baru minimal 8 karakter.');
                    return;
                  }
                  if (_isOwner && selectedStoreIds.isEmpty) {
                    setModal(() => formError = 'Pilih minimal 1 cabang penempatan.');
                    return;
                  }
                  Navigator.pop(ctx, true);
                },
                child: Text(isEdit ? 'Simpan Perubahan' : 'Simpan'),
              ),
            ],
          );
        },
      ),
    );

    if (ok != true || !mounted) return;
    PopupNotifikasi.showLoading(
      context,
      title: isEdit ? 'Menyimpan Perubahan...' : 'Menambahkan Pengguna...',
    );

    try {
      if (isEdit) {
        await _service.updateStoreUser(
          (existing['user_id'] as num).toInt(),
          name: nameCtrl.text,
          phone: phoneCtrl.text,
          password: passCtrl.text.isNotEmpty ? passCtrl.text : null,
          role: role,
          status: status,
          storeIds: _isOwner ? selectedStoreIds.toList() : null,
        );
      } else {
        await _service.createStoreUser(
          name: nameCtrl.text,
          email: emailCtrl.text,
          phone: phoneCtrl.text,
          password: passCtrl.text,
          role: role,
          storeIds: _isOwner ? selectedStoreIds.toList() : [widget.store.storeId],
        );
      }
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.success,
        title: 'Berhasil',
        message: isEdit
            ? 'Data pengguna dan penempatan cabang diperbarui.'
            : 'Akun pengguna cabang siap digunakan.',
      );
      _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.error,
        title: 'Gagal',
        message: e.message,
      );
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
        PopupNotifikasi.show(
          context,
          type: NotificationType.error,
          title: 'Gagal',
          message: e.message,
        );
      }
    }
  }

  Future<void> _confirmDeleteUser(Map<String, dynamic> u) async {
    final name = u['name']?.toString() ?? 'Pengguna';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Hapus Pengguna?', style: TextStyle(fontWeight: FontWeight.w800)),
        content: Text(
          _isOwner
              ? 'Hapus akses "$name" dari semua cabang di bisnis ini? Tindakan ini tidak dapat dibatalkan.'
              : 'Hapus akses "$name" dari cabang ${widget.store.name}?',
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(0, 38)),
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(0, 38),
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (ok != true || !mounted) return;
    PopupNotifikasi.showLoading(context, title: 'Menghapus Pengguna...');
    try {
      await _service.deleteStoreUser((u['user_id'] as num).toInt());
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.success,
        title: 'Berhasil',
        message: 'Pengguna "$name" berhasil dihapus.',
      );
      _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.error,
        title: 'Gagal',
        message: e.message,
      );
    }
  }

  Color _roleColor(String role) {
    switch (role.toUpperCase()) {
      case 'OWNER':
        return Colors.amber.shade800;
      case 'MANAGER':
        return AppColors.smartBlue;
      default:
        return AppColors.primaryEmerald;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Pengguna Cabang', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.smartBlue,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_rounded),
        label: const Text('Pengguna'),
        onPressed: () => _showUserFormDialog(),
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
                          final u = Map<String, dynamic>.from(_users[i] as Map);
                          final role = (u['role'] ?? 'KASIR').toString().toUpperCase();
                          final isOwnerRow = role == 'OWNER';
                          final isActive = (u['status'] ?? 'ACTIVE') == 'ACTIVE';
                          final canManage = !isOwnerRow && (_isOwner || role == 'KASIR');
                          final storeNames = _extractStoreNames(u);
                          final isAllBranches = _availableStores.length > 1 &&
                              storeNames.length >= _availableStores.length;

                          return GlassCard(
                            padding: const EdgeInsets.all(14),
                            borderRadius: 16,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      backgroundColor: _roleColor(role).withValues(alpha: 0.14),
                                      child: Icon(
                                        isOwnerRow
                                            ? Icons.workspace_premium_rounded
                                            : Icons.person_rounded,
                                        color: _roleColor(role),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  u['name']?.toString() ?? '-',
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w800,
                                                    fontSize: 14,
                                                  ),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Container(
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 7,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: _roleColor(role).withValues(alpha: 0.14),
                                                  borderRadius: BorderRadius.circular(8),
                                                ),
                                                child: Text(
                                                  role,
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w800,
                                                    color: _roleColor(role),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            u['email']?.toString() ?? '-',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (canManage)
                                      Switch(
                                        value: isActive,
                                        activeColor: AppColors.primaryEmerald,
                                        onChanged: (v) => _toggleActive(u, v),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: Wrap(
                                        spacing: 6,
                                        runSpacing: 6,
                                        children: isAllBranches
                                            ? [
                                                _branchChip(
                                                  'Semua Cabang (${storeNames.length})',
                                                  highlight: true,
                                                ),
                                              ]
                                            : storeNames
                                                .map((name) => _branchChip(name))
                                                .toList(),
                                      ),
                                    ),
                                    if (canManage) ...[
                                      IconButton(
                                        tooltip: 'Edit Pengguna',
                                        icon: const Icon(
                                          Icons.edit_rounded,
                                          size: 20,
                                          color: AppColors.smartBlue,
                                        ),
                                        onPressed: () => _showUserFormDialog(existing: u),
                                      ),
                                      IconButton(
                                        tooltip: 'Hapus Pengguna',
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          size: 20,
                                          color: Colors.redAccent,
                                        ),
                                        onPressed: () => _confirmDeleteUser(u),
                                      ),
                                    ],
                                  ],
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

  Widget _branchChip(String label, {bool highlight = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: highlight
            ? AppColors.smartBlue.withValues(alpha: 0.14)
            : AppColors.lightGray.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: highlight
              ? AppColors.smartBlue.withValues(alpha: 0.35)
              : AppColors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.store_rounded,
            size: 12,
            color: highlight ? AppColors.smartBlue : AppColors.textSecondary,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: highlight ? AppColors.smartBlue : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
