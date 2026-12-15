import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/network/dio_client.dart';
import '../core/services/customer_debt_service.dart';
import '../core/theme/tema.dart';
import '../models/auth_models.dart';
import '../models/customer_models.dart';
import '../widgets/glass_card.dart';
import '../widgets/popup_notifikasi.dart';

class HalamanKasbon extends StatefulWidget {
  final StoreModel store;

  const HalamanKasbon({super.key, required this.store});

  @override
  State<HalamanKasbon> createState() => _HalamanKasbonState();
}

class _HalamanKasbonState extends State<HalamanKasbon> {
  final _service = CustomerDebtService();
  final _searchCtrl = TextEditingController();

  CustomerListResult? _result;
  bool _onlyWithDebt = false;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _service.listCustomers(
        search: _searchCtrl.text,
        onlyWithDebt: _onlyWithDebt,
      );
      if (!mounted) return;
      setState(() {
        _result = data;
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

  String _rp(num value) {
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

  Future<void> _openCustomerForm({CustomerModel? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final addressCtrl = TextEditingController(text: existing?.address ?? '');
    final limitCtrl = TextEditingController(
      text: existing != null && existing.creditLimit > 0
          ? existing.creditLimit.toStringAsFixed(0)
          : '',
    );
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          existing == null ? 'Tambah Pelanggan' : 'Edit Pelanggan',
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nama Pelanggan *',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'No. HP / WhatsApp',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: addressCtrl,
                decoration: const InputDecoration(
                  labelText: 'Alamat',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: limitCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Batas Limit Kasbon (Rp)',
                  hintText: 'Kosongkan jika tanpa batas',
                  prefixIcon: Icon(Icons.shield_outlined),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notesCtrl,
                decoration: const InputDecoration(
                  labelText: 'Catatan',
                  prefixIcon: Icon(Icons.note_outlined),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(0, 40),
              backgroundColor: AppColors.smartBlue,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) {
                PopupNotifikasi.show(
                  context,
                  type: NotificationType.warning,
                  title: 'Nama Kosong',
                  message: 'Nama pelanggan wajib diisi.',
                );
                return;
              }
              try {
                final limit = double.tryParse(
                      limitCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
                    ) ??
                    0;
                await _service.saveCustomer(
                  customerId: existing?.customerId,
                  name: nameCtrl.text,
                  phone: phoneCtrl.text,
                  address: addressCtrl.text,
                  notes: notesCtrl.text,
                  creditLimit: limit,
                );
                if (ctx.mounted) Navigator.of(ctx).pop(true);
              } on ApiException catch (e) {
                if (context.mounted) {
                  PopupNotifikasi.show(
                    context,
                    type: NotificationType.error,
                    title: 'Gagal Menyimpan',
                    message: e.message,
                  );
                }
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (saved == true) {
      _load();
    }
  }

  Future<void> _openDetail(CustomerModel customer) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _HalamanDetailKasbon(
          store: widget.store,
          customerId: customer.customerId,
        ),
      ),
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final customers = _result?.customers ?? [];
    final totalReceivables = _result?.totalReceivables ?? 0;
    final debtorCount = _result?.debtorCount ?? 0;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 28),
        children: [
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Total Piutang Aktif',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _rp(totalReceivables),
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: AppColors.error,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$debtorCount pelanggan memiliki bon aktif',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 42),
                    backgroundColor: AppColors.smartBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => _openCustomerForm(),
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                  label: const Text('Pelanggan'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          GlassCard(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        onSubmitted: (_) => _load(),
                        decoration: InputDecoration(
                          hintText: 'Cari nama atau nomor HP...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: _searchCtrl.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear_rounded),
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    _load();
                                  },
                                )
                              : null,
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 44),
                        backgroundColor: AppColors.smartBlue,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _load,
                      child: const Text('Cari'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Semua Pelanggan'),
                      selected: !_onlyWithDebt,
                      onSelected: (_) {
                        setState(() => _onlyWithDebt = false);
                        _load();
                      },
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Ada Bon Saja'),
                      selected: _onlyWithDebt,
                      onSelected: (_) {
                        setState(() => _onlyWithDebt = true);
                        _load();
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            GlassCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  Text(_error!, style: const TextStyle(color: AppColors.error)),
                  const SizedBox(height: 8),
                  OutlinedButton(onPressed: _load, child: const Text('Coba Lagi')),
                ],
              ),
            )
          else if (customers.isEmpty)
            GlassCard(
              padding: const EdgeInsets.all(24),
              child: const Column(
                children: [
                  Icon(Icons.account_balance_wallet_outlined, size: 42, color: AppColors.textSecondary),
                  SizedBox(height: 8),
                  Text(
                    'Belum ada data pelanggan atau kasbon.',
                    style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textSecondary),
                  ),
                ],
              ),
            )
          else
            ...customers.map((c) {
              final hasDebt = c.totalDebt > 0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GlassCard(
                  padding: const EdgeInsets.all(14),
                  onTap: () => _openDetail(c),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: hasDebt
                            ? AppColors.error.withOpacity(0.12)
                            : AppColors.smartBlue.withOpacity(0.12),
                        child: Text(
                          c.name.isNotEmpty ? c.name[0].toUpperCase() : 'P',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: hasDebt ? AppColors.error : AppColors.smartBlue,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.name,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            if ((c.phone ?? '').isNotEmpty)
                              Text(
                                c.phone!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            if (c.nearestDueDate != null && hasDebt)
                              Text(
                                'Jatuh tempo: ${c.nearestDueDate}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.warning,
                                ),
                              ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            hasDebt ? _rp(c.totalDebt) : 'Lunas',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: hasDebt ? AppColors.error : AppColors.primaryEmerald,
                            ),
                          ),
                          if (hasDebt)
                            Text(
                              '${c.activeDebtCount} nota aktif',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _HalamanDetailKasbon extends StatefulWidget {
  final StoreModel store;
  final int customerId;

  const _HalamanDetailKasbon({
    required this.store,
    required this.customerId,
  });

  @override
  State<_HalamanDetailKasbon> createState() => _HalamanDetailKasbonState();
}

class _HalamanDetailKasbonState extends State<_HalamanDetailKasbon> {
  final _service = CustomerDebtService();
  CustomerDebtDetailModel? _detail;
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
      final data = await _service.getCustomerDetail(widget.customerId);
      if (!mounted) return;
      setState(() {
        _detail = data;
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

  String _rp(num value) {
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

  Future<void> _sendWhatsappReminder() async {
    final cust = _detail?.customer;
    if (cust == null) return;
    final rawPhone = (cust.phone ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    if (rawPhone.isEmpty) {
      PopupNotifikasi.show(
        context,
        type: NotificationType.warning,
        title: 'Nomor HP Kosong',
        message: 'Tambahkan nomor WhatsApp pelanggan terlebih dahulu.',
      );
      return;
    }

    final waNumber = rawPhone.startsWith('0') ? '62${rawPhone.substring(1)}' : rawPhone;
    final msg = Uri.encodeComponent(
      'Halo ${cust.name},\n'
      'Kami dari *${widget.store.name}* ingin mengingatkan sisa catatan kasbon Anda saat ini sebesar *${_rp(cust.totalDebt)}*.\n'
      'Terima kasih atas kerja samanya.',
    );
    final uri = Uri.parse('https://wa.me/$waNumber?text=$msg');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!mounted) return;
      PopupNotifikasi.show(
        context,
        type: NotificationType.error,
        title: 'Gagal Membuka WhatsApp',
        message: 'Pastikan aplikasi WhatsApp terpasang di perangkat ini.',
      );
    }
  }

  Future<void> _openPayDialog() async {
    final cust = _detail?.customer;
    if (cust == null || cust.totalDebt <= 0) return;

    final amountCtrl = TextEditingController(text: cust.totalDebt.toStringAsFixed(0));
    final notesCtrl = TextEditingController();
    String selectedMethod = 'Tunai';
    final methods = ['Tunai', 'QRIS', 'Transfer Bank', 'E-Wallet'];

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            'Bayar / Cicil Kasbon',
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total Sisa Bon: ${_rp(cust.totalDebt)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.error,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Nominal Pembayaran (Rp)',
                    prefixIcon: Icon(Icons.payments_outlined),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  children: [
                    ActionChip(
                      label: const Text('Lunas Semua'),
                      onPressed: () {
                        amountCtrl.text = cust.totalDebt.toStringAsFixed(0);
                      },
                    ),
                    if (cust.totalDebt >= 20000)
                      ActionChip(
                        label: const Text('50%'),
                        onPressed: () {
                          amountCtrl.text = (cust.totalDebt / 2).round().toString();
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedMethod,
                  decoration: const InputDecoration(
                    labelText: 'Metode Pembayaran',
                    prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                  ),
                  items: methods
                      .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDlg(() => selectedMethod = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Catatan (opsional)',
                    prefixIcon: Icon(Icons.note_outlined),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(0, 40),
                backgroundColor: AppColors.primaryEmerald,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                final amount = double.tryParse(
                      amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
                    ) ??
                    0;
                if (amount <= 0) {
                  PopupNotifikasi.show(
                    context,
                    type: NotificationType.warning,
                    title: 'Nominal Tidak Valid',
                    message: 'Masukkan nominal pembayaran lebih dari 0.',
                  );
                  return;
                }
                try {
                  await _service.payDebt(
                    customerId: cust.customerId,
                    amount: amount,
                    paymentMethodName: selectedMethod,
                    notes: notesCtrl.text,
                  );
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } on ApiException catch (e) {
                  if (context.mounted) {
                    PopupNotifikasi.show(
                      context,
                      type: NotificationType.error,
                      title: 'Gagal Membayar',
                      message: e.message,
                    );
                  }
                }
              },
              child: const Text('Simpan Pembayaran'),
            ),
          ],
        ),
      ),
    );

    if (ok == true) {
      if (mounted) {
        PopupNotifikasi.show(
          context,
          type: NotificationType.success,
          title: 'Pembayaran Tercatat',
          message: 'Cicilan / pelunasan kasbon berhasil disimpan.',
        );
      }
      _load();
    }
  }

  Future<void> _openManualDebtDialog() async {
    final cust = _detail?.customer;
    if (cust == null) return;

    final amountCtrl = TextEditingController();
    final notesCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Catat Kasbon Manual',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Nominal Kasbon (Rp) *',
                prefixIcon: Icon(Icons.edit_note_rounded),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: notesCtrl,
              decoration: const InputDecoration(
                labelText: 'Keterangan',
                hintText: 'Contoh: Bon lama / titip barang',
                prefixIcon: Icon(Icons.note_outlined),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(0, 40),
              backgroundColor: AppColors.smartBlue,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              final amount = double.tryParse(
                    amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
                  ) ??
                  0;
              if (amount <= 0) return;
              try {
                await _service.createManualDebt(
                  customerId: cust.customerId,
                  amount: amount,
                  notes: notesCtrl.text,
                );
                if (ctx.mounted) Navigator.of(ctx).pop(true);
              } on ApiException catch (e) {
                if (context.mounted) {
                  PopupNotifikasi.show(
                    context,
                    type: NotificationType.error,
                    title: 'Gagal Mencatat Bon',
                    message: e.message,
                  );
                }
              }
            },
            child: const Text('Catat Bon'),
          ),
        ],
      ),
    );

    if (ok == true) {
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cust = _detail?.customer;
    final debts = _detail?.debts ?? [];
    final payments = _detail?.payments ?? [];

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(cust?.name ?? 'Detail Kasbon'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: CrystalBackground(
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? Center(child: Text(_error!))
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(14, 8, 14, 28),
                        children: [
                          GlassCard(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  cust!.name,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                if ((cust.phone ?? '').isNotEmpty)
                                  Text(
                                    'HP / WA: ${cust.phone}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                const SizedBox(height: 10),
                                const Text(
                                  'Total Sisa Kasbon',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                Text(
                                  _rp(cust.totalDebt),
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w900,
                                    color: cust.totalDebt > 0
                                        ? AppColors.error
                                        : AppColors.primaryEmerald,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    if (cust.totalDebt > 0)
                                      Expanded(
                                        child: ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(
                                            minimumSize: const Size(0, 42),
                                            backgroundColor: AppColors.primaryEmerald,
                                            foregroundColor: Colors.white,
                                          ),
                                          onPressed: _openPayDialog,
                                          icon: const Icon(Icons.payments_rounded, size: 18),
                                          label: const Text('Bayar / Cicil'),
                                        ),
                                      ),
                                    if (cust.totalDebt > 0) const SizedBox(width: 8),
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(
                                          minimumSize: const Size(0, 42),
                                        ),
                                        onPressed: _openManualDebtDialog,
                                        icon: const Icon(Icons.add_rounded, size: 18),
                                        label: const Text('Bon Manual'),
                                      ),
                                    ),
                                  ],
                                ),
                                if (cust.totalDebt > 0 && (cust.phone ?? '').isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  SizedBox(
                                    width: double.infinity,
                                    child: OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        minimumSize: const Size(0, 40),
                                        foregroundColor: AppColors.primaryEmerald,
                                      ),
                                      onPressed: _sendWhatsappReminder,
                                      icon: const Icon(Icons.chat_rounded, size: 18),
                                      label: const Text('Ingatkan via WhatsApp'),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'Daftar Nota Kasbon',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (debts.isEmpty)
                            const GlassCard(
                              padding: EdgeInsets.all(16),
                              child: Text('Belum ada catatan kasbon.'),
                            )
                          else
                            ...debts.map((d) {
                              final isPaid = d.status == 'PAID';
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: GlassCard(
                                  padding: const EdgeInsets.all(12),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              d.invoiceNumber ?? 'BON #${d.debtId}',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w800,
                                                fontSize: 13,
                                              ),
                                            ),
                                            Text(
                                              d.createdAt,
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                            if ((d.notes ?? '').isNotEmpty)
                                              Text(
                                                d.notes!,
                                                style: const TextStyle(fontSize: 11),
                                              ),
                                          ],
                                        ),
                                      ),
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            isPaid
                                                ? 'LUNAS'
                                                : 'Sisa ${_rp(d.remainingAmount)}',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w900,
                                              fontSize: 13,
                                              color: isPaid
                                                  ? AppColors.primaryEmerald
                                                  : AppColors.error,
                                            ),
                                          ),
                                          Text(
                                            'Total ${_rp(d.totalAmount)}',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                          const SizedBox(height: 14),
                          const Text(
                            'Riwayat Pembayaran / Cicilan',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (payments.isEmpty)
                            const GlassCard(
                              padding: EdgeInsets.all(16),
                              child: Text('Belum ada riwayat cicilan.'),
                            )
                          else
                            ...payments.map((p) => Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: GlassCard(
                                    padding: const EdgeInsets.all(12),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                '${p.paymentMethodName}${p.invoiceNumber != null ? ' • ${p.invoiceNumber}' : ''}',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 13,
                                                ),
                                              ),
                                              Text(
                                                '${p.paidAt}${p.paidByName != null ? ' • ${p.paidByName}' : ''}',
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  color: AppColors.textSecondary,
                                                ),
                                              ),
                                              if ((p.notes ?? '').isNotEmpty)
                                                Text(
                                                  p.notes!,
                                                  style: const TextStyle(fontSize: 11),
                                                ),
                                            ],
                                          ),
                                        ),
                                        Text(
                                          '+${_rp(p.amount)}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w900,
                                            fontSize: 13,
                                            color: AppColors.primaryEmerald,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                )),
                        ],
                      ),
                    ),
        ),
      ),
    );
  }
}
