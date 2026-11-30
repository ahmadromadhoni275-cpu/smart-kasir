import 'package:flutter/material.dart';
import '../core/services/settings_service.dart';
import '../core/theme/tema.dart';
import '../widgets/glass_card.dart';
import '../widgets/popup_notifikasi.dart';

class HalamanPrinter extends StatefulWidget {
  const HalamanPrinter({super.key});

  @override
  State<HalamanPrinter> createState() => _HalamanPrinterState();
}

class _HalamanPrinterState extends State<HalamanPrinter> {
  String _connection = 'BLUETOOTH';
  String _paperSize = '58';
  final _targetCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final cfg = await SettingsService.loadPrinterConfig();
    if (!mounted) return;
    setState(() {
      _connection = cfg['connection'] ?? 'BLUETOOTH';
      _paperSize = cfg['paper_size'] ?? '58';
      _targetCtrl.text = cfg['target'] ?? '';
    });
  }

  @override
  void dispose() {
    _targetCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await SettingsService.savePrinterConfig(
      connection: _connection,
      paperSize: _paperSize,
      target: _targetCtrl.text,
    );
    if (!mounted) return;
    PopupNotifikasi.show(
      context,
      type: NotificationType.success,
      title: 'Konfigurasi Disimpan',
      message: 'Printer $_connection (${_paperSize}mm) siap digunakan untuk cetak struk.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final isNetwork = _connection == 'WIFI' || _connection == 'LAN';
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Pengaturan Printer', style: TextStyle(fontWeight: FontWeight.w800))),
      body: CrystalBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<String>(
                      value: _connection,
                      decoration: const InputDecoration(labelText: 'Jenis Koneksi Printer'),
                      items: const [
                        DropdownMenuItem(value: 'BLUETOOTH', child: Text('Bluetooth Thermal')),
                        DropdownMenuItem(value: 'USB_OTG', child: Text('USB OTG')),
                        DropdownMenuItem(value: 'WIFI', child: Text('WiFi Printer')),
                        DropdownMenuItem(value: 'LAN', child: Text('LAN / Ethernet')),
                      ],
                      onChanged: (v) => setState(() => _connection = v ?? 'BLUETOOTH'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: _paperSize,
                      decoration: const InputDecoration(labelText: 'Ukuran Kertas'),
                      items: const [
                        DropdownMenuItem(value: '58', child: Text('58 mm (Kecil / Portable)')),
                        DropdownMenuItem(value: '80', child: Text('80 mm (Kasir Meja)')),
                      ],
                      onChanged: (v) => setState(() => _paperSize = v ?? '58'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _targetCtrl,
                      decoration: InputDecoration(
                        labelText: isNetwork
                            ? 'Alamat IP:Port (mis. 192.168.1.50:9100)'
                            : 'Nama / MAC Address Perangkat Printer',
                      ),
                    ),
                    const SizedBox(height: 20),
                    GradientButton(label: 'Simpan Konfigurasi Printer', icon: Icons.print_rounded, onPressed: _save),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
