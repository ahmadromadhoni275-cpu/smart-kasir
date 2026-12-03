import 'package:flutter/material.dart';
import '../core/network/dio_client.dart';
import '../core/services/product_service.dart';
import '../core/theme/tema.dart';
import '../models/auth_models.dart';
import '../models/product_models.dart';
import '../widgets/barcode_scanner_dialog.dart';
import '../widgets/glass_card.dart';
import '../widgets/popup_notifikasi.dart';

class HalamanEditProduk extends StatefulWidget {
  final StoreModel store;
  final ProductModel product;
  const HalamanEditProduk({super.key, required this.store, required this.product});

  @override
  State<HalamanEditProduk> createState() => _HalamanEditProdukState();
}

class _HalamanEditProdukState extends State<HalamanEditProduk> {
  final _formKey = GlobalKey<FormState>();
  final _service = ProductService();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _skuCtrl;
  late final TextEditingController _barcodeCtrl;
  late final TextEditingController _buyPriceCtrl;
  late final TextEditingController _sellPriceCtrl;
  late final TextEditingController _minStockCtrl;
  late final TextEditingController _unitCtrl;

  List<CategoryModel> _categories = [];
  int? _categoryId;
  late String _status;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _nameCtrl = TextEditingController(text: p.name);
    _skuCtrl = TextEditingController(text: p.sku ?? '');
    _barcodeCtrl = TextEditingController(text: p.barcode ?? '');
    _buyPriceCtrl = TextEditingController(text: p.purchasePrice.toStringAsFixed(0));
    _sellPriceCtrl = TextEditingController(text: p.sellingPrice.toStringAsFixed(0));
    _minStockCtrl = TextEditingController(text: p.minStock.toString());
    _unitCtrl = TextEditingController(text: p.unit);
    _categoryId = p.categoryId;
    _status = p.status;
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

    PopupNotifikasi.showLoading(context, title: 'Memperbarui Produk...');
    try {
      await _service.updateProduct(widget.product.productId, {
        'name': _nameCtrl.text.trim(),
        'category_id': _categoryId,
        'sku': _skuCtrl.text.trim(),
        'barcode': _barcodeCtrl.text.trim(),
        'purchase_price': double.tryParse(_buyPriceCtrl.text) ?? 0,
        'selling_price': double.tryParse(_sellPriceCtrl.text) ?? 0,
        'min_stock': int.tryParse(_minStockCtrl.text) ?? 0,
        'unit': _unitCtrl.text.trim().isEmpty ? 'Pcs' : _unitCtrl.text.trim(),
        'status': _status,
      });
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.success,
        title: 'Produk Diperbarui',
        message: 'Perubahan data produk berhasil disimpan.',
        onConfirm: () => Navigator.of(context).pop(true),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.error,
        title: 'Gagal Memperbarui',
        message: e.message,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Edit Produk', style: TextStyle(fontWeight: FontWeight.w800))),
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
                      validator: (v) => (v == null || v.trim().length < 2) ? 'Nama wajib diisi' : null,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int?>(
                      value: _categories.any((c) => c.categoryId == _categoryId) ? _categoryId : null,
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
                            validator: (v) => (double.tryParse(v ?? '') == null) ? 'Wajib angka' : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _minStockCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Stok Minimum'),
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
                    const SizedBox(height: 8),
                    const Text(
                      'Catatan: Perubahan stok dilakukan melalui menu Penyesuaian Stok agar tercatat di riwayat stok.',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 20),
                    GradientButton(
                      label: 'Simpan Perubahan',
                      icon: Icons.check_rounded,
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
