import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/network/dio_client.dart';
import '../core/services/payment_method_service.dart';
import '../core/theme/tema.dart';
import '../models/auth_models.dart';
import '../widgets/glass_card.dart';
import '../widgets/popup_notifikasi.dart';

class HalamanTambahMetodePembayaran extends StatefulWidget {
  final StoreModel store;
  const HalamanTambahMetodePembayaran({super.key, required this.store});

  @override
  State<HalamanTambahMetodePembayaran> createState() => _HalamanTambahMetodePembayaranState();
}

class _HalamanTambahMetodePembayaranState extends State<HalamanTambahMetodePembayaran> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _accNumCtrl = TextEditingController();
  final _accNameCtrl = TextEditingController();
  final _service = PaymentMethodService();

  String _method = 'QRIS';
  String? _qrisPath;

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
      setState(() => _qrisPath = picked.path);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    PopupNotifikasi.showLoading(context, title: 'Menyimpan Metode...');
    try {
      await _service.create(
        method: _method,
        name: _nameCtrl.text,
        accountNumber: _accNumCtrl.text,
        accountName: _accNameCtrl.text,
        qrisFilePath: _method == 'QRIS' ? _qrisPath : null,
      );
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.success,
        title: 'Berhasil Disimpan',
        message: 'Metode pembayaran baru siap digunakan di kasir.',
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
      appBar: AppBar(title: const Text('Tambah Metode', style: TextStyle(fontWeight: FontWeight.w800))),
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
                        DropdownMenuItem(value: 'EWALLET', child: Text('E-Wallet (GoPay, DANA, OVO)')),
                      ],
                      onChanged: (v) => setState(() => _method = v ?? 'QRIS'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _nameCtrl,
                      decoration: InputDecoration(
                        labelText: isQris ? 'Nama QRIS (mis. QRIS Toko)' : 'Nama Bank / E-Wallet *',
                      ),
                      validator: (v) => (v == null || v.trim().length < 2) ? 'Nama wajib diisi' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _accNumCtrl,
                      decoration: InputDecoration(
                        labelText: isQris ? 'NMID / Nomor Merchant (Opsional)' : 'Nomor Rekening / HP *',
                      ),
                      validator: (v) => (!isQris && (v == null || v.trim().isEmpty))
                          ? 'Nomor rekening/akun wajib diisi'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _accNameCtrl,
                      decoration: InputDecoration(
                        labelText: isQris ? 'Nama Merchant (Opsional)' : 'Atas Nama Pemilik *',
                      ),
                      validator: (v) => (!isQris && (v == null || v.trim().isEmpty))
                          ? 'Nama pemilik wajib diisi'
                          : null,
                    ),
                    if (isQris) ...[
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        icon: const Icon(Icons.upload_file_rounded),
                        label: Text(_qrisPath == null ? 'Unggah Gambar QRIS (JPG/PNG)' : 'Ganti Gambar QRIS'),
                        onPressed: _pickQris,
                      ),
                      if (_qrisPath != null) ...[
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.file(File(_qrisPath!), height: 180, fit: BoxFit.contain),
                        ),
                      ],
                    ],
                    const SizedBox(height: 22),
                    GradientButton(label: 'Simpan Metode', icon: Icons.save_rounded, onPressed: _submit),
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
