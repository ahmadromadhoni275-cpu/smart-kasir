import 'package:flutter/material.dart';
import '../core/network/dio_client.dart';
import '../core/services/customer_debt_service.dart';
import '../core/theme/tema.dart';
import '../models/customer_models.dart';
import 'popup_notifikasi.dart';

class DialogPilihPelanggan extends StatefulWidget {
  final CustomerModel? selected;

  const DialogPilihPelanggan({super.key, this.selected});

  @override
  State<DialogPilihPelanggan> createState() => _DialogPilihPelangganState();
}

class _DialogPilihPelangganState extends State<DialogPilihPelanggan> {
  final _service = CustomerDebtService();
  final _searchCtrl = TextEditingController();
  List<CustomerModel> _customers = [];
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
      final res = await _service.listCustomers(search: _searchCtrl.text);
      if (!mounted) return;
      setState(() {
        _customers = res.customers;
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

  Future<void> _quickAddCustomer() async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();

    final created = await showDialog<CustomerModel>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Pelanggan Baru',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              autofocus: true,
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
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(0, 40),
              backgroundColor: AppColors.smartBlue,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              try {
                final detail = await _service.saveCustomer(
                  name: nameCtrl.text,
                  phone: phoneCtrl.text,
                );
                if (ctx.mounted) Navigator.of(ctx).pop(detail.customer);
              } on ApiException catch (e) {
                if (context.mounted) {
                  PopupNotifikasi.show(
                    context,
                    type: NotificationType.error,
                    title: 'Gagal Menambah',
                    message: e.message,
                  );
                }
              }
            },
            child: const Text('Simpan & Pilih'),
          ),
        ],
      ),
    );

    if (created != null && mounted) {
      Navigator.of(context).pop(created);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460, maxHeight: 560),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Pilih Pelanggan',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _quickAddCustomer,
                    icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                    label: const Text('Baru'),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      onSubmitted: (_) => _load(),
                      decoration: const InputDecoration(
                        hintText: 'Cari nama / nomor HP...',
                        prefixIcon: Icon(Icons.search_rounded),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 42),
                      backgroundColor: AppColors.smartBlue,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: _load,
                    child: const Text('Cari'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                        ? Center(child: Text(_error!))
                        : _customers.isEmpty
                            ? const Center(
                                child: Text(
                                  'Belum ada pelanggan.\nKlik "Baru" untuk menambahkan.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: AppColors.textSecondary),
                                ),
                              )
                            : ListView.separated(
                                itemCount: _customers.length,
                                separatorBuilder: (_, __) => const Divider(height: 1),
                                itemBuilder: (_, i) {
                                  final c = _customers[i];
                                  final isSel = widget.selected?.customerId == c.customerId;
                                  final hasDebt = c.totalDebt > 0;
                                  return ListTile(
                                    selected: isSel,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    leading: CircleAvatar(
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
                                    title: Text(
                                      c.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13,
                                      ),
                                    ),
                                    subtitle: Text(
                                      (c.phone ?? '').isNotEmpty ? c.phone! : 'Tanpa nomor HP',
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                    trailing: hasDebt
                                        ? Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.error.withOpacity(0.12),
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              'Bon ${_rp(c.totalDebt)}',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w800,
                                                color: AppColors.error,
                                              ),
                                            ),
                                          )
                                        : const Text(
                                            'Lunas',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.primaryEmerald,
                                            ),
                                          ),
                                    onTap: () => Navigator.of(context).pop(c),
                                  );
                                },
                              ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
