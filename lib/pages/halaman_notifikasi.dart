import 'package:flutter/material.dart';
import '../core/network/dio_client.dart';
import '../core/services/notification_service.dart';
import '../core/theme/tema.dart';
import '../widgets/glass_card.dart';
import '../widgets/popup_notifikasi.dart';

class HalamanNotifikasi extends StatefulWidget {
  final VoidCallback? onReadChanged;
  const HalamanNotifikasi({super.key, this.onReadChanged});

  @override
  State<HalamanNotifikasi> createState() => _HalamanNotifikasiState();
}

class _HalamanNotifikasiState extends State<HalamanNotifikasi> {
  final _service = NotificationService();
  List<dynamic> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  bool _isRead(dynamic val) {
    return val == true || val == 1 || val?.toString() == '1';
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await _service.getNotifications(page: 1, perPage: 40);
      final data = res?['data'] ?? {};
      if (!mounted) return;
      setState(() {
        _items = (data['items'] is List) ? List<dynamic>.from(data['items'] as List) : [];
        _loading = false;
      });
      widget.onReadChanged?.call();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _markAll() async {
    try {
      await _service.markAllRead();
      if (!mounted) return;
      PopupNotifikasi.show(
        context,
        type: NotificationType.success,
        title: 'Selesai',
        message: 'Semua notifikasi telah ditandai sudah dibaca.',
      );
      _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      PopupNotifikasi.show(context, type: NotificationType.error, title: 'Gagal', message: e.message);
    }
  }

  Future<bool> _confirmDelete({required String title, required String message}) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        content: Text(message, style: const TextStyle(fontSize: 13.5, color: AppColors.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _deleteOne(dynamic item, int index) async {
    final id = int.tryParse('${item['notification_id'] ?? 0}') ?? 0;
    if (id <= 0) return;

    final confirmed = await _confirmDelete(
      title: 'Hapus Pesan?',
      message: 'Notifikasi "${item['title'] ?? 'Pesan'}" akan dihapus permanen.',
    );
    if (!confirmed) return;

    try {
      await _service.deleteNotification(id);
      if (!mounted) return;
      setState(() {
        if (index >= 0 && index < _items.length) {
          _items.removeAt(index);
        }
      });
      widget.onReadChanged?.call();
    } on ApiException catch (e) {
      if (!mounted) return;
      PopupNotifikasi.show(context, type: NotificationType.error, title: 'Gagal', message: e.message);
    }
  }

  Future<void> _deleteAll() async {
    if (_items.isEmpty) return;

    final confirmed = await _confirmDelete(
      title: 'Hapus Semua Pesan?',
      message: 'Semua notifikasi di daftar ini akan dihapus permanen.',
    );
    if (!confirmed) return;

    try {
      await _service.deleteAll();
      if (!mounted) return;
      setState(() => _items = []);
      widget.onReadChanged?.call();
      PopupNotifikasi.show(
        context,
        type: NotificationType.success,
        title: 'Terhapus',
        message: 'Semua notifikasi berhasil dihapus.',
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      PopupNotifikasi.show(context, type: NotificationType.error, title: 'Gagal', message: e.message);
    }
  }

  Future<void> _openDetail(dynamic item) async {
    final id = int.tryParse('${item['notification_id'] ?? 0}') ?? 0;
    if (id > 0 && !_isRead(item['is_read'])) {
      await _service.markRead(id);
      if (mounted) {
        setState(() => item['is_read'] = 1);
        widget.onReadChanged?.call();
      }
    }
    if (!mounted) return;
    PopupNotifikasi.show(
      context,
      type: NotificationType.info,
      title: item['title']?.toString() ?? 'Notifikasi',
      message: '${item['message'] ?? ''}\n\n${item['created_at'] ?? ''}',
      buttonText: 'Tutup',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 12, 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Pesan',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton.icon(
                      onPressed: _items.isEmpty ? null : _markAll,
                      icon: const Icon(Icons.done_all_rounded, size: 18),
                      label: const Text('Tandai Semua'),
                    ),
                    IconButton(
                      tooltip: 'Hapus Semua',
                      onPressed: _items.isEmpty ? null : _deleteAll,
                      icon: Icon(
                        Icons.delete_sweep_rounded,
                        color: _items.isEmpty ? AppColors.textSecondary.withValues(alpha: 0.4) : Colors.redAccent,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppColors.smartBlue))
                : _error != null
                    ? Center(child: Text(_error!))
                    : _items.isEmpty
                        ? const Center(child: Text('Belum ada notifikasi'))
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ListView.separated(
                              padding: const EdgeInsets.all(16),
                              itemCount: _items.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 10),
                              itemBuilder: (_, i) {
                                final n = _items[i];
                                final unread = !_isRead(n['is_read']);
                                return GlassCard(
                                  padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
                                  borderRadius: 16,
                                  color: unread ? AppColors.cardSolid : AppColors.card,
                                  onTap: () => _openDetail(n),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      CircleAvatar(
                                        radius: 18,
                                        backgroundColor: unread ? AppColors.smartBlue : AppColors.lightGray,
                                        child: Icon(
                                          Icons.notifications_rounded,
                                          size: 18,
                                          color: unread ? Colors.white : AppColors.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    n['title']?.toString() ?? '-',
                                                    style: TextStyle(
                                                      fontWeight: unread ? FontWeight.w900 : FontWeight.w700,
                                                      color: AppColors.textPrimary,
                                                    ),
                                                  ),
                                                ),
                                                if (unread)
                                                  const Padding(
                                                    padding: EdgeInsets.only(right: 4),
                                                    child: Icon(Icons.circle, size: 8, color: AppColors.smartBlue),
                                                  ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              n['message']?.toString() ?? '',
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              '${n['type'] ?? 'SYSTEM'} • ${n['created_at'] ?? ''}',
                                              style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Hapus',
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () => _deleteOne(n, i),
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          size: 20,
                                          color: Colors.redAccent,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}
