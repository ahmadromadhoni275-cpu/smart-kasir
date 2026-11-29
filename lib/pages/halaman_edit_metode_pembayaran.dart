import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/network/dio_client.dart';
import '../core/services/payment_method_service.dart';
import '../models/auth_models.dart';
import '../models/payment_method_models.dart';
import '../widgets/glass_card.dart';
import '../widgets/popup_notifikasi.dart';

class HalamanEditMetodePembayaran extends StatefulWidget {
  final StoreModel store;
  final PaymentMethodModel item;

  const HalamanEditMetodePembayaran({
    super.key,
    required this.store,
    required this.item,
  });

  @override
  State<HalamanEditMetodePembayaran> createState() => _HalamanEditMetodePembayaranState();
}

class _HalamanEditMetodePembayaranState extends State<HalamanEditMetodePembayaran> {
  final _formKey = GlobalKey<FormState>();
  final _service = PaymentMethodService();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _accNumCtrl;
  late final TextEditingController _accNameCtrl;
  late String _method;
  late String _status;
  String? _newQrisPath;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.item.name);
    _accNumCtrl = TextEditingController(text: widget.item.accountNumber ?? '');
    _accNameCtrl = TextEditingController(text: widget.item.accountName ?? '');
    _method = widget.item.method;
    _status = widget.item.status;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _accNumCtrl.dispose();
    _accNameCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickQris() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked != null && mounted) {
      setState(() => _newQrisPath = picked.path);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    PopupNotifikasi.showLoading(context, title: 'Memperbarui Metode...');
    try {
      await _service.update(
        paymentMethodId: widget.item.paymentMethodId,
        method: _method,
        name: _nameCtrl.text,
        status: _status,
        accountNumber: _accNumCtrl.text,
        accountName: _accNameCtrl.text,
        qrisFilePath: _method == 'QRIS' ? _newQrisPath : null,
      );
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.success,
        title: 'Berhasil Diperbarui',
        message: 'Perubahan metode pembayaran telah disimpan.',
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
    final isQris = _method == 'QRIS';
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Edit Metode', style: TextStyle(fontWeight: FontWeight.w800))),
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
                    DropdownButtonFormField<String>(
                      value: _method,
                      decoration: const InputDecoration(labelText: 'Jenis Metode *'),
                      items: const [
                        DropdownMenuItem(value: 'QRIS', child: Text('QRIS')),
                        DropdownMenuItem(value: 'TRANSFER', child: Text('Transfer Bank')),
                        DropdownMenuItem(value: 'EWALLET', child: Text('E-Wallet')),
                      ],
                      onChanged: (v) => setState(() => _method = v ?? 'QRIS'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(labelText: 'Nama Metode *'),
                      validator: (v) => (v == null || v.trim().length < 2) ? 'Nama wajib diisi' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _accNumCtrl,
                      decoration: InputDecoration(
                        labelText: isQris ? 'NMID / Nomor Merchant' : 'Nomor Rekening / HP *',
                      ),
                      validator: (v) => (!isQris && (v == null || v.trim().isEmpty))
                          ? 'Nomor rekening/akun wajib diisi'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _accNameCtrl,
                      decoration: InputDecoration(
                        labelText: isQris ? 'Nama Merchant' : 'Atas Nama Pemilik *',
                      ),
                      validator: (v) => (!isQris && (v == null || v.trim().isEmpty))
                          ? 'Nama pemilik wajib diisi'
                          : null,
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
                    if (isQris) ...[
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        icon: const Icon(Icons.upload_file_rounded),
                        label: const Text('Ganti Gambar QRIS'),
                        onPressed: _pickQris,
                      ),
                      const SizedBox(height: 10),
                      if (_newQrisPath != null)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.file(File(_newQrisPath!), height: 170, fit: BoxFit.contain),
                        )
                      else if (widget.item.qrisImageUrl != null)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.network(widget.item.qrisImageUrl!, height: 170, fit: BoxFit.contain),
                        ),
                    ],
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
