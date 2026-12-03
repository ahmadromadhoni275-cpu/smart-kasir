import 'package:flutter/material.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import '../core/services/printer_service.dart';
import '../core/services/settings_service.dart';
import '../core/theme/tema.dart';
import '../widgets/glass_card.dart';
import '../widgets/popup_notifikasi.dart';
import '../core/services/permission_service.dart';

class HalamanPrinter extends StatefulWidget {
  const HalamanPrinter({super.key});

  @override
  State<HalamanPrinter> createState() => _HalamanPrinterState();
}

class _HalamanPrinterState extends State<HalamanPrinter> {
  String _connection = 'BLUETOOTH';
  String _paperSize = '58';
  final _targetCtrl = TextEditingController();

  List<BluetoothInfo> _btDevices = [];
  bool _scanningBt = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final cfg = await SettingsService.loadPrinterConfig();
    if (!mounted) return;
    setState(() {
      _connection = cfg['connection']?.toString() ?? 'BLUETOOTH';
      _paperSize = cfg['paper_size']?.toString() ?? '58';
      _targetCtrl.text = cfg['target']?.toString() ?? '';
    });
  }

  @override
  void dispose() {
    _targetCtrl.dispose();
    super.dispose();
  }

  Future<void> _scanBluetooth() async {
    final allowed = await PermissionService.ensureBluetoothPermissions(context);
    if (!allowed) return;
    setState(() => _scanningBt = true);
    try {
      final list = await PrinterService.scanBluetoothDevices();
      if (!mounted) return;
      setState(() {
        _btDevices = list;
        _scanningBt = false;
      });
      if (list.isEmpty) {
        PopupNotifikasi.show(
          context,
          type: NotificationType.info,
          title: 'Tidak Ada Perangkat',
          message: 'Pasangkan (Pair) printer thermal Anda di pengaturan Bluetooth HP terlebih dahulu, lalu tekan Cari lagi.',
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _scanningBt = false);
      PopupNotifikasi.show(
        context,
        type: NotificationType.error,
        title: 'Gagal Memindai',
        message: e.toString().replaceFirst('Exception: ', ''),
      );
    }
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
      message: 'Printer $_connection (${_paperSize}mm) berhasil disimpan.',
    );
  }

  Future<void> _testPrint() async {
    await SettingsService.savePrinterConfig(
      connection: _connection,
      paperSize: _paperSize,
      target: _targetCtrl.text,
    );
    if (!mounted) return;

    PopupNotifikasi.showLoading(
      context,
      title: 'Menguji Printer...',
      message: 'Mengirim struk percobaan melalui $_connection.',
    );

    try {
      await PrinterService.testPrint(
        connection: _connection,
        paperSize: _paperSize,
        target: _targetCtrl.text.trim(),
      );
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.success,
        title: 'Tes Printer Berhasil',
        message: 'Struk percobaan berhasil dikirim ke printer $_connection.',
      );
    } catch (e) {
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.error,
        title: 'Tes Printer Gagal',
        message: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isBt = _connection == 'BLUETOOTH';
    final isNet = _connection == 'WIFI' || _connection == 'LAN';

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Pengaturan Printer',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  value: _connection,
                  decoration: const InputDecoration(labelText: 'Jenis Koneksi Printer'),
                  items: const [
                    DropdownMenuItem(value: 'BLUETOOTH', child: Text('Bluetooth Thermal')),
                    DropdownMenuItem(value: 'USB_OTG', child: Text('USB OTG / Sistem Android')),
                    DropdownMenuItem(value: 'WIFI', child: Text('WiFi Printer (ESC/POS)')),
                    DropdownMenuItem(value: 'LAN', child: Text('LAN / Ethernet (ESC/POS)')),
                  ],
                  onChanged: (v) => setState(() => _connection = v ?? 'BLUETOOTH'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _paperSize,
                  decoration: const InputDecoration(labelText: 'Ukuran Kertas'),
                  items: const [
                    DropdownMenuItem(value: '58', child: Text('58 mm (Portable)')),
                    DropdownMenuItem(value: '80', child: Text('80 mm (Kasir Meja)')),
                  ],
                  onChanged: (v) => setState(() => _paperSize = v ?? '58'),
                ),
                const SizedBox(height: 12),

                if (isBt) ...[
                  TextField(
                    controller: _targetCtrl,
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: 'MAC Address Printer Bluetooth Terpilih',
                      hintText: 'Tekan tombol Cari Perangkat Bluetooth di bawah',
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: _scanningBt
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.bluetooth_searching_rounded),
                    label: Text(_scanningBt ? 'Mencari Perangkat...' : 'Cari Perangkat Bluetooth'),
                    onPressed: _scanningBt ? null : _scanBluetooth,
                  ),
                  if (_btDevices.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    ..._btDevices.map((d) {
                      final selected = _targetCtrl.text == d.macAdress;
                      return Card(
                        elevation: 0,
                        color: selected ? AppColors.successBackground : AppColors.lightGray,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: ListTile(
                          dense: true,
                          leading: Icon(
                            Icons.print_rounded,
                            color: selected ? AppColors.primaryEmerald : AppColors.smartBlue,
                          ),
                          title: Text(d.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                          subtitle: Text(d.macAdress, style: const TextStyle(fontSize: 11)),
                          trailing: selected
                              ? const Icon(Icons.check_circle_rounded, color: AppColors.primaryEmerald)
                              : const Text('Pilih', style: TextStyle(color: AppColors.smartBlue, fontWeight: FontWeight.w700)),
                          onTap: () => setState(() => _targetCtrl.text = d.macAdress),
                        ),
                      );
                    }),
                  ],
                ] else if (isNet) ...[
                  TextField(
                    controller: _targetCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Alamat IP:Port Printer *',
                      hintText: 'Contoh: 192.168.1.50:9100',
                    ),
                  ),
                ] else ...[
                  const Text(
                    'Mode USB OTG akan menggunakan dialog printer bawaan Android saat mencetak struk.',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ],

                const SizedBox(height: 20),
                GradientButton(label: 'Simpan Konfigurasi', icon: Icons.save_rounded, onPressed: _save),
                const SizedBox(height: 10),
                GradientButton(
                  label: 'Tes Printer ($_connection)',
                  icon: Icons.print_rounded,
                  colors: const [AppColors.primaryEmerald, AppColors.iceCyan],
                  onPressed: _testPrint,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
