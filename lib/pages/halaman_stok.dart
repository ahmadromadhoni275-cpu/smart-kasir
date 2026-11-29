import 'package:flutter/material.dart';
import '../core/network/dio_client.dart';
import '../core/services/product_service.dart';
import '../core/theme/tema.dart';
import '../models/auth_models.dart';
import '../models/product_models.dart';
import '../widgets/glass_card.dart';
import '../widgets/popup_notifikasi.dart';

class HalamanStok extends StatefulWidget {
  final StoreModel store;
  final ProductModel product;

  const HalamanStok({super.key, required this.store, required this.product});

  @override
  State<HalamanStok> createState() => _HalamanStokState();
}

class _HalamanStokState extends State<HalamanStok> {
  final _formKey = GlobalKey<FormState>();
  final _qtyCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final _service = ProductService();

  String _type = 'IN';

  @override
  void dispose() {
    _qtyCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  int get _previewAfter {
    final q = int.tryParse(_qtyCtrl.text.trim()) ?? 0;
    final before = widget.product.stock;
    if (_type == 'IN') return before + q.abs();
    if (_type == 'OUT') return before - q.abs();
    return before + q;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final qty = int.tryParse(_qtyCtrl.text.trim()) ?? 0;

    PopupNotifikasi.showLoading(context, title: 'Memperbarui Stok...');
    try {
      await _service.adjustStock(
        productId: widget.product.productId,
        type: _type,
        quantity: qty,
        note: _noteCtrl.text,
      );
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.success,
        title: 'Stok Diperbarui',
        message: 'Perubahan stok berhasil disimpan dan dicatat ke riwayat stok.',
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
    final after = _previewAfter;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Penyesuaian Stok', style: TextStyle(fontWeight: FontWeight.w800))),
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
                    Text(
                      widget.product.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.lightGray,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Column(
                            children: [
                              const Text('Stok Saat Ini', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                              Text(
                                '${widget.product.stock} ${widget.product.unit}',
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
                              ),
                            ],
                          ),
                          const Icon(Icons.arrow_forward_rounded, color: AppColors.smartBlue),
                          Column(
                            children: [
                              const Text('Perkiraan Akhir', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                              Text(
                                '$after ${widget.product.unit}',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  color: after < 0 ? AppColors.error : AppColors.primaryEmerald,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: _type,
                      decoration: const InputDecoration(labelText: 'Jenis Penyesuaian'),
                      items: const [
                        DropdownMenuItem(value: 'IN', child: Text('Stok Masuk (Restock / Pembelian)')),
                        DropdownMenuItem(value: 'OUT', child: Text('Stok Keluar (Rusak / Hilang)')),
                        DropdownMenuItem(value: 'ADJUSTMENT', child: Text('Opname / Koreksi (+/-)')),
                      ],
                      onChanged: (v) => setState(() => _type = v ?? 'IN'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _qtyCtrl,
                      keyboardType: const TextInputType.numberWithOptions(signed: true),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: _type == 'ADJUSTMENT' ? 'Selisih Jumlah (mis. -4 atau 5)' : 'Jumlah',
                      ),
                      validator: (v) {
                        final n = int.tryParse(v?.trim() ?? '');
                        if (n == null || n == 0) return 'Masukkan angka selain 0';
                        if (_type != 'ADJUSTMENT' && n < 0) return 'Masukkan angka positif';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _noteCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'Alasan / Catatan *'),
                      validator: (v) => (v == null || v.trim().length < 2) ? 'Catatan wajib diisi' : null,
                    ),
                    const SizedBox(height: 22),
                    GradientButton(
                      label: 'Simpan Penyesuaian',
                      icon: Icons.check_circle_outline_rounded,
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
