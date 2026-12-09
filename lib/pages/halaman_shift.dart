import 'package:flutter/material.dart';
import '../core/network/dio_client.dart';
import '../core/services/shift_service.dart';
import '../core/services/subscription_service.dart';
import '../core/theme/tema.dart';
import '../models/auth_models.dart';
import '../models/shift_models.dart';
import '../widgets/glass_card.dart';
import '../widgets/popup_notifikasi.dart';
import 'halaman_langganan.dart';
import 'halaman_laporan_shift.dart';
import 'halaman_riwayat_shift.dart';

class HalamanShift extends StatefulWidget {
  final StoreModel store;
  final VoidCallback? onOpenSubscription;

  const HalamanShift({
    super.key,
    required this.store,
    this.onOpenSubscription,
  });

  @override
  State<HalamanShift> createState() => _HalamanShiftState();
}

class _HalamanShiftState extends State<HalamanShift> {
  final _service = ShiftService();
  final _openingCashCtrl = TextEditingController(text: '0');
  final _openNoteCtrl = TextEditingController();

  ShiftModel? _activeShift;
  bool _loading = true;
  bool _subscriptionActive = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadActive();
  }

  @override
  void dispose() {
    _openingCashCtrl.dispose();
    _openNoteCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadActive() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final subData = await SubscriptionService().getOverview();
      final subActive = subData?['current']?['has_active_subscription'] == true;
      final shift = await _service.getActiveShift();
      if (!mounted) return;
      setState(() {
        _subscriptionActive = subActive;
        _activeShift = shift;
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

  Future<void> _openShift() async {
    final opening = double.tryParse(_openingCashCtrl.text.trim());
    if (opening == null || opening < 0) {
      PopupNotifikasi.show(
        context,
        type: NotificationType.warning,
        title: 'Modal Tidak Valid',
        message: 'Masukkan nominal modal awal berupa angka 0 atau lebih.',
      );
      return;
    }

    PopupNotifikasi.showLoading(context, title: 'Membuka Shift...');
    try {
      final shift = await _service.openShift(
        openingCash: opening,
        notes: _openNoteCtrl.text,
      );
      if (!mounted) return;
      PopupNotifikasi.close(context);
      setState(() => _activeShift = shift);
      PopupNotifikasi.show(
        context,
        type: NotificationType.success,
        title: 'Shift Dibuka',
        message: 'Shift aktif siap digunakan untuk transaksi kasir.',
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(context, type: NotificationType.error, title: 'Gagal', message: e.message);
    }
  }

  Future<void> _showCashDialog(String type) async {
    final amountCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final isIn = type == 'CASH_IN';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(isIn ? 'Catat Kas Masuk' : 'Catat Kas Keluar'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Nominal (Rp)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: descCtrl,
              decoration: InputDecoration(
                labelText: isIn ? 'Sumber / Keterangan' : 'Keperluan / Keterangan',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () {
              final amt = double.tryParse(amountCtrl.text.trim()) ?? 0;
              if (amt <= 0 || descCtrl.text.trim().length < 2) return;
              Navigator.pop(ctx, true);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (ok != true || !mounted) return;
    PopupNotifikasi.showLoading(context, title: 'Menyimpan Mutasi Kas...');
    try {
      final updated = await _service.addCashMovement(
        type: type,
        amount: double.parse(amountCtrl.text.trim()),
        description: descCtrl.text,
      );
      if (!mounted) return;
      PopupNotifikasi.close(context);
      setState(() => _activeShift = updated);
      PopupNotifikasi.show(
        context,
        type: NotificationType.success,
        title: isIn ? 'Kas Masuk Tercatat' : 'Kas Keluar Tercatat',
        message: 'Perkiraan saldo kas berhasil diperbarui.',
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(context, type: NotificationType.error, title: 'Gagal', message: e.message);
    }
  }

  Future<void> _showCloseShiftDialog() async {
    final shift = _activeShift!;
    final actualCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final actual = double.tryParse(actualCtrl.text.trim()) ?? 0;
          final diff = actual - shift.expectedCash;
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text('Tutup Shift'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Kas Seharusnya: ${_rp(shift.expectedCash)}',
                    style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: actualCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setModalState(() {}),
                    decoration: const InputDecoration(labelText: 'Uang Fisik di Laci (Rp) *'),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: diff < 0 ? AppColors.error.withAlpha(25) : AppColors.successBackground,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Perkiraan Selisih: ${diff >= 0 ? '+' : ''}${_rp(diff)}',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: diff < 0 ? AppColors.error : AppColors.primaryEmerald,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Catatan Penutupan (Opsional)'),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                onPressed: () {
                  if (double.tryParse(actualCtrl.text.trim()) == null) return;
                  Navigator.pop(ctx, true);
                },
                child: const Text('Tutup Shift'),
              ),
            ],
          );
        },
      ),
    );

    if (ok != true || !mounted) return;
    PopupNotifikasi.showLoading(context, title: 'Menutup Shift...');
    try {
      final closedReport = await _service.closeShift(
        actualCash: double.parse(actualCtrl.text.trim()),
        notes: noteCtrl.text,
      );
      if (!mounted) return;
      PopupNotifikasi.close(context);
      setState(() => _activeShift = null);
      PopupNotifikasi.show(
        context,
        type: NotificationType.success,
        title: 'Shift Ditutup',
        message: 'Rekonsiliasi kas selesai. Lihat laporan shift sekarang.',
        buttonText: 'Lihat Laporan',
        onConfirm: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => HalamanLaporanShift(
                store: widget.store,
                shiftId: closedReport.shiftId,
                initialReport: closedReport,
              ),
            ),
          );
        },
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(context, type: NotificationType.error, title: 'Gagal', message: e.message);
    }
  }

  String _rp(double value) {
    final neg = value < 0;
    final s = value.abs().toStringAsFixed(0);
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      final idx = s.length - i;
      buf.write(s[i]);
      if (idx > 1 && idx % 3 == 1) buf.write('.');
    }
    return '${neg ? '-' : ''}Rp $buf';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Shift Kasir', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: 'Riwayat Shift',
            icon: const Icon(Icons.history_rounded),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => HalamanRiwayatShift(store: widget.store)),
              );
            },
          ),
        ],
      ),
      body: CrystalBackground(
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: AppColors.smartBlue))
              : _error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: GlassCard(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(_error!, textAlign: TextAlign.center),
                              const SizedBox(height: 14),
                              GradientButton(label: 'Muat Ulang', onPressed: _loadActive),
                            ],
                          ),
                        ),
                      ),
                    )
                  : _activeShift != null
                      ? _buildActiveShiftView(_activeShift!)
                      : !_subscriptionActive
                          ? _buildSubscriptionExpired()
                          : _buildOpenShiftForm(),
        ),
      ),
    );
  }

  Widget _buildSubscriptionExpired() {
    final isOwner = widget.store.role == 'OWNER';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: GlassCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline_rounded, size: 58, color: AppColors.error),
                const SizedBox(height: 12),
                const Text(
                  'Masa Aktif Langganan Habis',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 8),
                Text(
                  isOwner
                      ? 'Halaman Shift Kasir dikunci sementara karena masa aktif paket telah berakhir. Perpanjang langganan untuk kembali membuka shift.'
                      : 'Halaman Shift Kasir dikunci sementara karena masa aktif langganan toko telah habis. Silakan hubungi Pemilik Toko (Owner) untuk perpanjangan.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.textSecondary),
                ),
                if (isOwner) ...[
                  const SizedBox(height: 18),
                  GradientButton(
                    label: 'Perpanjang Langganan',
                    icon: Icons.workspace_premium_rounded,
                    onPressed: () {
                      if (widget.onOpenSubscription != null) {
                        widget.onOpenSubscription!();
                      } else {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => HalamanLangganan(store: widget.store)),
                        );
                      }
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOpenShiftForm() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.lock_open_rounded, size: 52, color: AppColors.smartBlue),
                const SizedBox(height: 12),
                const Text(
                  'Buka Shift Kasir',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 6),
                Text(
                  'Cabang: ${widget.store.name}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _openingCashCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Modal Awal Kasir (Rp)',
                    prefixIcon: Icon(Icons.payments_outlined, color: AppColors.smartBlue),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _openNoteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Catatan (Opsional)',
                    prefixIcon: Icon(Icons.note_alt_outlined, color: AppColors.textSecondary),
                  ),
                ),
                const SizedBox(height: 22),
                GradientButton(
                  label: 'Buka Shift Sekarang',
                  icon: Icons.play_arrow_rounded,
                  onPressed: _openShift,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActiveShiftView(ShiftModel s) {
    return RefreshIndicator(
      onRefresh: _loadActive,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.successBackground,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Text(
                        '● SHIFT AKTIF',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: AppColors.primaryEmerald),
                      ),
                    ),
                    const Spacer(),
                    Text(s.openedAt, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  s.shiftName ?? 'Shift #${s.shiftId}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [AppColors.smartBlue, AppColors.skyBlue]),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Perkiraan Saldo Kas Saat Ini',
                        style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _rp(s.expectedCash),
                        style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _row('Modal Awal', _rp(s.openingCash)),
                _row('Penjualan Tunai Bersih', _rp(s.netCashSales)),
                _row('Kas Masuk', _rp(s.totalCashIn), valueColor: AppColors.primaryEmerald),
                _row('Kas Keluar', _rp(s.totalCashOut), valueColor: AppColors.error),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: GradientButton(
                  label: 'Kas Masuk',
                  icon: Icons.add_circle_outline_rounded,
                  colors: const [AppColors.primaryEmerald, AppColors.iceCyan],
                  height: 48,
                  onPressed: () => _showCashDialog('CASH_IN'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GradientButton(
                  label: 'Kas Keluar',
                  icon: Icons.remove_circle_outline_rounded,
                  colors: const [AppColors.warning, Color(0xFFFF7043)],
                  height: 48,
                  onPressed: () => _showCashDialog('CASH_OUT'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GradientButton(
            label: 'Tutup Shift & Hitung Selisih',
            icon: Icons.lock_rounded,
            colors: const [AppColors.error, Color(0xFFFF6B6B)],
            onPressed: _showCloseShiftDialog,
          ),
          const SizedBox(height: 18),
          const Text(
            'Mutasi Kas Shift Ini',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 8),
          ...s.cashMovements.map((m) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: GlassCard(
                  padding: const EdgeInsets.all(12),
                  borderRadius: 14,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(m.type, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.smartBlue)),
                            Text(m.description ?? '-', style: const TextStyle(fontSize: 13, color: AppColors.textPrimary)),
                            Text(m.createdAt, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                          ],
                        ),
                      ),
                      Text(
                        _rp(m.amount),
                        style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.textPrimary),
                      ),
                    ],
                  ),
                ),
              )),
        ],
      ),
    );
  }

  Widget _row(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
          Text(value, style: TextStyle(color: valueColor ?? AppColors.textPrimary, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}
