import 'package:flutter/material.dart';
import '../core/network/dio_client.dart';
import '../core/services/product_service.dart';
import '../models/auth_models.dart';
import '../models/product_models.dart';
import '../widgets/glass_card.dart';
import '../widgets/popup_notifikasi.dart';

class HalamanEditLayanan extends StatefulWidget {
  final StoreModel store;
  final ProductModel serviceItem;

  const HalamanEditLayanan({
    super.key,
    required this.store,
    required this.serviceItem,
  });

  @override
  State<HalamanEditLayanan> createState() => _HalamanEditLayananState();
}

class _HalamanEditLayananState extends State<HalamanEditLayanan> {
  final _formKey = GlobalKey<FormState>();
  final _service = ProductService();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _skuCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _costCtrl;
  late final TextEditingController _unitCtrl;
  late String _status;

  @override
  void initState() {
    super.initState();
    final s = widget.serviceItem;
    _nameCtrl = TextEditingController(text: s.name);
    _skuCtrl = TextEditingController(text: s.sku ?? '');
    _priceCtrl = TextEditingController(text: s.sellingPrice.toStringAsFixed(0));
    _costCtrl = TextEditingController(text: s.purchasePrice.toStringAsFixed(0));
    _unitCtrl = TextEditingController(text: s.unit);
    _status = s.status;
  }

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
    PopupNotifikasi.showLoading(context, title: 'Memperbarui Layanan...');
    try {
      await _service.updateProduct(widget.serviceItem.productId, {
        'name': _nameCtrl.text.trim(),
        'sku': _skuCtrl.text.trim(),
        'purchase_price': double.tryParse(_costCtrl.text) ?? 0,
        'selling_price': double.tryParse(_priceCtrl.text) ?? 0,
        'unit': _unitCtrl.text.trim().isEmpty ? 'Layanan' : _unitCtrl.text.trim(),
        'status': _status,
      });
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.success,
        title: 'Layanan Diperbarui',
        message: 'Perubahan layanan berhasil disimpan.',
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
      appBar: AppBar(title: const Text('Edit Layanan', style: TextStyle(fontWeight: FontWeight.w800))),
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
                      validator: (v) => (v == null || v.trim().length < 2) ? 'Wajib diisi' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(controller: _skuCtrl, decoration: const InputDecoration(labelText: 'Kode / SKU')),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _priceCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Tarif / Harga Jual *'),
                      validator: (v) => (double.tryParse(v ?? '') == null) ? 'Wajib angka' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _costCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Biaya Modal / HPP'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(controller: _unitCtrl, decoration: const InputDecoration(labelText: 'Satuan')),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: _status,
                      decoration: const InputDecoration(labelText: 'Status'),
                      items: const [
                        DropdownMenuItem(value: 'ACTIVE', child: Text('Aktif')),
                        DropdownMenuItem(value: 'INACTIVE', child: Text('Nonaktif')),
                      ],
                      onChanged: (v) => setState(() => _status = v ?? 'ACTIVE'),
                    ),
                    const SizedBox(height: 22),
                    GradientButton(label: 'Simpan Perubahan', icon: Icons.check_rounded, onPressed: _submit),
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
