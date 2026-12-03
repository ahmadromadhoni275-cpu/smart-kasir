import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import '../../models/auth_models.dart';
import '../../models/transaction_models.dart';
import 'settings_service.dart';

class PrinterService {
  static int _lineWidth(String paperSize) => paperSize == '80' ? 48 : 32;

  static String _rp(double v) {
    final neg = v < 0;
    final s = v.abs().toStringAsFixed(0);
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      final idx = s.length - i;
      buf.write(s[i]);
      if (idx > 1 && idx % 3 == 1) buf.write('.');
    }
    return '${neg ? '-' : ''}Rp $buf';
  }

  static String _lr(String left, String right, int width) {
    final space = width - left.length - right.length;
    if (space <= 1) return '$left $right';
    return '$left${' ' * space}$right';
  }

  static String _center(String text, int width) {
    if (text.length >= width) return text;
    final pad = ((width - text.length) / 2).floor();
    return '${' ' * pad}$text';
  }

  static List<int> _textToEscPos(String content) {
    final bytes = <int>[];
    bytes.addAll([0x1B, 0x40]); // ESC @ (Init printer)
    bytes.addAll(utf8.encode(content));
    bytes.addAll([0x0A, 0x0A, 0x0A]); // Feed 3 baris
    bytes.addAll([0x1D, 0x56, 0x42, 0x00]); // Cut paper (jika didukung)
    return bytes;
  }

  // =========================================================
  // SCAN BLUETOOTH
  // =========================================================

  static Future<List<BluetoothInfo>> scanBluetoothDevices() async {
    final enabled = await PrintBluetoothThermal.bluetoothEnabled;
    if (!enabled) {
      throw Exception('Bluetooth HP belum aktif. Nyalakan Bluetooth lalu coba lagi.');
    }
    final granted = await PrintBluetoothThermal.isPermissionBluetoothGranted;
    if (!granted) {
      throw Exception('Izin Bluetooth belum diberikan. Aktifkan izin Perangkat Sekitar di pengaturan HP.');
    }
    return await PrintBluetoothThermal.pairedBluetooths;
  }

  // =========================================================
  // BANGUN TEKS STRUK (58mm / 80mm)
  // =========================================================

  static String buildReceiptText(StoreModel store, TransactionDetailModel t, String paperSize) {
    final w = _lineWidth(paperSize);
    final line = '-' * w;
    final buf = StringBuffer();

    final storeName = t.store['name']?.toString() ?? store.name;
    final address = t.store['address']?.toString() ?? store.address ?? '';
    final phone = t.store['phone']?.toString() ?? store.phone ?? '';
    final footer = t.store['receipt_footer']?.toString() ?? store.receiptFooter ?? 'Terima kasih telah berbelanja!';

    buf.writeln(_center(storeName.toUpperCase(), w));
    if (address.isNotEmpty) buf.writeln(_center(address, w));
    if (phone.isNotEmpty) buf.writeln(_center('Telp: $phone', w));
    buf.writeln(line);
    buf.writeln(_lr('Invoice', t.invoiceNumber, w));
    buf.writeln(_lr('Tanggal', t.createdAt, w));
    buf.writeln(_lr('Kasir', t.cashierName, w));
    if (t.tableName != null && t.tableName!.isNotEmpty) {
      buf.writeln(_lr('Meja', t.tableName!, w));
    }
    buf.writeln(line);

    for (final item in t.items) {
      final tag = item.orderType != null ? ' [${item.orderType == 'DINE_IN' ? 'DI' : 'TA'}]' : '';
      buf.writeln('${item.productName}$tag');
      buf.writeln(_lr('${item.quantity}x ${_rp(item.price)}', _rp(item.subtotal), w));
    }

    buf.writeln(line);
    buf.writeln(_lr('Subtotal', _rp(t.subtotal), w));
    if (t.discount > 0) buf.writeln(_lr('Diskon', '-${_rp(t.discount)}', w));
    if (t.tax > 0) buf.writeln(_lr('Pajak', _rp(t.tax), w));
    buf.writeln(_lr('TOTAL', _rp(t.grandTotal), w));
    buf.writeln(line);

    for (final p in t.payments) {
      buf.writeln(_lr(p.paymentMethodName, _rp(p.amount), w));
    }
    buf.writeln(_lr('Dibayar', _rp(t.totalPaid), w));
    buf.writeln(_lr('Kembalian', _rp(t.changeAmount), w));
    buf.writeln(line);
    buf.writeln(_center(footer, w));

    return buf.toString();
  }

  // =========================================================
  // CETAK FISIK (BLUETOOTH / WIFI / LAN / USB OTG)
  // =========================================================

  static Future<void> _sendRawBytes({
    required String connection,
    required String target,
    required List<int> bytes,
    required Future<Uint8List> Function() pdfFallbackBuilder,
    required String jobName,
  }) async {
    if (connection == 'BLUETOOTH') {
      if (target.isEmpty) {
        throw Exception('Pilih perangkat printer Bluetooth terlebih dahulu di Pengaturan Printer.');
      }
      final connected = await PrintBluetoothThermal.connectionStatus;
      if (!connected) {
        final ok = await PrintBluetoothThermal.connect(macPrinterAddress: target);
        if (!ok) {
          throw Exception('Gagal terhubung ke printer Bluetooth ($target). Pastikan printer menyala.');
        }
      }
      final printed = await PrintBluetoothThermal.writeBytes(bytes);
      if (!printed) {
        throw Exception('Printer Bluetooth gagal mencetak data.');
      }
      return;
    }

    if (connection == 'WIFI' || connection == 'LAN') {
      if (target.isEmpty) {
        throw Exception('Isi alamat IP:Port printer (misal 192.168.1.50:9100) di Pengaturan Printer.');
      }
      final parts = target.split(':');
      final host = parts[0].trim();
      final port = parts.length > 1 ? (int.tryParse(parts[1].trim()) ?? 9100) : 9100;

      final socket = await Socket.connect(host, port, timeout: const Duration(seconds: 6));
      try {
        socket.add(bytes);
        await socket.flush();
      } finally {
        await socket.close();
      }
      return;
    }

    // USB_OTG: gunakan layanan cetak sistem Android / PDF
    final pdfBytes = await pdfFallbackBuilder();
    await Printing.layoutPdf(name: jobName, onLayout: (_) async => pdfBytes);
  }

  // =========================================================
  // TES PRINTER (SEMUA KONEKSI)
  // =========================================================

  static Future<void> testPrint({
    required String connection,
    required String paperSize,
    required String target,
  }) async {
    final w = _lineWidth(paperSize);
    final line = '=' * w;
    final text = StringBuffer()
      ..writeln(_center('SMART KASIR', w))
      ..writeln(_center('TES CETAK PRINTER', w))
      ..writeln(line)
      ..writeln(_lr('Koneksi', connection, w))
      ..writeln(_lr('Kertas', '$paperSize mm', w))
      ..writeln(_lr('Target', target.isEmpty ? 'Sistem' : target, w))
      ..writeln(line)
      ..writeln(_center('Printer siap digunakan!', w));

    await _sendRawBytes(
      connection: connection,
      target: target,
      bytes: _textToEscPos(text.toString()),
      jobName: 'Tes_Printer_SmartKasir',
      pdfFallbackBuilder: () => _buildSimpleTextPdf(text.toString(), paperSize),
    );
  }

  static Future<void> printTransactionPhysical(StoreModel store, TransactionDetailModel t) async {
    final cfg = await SettingsService.loadPrinterConfig();
    final connection = cfg['connection']?.toString() ?? 'BLUETOOTH';
    final paperSize = cfg['paper_size']?.toString() ?? '58';
    final target = cfg['target']?.toString() ?? '';

    final text = buildReceiptText(store, t, paperSize);
    await _sendRawBytes(
      connection: connection,
      target: target,
      bytes: _textToEscPos(text),
      jobName: 'Struk_${t.invoiceNumber}',
      pdfFallbackBuilder: () => buildTransactionPdf(store, t, paperSize),
    );
  }

  // =========================================================
  // PDF & BAGIKAN STRUK
  // =========================================================

  static Future<Uint8List> _buildSimpleTextPdf(String content, String paperSize) async {
    final doc = pw.Document();
    final pageFormat = paperSize == '80' ? PdfPageFormat.roll80 : PdfPageFormat.roll57;
    doc.addPage(
      pw.Page(
        pageFormat: pageFormat,
        margin: const pw.EdgeInsets.all(8),
        build: (_) => pw.Text(content, style: pw.TextStyle(font: pw.Font.courier(), fontSize: 8.5)),
      ),
    );
    return doc.save();
  }

  static Future<Uint8List> buildTransactionPdf(StoreModel store, TransactionDetailModel t, String paperSize) async {
    final text = buildReceiptText(store, t, paperSize);
    return _buildSimpleTextPdf(text, paperSize);
  }

  static Future<void> printPdfReceipt(StoreModel store, TransactionDetailModel t) async {
    final cfg = await SettingsService.loadPrinterConfig();
    final paperSize = cfg['paper_size']?.toString() ?? '58';
    final pdfBytes = await buildTransactionPdf(store, t, paperSize);
    await Printing.layoutPdf(name: 'Struk_${t.invoiceNumber}.pdf', onLayout: (_) async => pdfBytes);
  }

  static Future<void> shareReceiptPdf(StoreModel store, TransactionDetailModel t) async {
    final cfg = await SettingsService.loadPrinterConfig();
    final paperSize = cfg['paper_size']?.toString() ?? '58';
    final pdfBytes = await buildTransactionPdf(store, t, paperSize);

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/Struk_${t.invoiceNumber}.pdf');
    await file.writeAsBytes(pdfBytes, flush: true);

    await Share.shareXFiles(
      [XFile(file.path)],
      subject: 'Struk ${t.invoiceNumber}',
      text: 'Struk transaksi ${t.invoiceNumber} - ${t.store['name'] ?? store.name}',
    );
  }

  static Future<void> shareReceiptText(StoreModel store, TransactionDetailModel t) async {
    final text = buildReceiptText(store, t, '58');
    await Share.share(text, subject: 'Struk ${t.invoiceNumber}');
  }
}
