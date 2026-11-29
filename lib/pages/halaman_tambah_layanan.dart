import 'package:flutter/material.dart';
import '../core/network/dio_client.dart';
import '../core/services/product_service.dart';
import '../models/auth_models.dart';
import '../widgets/glass_card.dart';
import '../widgets/popup_notifikasi.dart';

class HalamanTambahLayanan extends StatefulWidget {
  final StoreModel store;
  const HalamanTambahLayanan({super.key, required this.store});

  @override
  State<HalamanTambahLayanan> createState() => _HalamanTambahLayananState();
}

class _HalamanTambahLayananState extends State<HalamanTambahLayanan> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _skuCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _costCtrl = TextEditingController(text: '0');
  final _unitCtrl = TextEditingController(text: 'Layanan');
  final _service = ProductService();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _skuCtrl.dispose();
    _priceCtrl.dispose();
    _costCtrl.dispose();
    _unitCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    PopupNotifikasi.showLoading(context, title: 'Menyimpan Layanan...');
    try {
      await _service.createService({
        'name': _nameCtrl.text.trim(),
        'sku': _skuCtrl.text.trim(),
        'purchase_price': double.tryParse(_costCtrl.text) ?? 0,
        'selling_price': double.tryParse(_priceCtrl.text) ?? 0,
        'unit': _unitCtrl.text.trim().isEmpty ? 'Layanan' : _unitCtrl.text.trim(),
      });
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.success,
        title: 'Layanan Tersimpan',
        message: 'Layanan baru berhasil ditambahkan.',
        onConfirm: () => Navigator.of(context).pop(true),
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
      appBar: AppBar(title: const Text('Tambah Layanan', style: TextStyle(fontWeight: FontWeight.w800))),
      body: CrystalBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: GlassCard(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(labelText: 'Nama Layanan *'),
                      validator: (v) => (v == null || v.trim().length < 2) ? 'Nama layanan wajib diisi' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(controller: _skuCtrl, decoration: const InputDecoration(labelText: 'Kode / SKU')),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _priceCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Tarif / Harga Jual *'),
                      validator: (v) => (double.tryParse(v ?? '') == null) ? 'Harga wajib angka' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _costCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Biaya Modal / HPP (Opsional)'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(controller: _unitCtrl, decoration: const InputDecoration(labelText: 'Satuan')),
                    const SizedBox(height: 22),
                    GradientButton(label: 'Simpan Layanan', icon: Icons.save_rounded, onPressed: _submit),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
