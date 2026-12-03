import 'package:flutter/material.dart';
import '../core/network/dio_client.dart';
import '../core/services/product_service.dart';
import '../core/theme/tema.dart';
import '../models/auth_models.dart';
import '../models/product_models.dart';
import '../widgets/barcode_scanner_dialog.dart';
import '../widgets/glass_card.dart';
import '../widgets/popup_notifikasi.dart';

class HalamanTambahProduk extends StatefulWidget {
  final StoreModel store;
  const HalamanTambahProduk({super.key, required this.store});

  @override
  State<HalamanTambahProduk> createState() => _HalamanTambahProdukState();
}

class _HalamanTambahProdukState extends State<HalamanTambahProduk> {
  final _formKey = GlobalKey<FormState>();
  final _service = ProductService();

  final _nameCtrl = TextEditingController();
  final _skuCtrl = TextEditingController();
  final _barcodeCtrl = TextEditingController();
  final _buyPriceCtrl = TextEditingController(text: '0');
  final _sellPriceCtrl = TextEditingController();
  final _stockCtrl = TextEditingController(text: '0');
  final _minStockCtrl = TextEditingController(text: '0');
  final _unitCtrl = TextEditingController(text: 'Pcs');

  List<CategoryModel> _categories = [];
  int? _categoryId;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final cats = await _service.getCategories(onlyActive: true);
      if (mounted) setState(() => _categories = cats);
    } catch (_) {}
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _skuCtrl.dispose();
    _barcodeCtrl.dispose();
    _buyPriceCtrl.dispose();
    _sellPriceCtrl.dispose();
    _stockCtrl.dispose();
    _minStockCtrl.dispose();
    _unitCtrl.dispose();
    super.dispose();
  }

  Future<void> _scanBarcode() async {
    final code = await BarcodeScannerPage.scan(context);
    if (code != null && code.isNotEmpty && mounted) {
      setState(() => _barcodeCtrl.text = code);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    PopupNotifikasi.showLoading(context, title: 'Menyimpan Produk...');
    try {
      await _service.createProduct({
        'name': _nameCtrl.text.trim(),
        'category_id': _categoryId,
        'sku': _skuCtrl.text.trim(),
        'barcode': _barcodeCtrl.text.trim(),
        'purchase_price': double.tryParse(_buyPriceCtrl.text) ?? 0,
        'selling_price': double.tryParse(_sellPriceCtrl.text) ?? 0,
        'stock': int.tryParse(_stockCtrl.text) ?? 0,
        'min_stock': int.tryParse(_minStockCtrl.text) ?? 0,
        'unit': _unitCtrl.text.trim().isEmpty ? 'Pcs' : _unitCtrl.text.trim(),
      });
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.success,
        title: 'Produk Tersimpan',
        message: 'Produk baru berhasil ditambahkan ke cabang ini.',
        onConfirm: () => Navigator.of(context).pop(true),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.error,
        title: 'Gagal Menyimpan',
        message: e.message,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Tambah Produk', style: TextStyle(fontWeight: FontWeight.w800))),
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
                      decoration: const InputDecoration(labelText: 'Nama Produk *'),
                      validator: (v) => (v == null || v.trim().length < 2) ? 'Nama produk wajib diisi' : null,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int?>(
                      value: _categoryId,
                      decoration: const InputDecoration(labelText: 'Kategori'),
                      items: [
                        const DropdownMenuItem<int?>(value: null, child: Text('Tanpa Kategori')),
                        ..._categories.map(
                          (c) => DropdownMenuItem<int?>(value: c.categoryId, child: Text(c.name)),
                        ),
                      ],
                      onChanged: (v) => setState(() => _categoryId = v),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _skuCtrl,
                            decoration: const InputDecoration(labelText: 'SKU'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: _barcodeCtrl,
                            decoration: InputDecoration(
                              labelText: 'Barcode',
                              suffixIcon: IconButton(
                                tooltip: 'Scan Barcode',
                                icon: const Icon(Icons.qr_code_scanner_rounded, color: AppColors.smartBlue),
                                onPressed: _scanBarcode,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _buyPriceCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Harga Beli (HPP)'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: _sellPriceCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Harga Jual *'),
                            validator: (v) =>
                                (double.tryParse(v ?? '') == null) ? 'Harga jual wajib angka' : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _stockCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Stok Awal'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: _minStockCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Stok Min'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: _unitCtrl,
                            decoration: const InputDecoration(labelText: 'Satuan'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    GradientButton(
                      label: 'Simpan Produk',
                      icon: Icons.save_rounded,
                      onPressed: _submit,
                    ),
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
