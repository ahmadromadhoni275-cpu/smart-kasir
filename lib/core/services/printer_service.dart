import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:mobile_scanner/mobile_scanner.dart';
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

  static String _localDateTimeNow() {
    final dt = DateTime.now().toLocal();
    String p(int n) => n.toString().padLeft(2, '0');
    return '${dt.year}-${p(dt.month)}-${p(dt.day)} ${p(dt.hour)}:${p(dt.minute)}:${p(dt.second)}';
  }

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
    final t = text.trim();
    if (t.length >= width) return t;
    final pad = ((width - t.length) / 2).floor();
    return '${' ' * pad}$t';
  }

  /// Bungkus teks per kata agar tidak pernah terpotong di tengah kata.
  static List<String> _wrapWords(String text, int maxWidth) {
    final List<String> result = [];
    final paragraphs = text.replaceAll('\r\n', '\n').split('\n');

    for (final rawPara in paragraphs) {
      final para = rawPara.trim();
      if (para.isEmpty) {
        result.add('');
        continue;
      }

      final words = para.split(RegExp(r'\s+'));
      String current = '';

      for (final word in words) {
        if (word.isEmpty) continue;

        if (current.isEmpty) {
          if (word.length <= maxWidth) {
            current = word;
          } else {
            for (int i = 0; i < word.length; i += maxWidth) {
              final end = (i + maxWidth > word.length) ? word.length : i + maxWidth;
              final chunk = word.substring(i, end);
              if (end < word.length) {
                result.add(chunk);
              } else {
                current = chunk;
              }
            }
          }
        } else if (current.length + 1 + word.length <= maxWidth) {
          current = '$current $word';
        } else {
          result.add(current);
          if (word.length <= maxWidth) {
            current = word;
          } else {
            current = '';
            for (int i = 0; i < word.length; i += maxWidth) {
              final end = (i + maxWidth > word.length) ? word.length : i + maxWidth;
              final chunk = word.substring(i, end);
              if (end < word.length) {
                result.add(chunk);
              } else {
                current = chunk;
              }
            }
          }
        }
      }

      if (current.isNotEmpty) {
        result.add(current);
      }
    }

    return result;
  }

  static List<int> _buildReceiptEscPosBytes(StoreModel store, TransactionDetailModel t, String paperSize) {
    final w = _lineWidth(paperSize);
    final doubleWidthMax = w ~/ 2; // 16 karakter di 58mm, 24 di 80mm
    final line = '-' * w;

    final businessName = store.businessName.trim();
    final storeName = (t.store['name']?.toString() ?? store.name).trim();
    final headerTitle = (businessName.isNotEmpty ? businessName : storeName).toUpperCase();
    final showBranch = storeName.isNotEmpty &&
        storeName.toLowerCase() != headerTitle.toLowerCase();
    final address = (t.store['address']?.toString() ?? store.address ?? '').trim();
    final phone = (t.store['phone']?.toString() ?? store.phone ?? '').trim();
    final footer = (t.store['receipt_footer']?.toString() ?? store.receiptFooter ?? 'Terima kasih telah berbelanja!').trim();

    final bytes = <int>[];
    bytes.addAll([0x1B, 0x40]); // ESC @ Init printer

    // HEADER RATA TENGAH + AUTO UKURAN FONT SESUAI PANJANG TEKS
    bytes.addAll([0x1B, 0x61, 0x01]); // Center
    bytes.addAll([0x1B, 0x45, 0x01]); // Bold ON
    if (headerTitle.length <= doubleWidthMax) {
      bytes.addAll([0x1D, 0x21, 0x11]);
      bytes.addAll(utf8.encode('$headerTitle\n'));
    } else {
      bytes.addAll([0x1D, 0x21, 0x01]);
      for (final hLine in _wrapWords(headerTitle, w)) {
        bytes.addAll(utf8.encode('$hLine\n'));
      }
    }

    // RESET NORMAL, TETAP RATA TENGAH + WORD-WRAP UNTUK CABANG/ALAMAT/TELP
    bytes.addAll([0x1D, 0x21, 0x00]); // Normal size
    bytes.addAll([0x1B, 0x45, 0x00]); // Bold OFF
    if (showBranch) {
      for (final bLine in _wrapWords(storeName, w)) {
        bytes.addAll(utf8.encode('$bLine\n'));
      }
    }
    if (address.isNotEmpty) {
      for (final aLine in _wrapWords(address, w)) {
        bytes.addAll(utf8.encode('$aLine\n'));
      }
    }
    if (phone.isNotEmpty) {
      for (final pLine in _wrapWords('Telp: $phone', w)) {
        bytes.addAll(utf8.encode('$pLine\n'));
      }
    }

    // BODY RATA KIRI
    bytes.addAll([0x1B, 0x61, 0x00]); // Left align
    final body = StringBuffer();
    body.writeln(line);
    body.writeln(_lr('Invoice', t.invoiceNumber, w));
    body.writeln(_lr('Tanggal', t.createdAt, w));
    body.writeln(_lr('Kasir', t.cashierName, w));
    if (t.customerName != null && t.customerName!.trim().isNotEmpty) {
      body.writeln(_lr('Pelanggan', t.customerName!.trim(), w));
    }
    if (t.tableName != null && t.tableName!.isNotEmpty) {
      body.writeln(_lr('Meja', t.tableName!, w));
    }
    body.writeln(line);

    for (final item in t.items) {
      final tag = item.orderType != null ? ' [${item.orderType == 'DINE_IN' ? 'DI' : 'TA'}]' : '';
      for (final iLine in _wrapWords('${item.productName}$tag', w)) {
        body.writeln(iLine);
      }
      body.writeln(_lr('${item.quantity}x ${_rp(item.price)}', _rp(item.subtotal), w));
    }

    body.writeln(line);
    body.writeln(_lr('Subtotal', _rp(t.subtotal), w));
    if (t.discount > 0) body.writeln(_lr('Diskon', '-${_rp(t.discount)}', w));
    if (t.tax > 0) body.writeln(_lr('Pajak', _rp(t.tax), w));
    bytes.addAll(utf8.encode(body.toString()));

    // TOTAL TEBAL
    bytes.addAll([0x1B, 0x45, 0x01]); // Bold ON
    bytes.addAll(utf8.encode('${_lr('TOTAL', _rp(t.grandTotal), w)}\n'));
    bytes.addAll([0x1B, 0x45, 0x00]); // Bold OFF

    if (t.debtSettlementAmount > 0) {
      bytes.addAll(utf8.encode('${_lr('Bayar Bon Lama', _rp(t.debtSettlementAmount), w)}\n'));
      bytes.addAll([0x1B, 0x45, 0x01]);
      bytes.addAll(utf8.encode('${_lr('TOTAL TAGIHAN', _rp(t.grandTotal + t.debtSettlementAmount), w)}\n'));
      bytes.addAll([0x1B, 0x45, 0x00]);
    }

    final payBuf = StringBuffer();
    payBuf.writeln(line);
    if (t.payments.isEmpty && t.debtAmount > 0) {
      payBuf.writeln(_lr('Metode', 'KASBON', w));
    } else {
      for (final p in t.payments) {
        payBuf.writeln(_lr(p.paymentMethodName, _rp(p.amount), w));
      }
    }
    payBuf.writeln(_lr('Dibayar', _rp(t.totalPaid), w));
    bytes.addAll(utf8.encode(payBuf.toString()));

    if (t.debtAmount > 0) {
      bytes.addAll([0x1B, 0x45, 0x01]); // Bold ON
      bytes.addAll(utf8.encode('${_lr('KASBON', _rp(t.debtAmount), w)}\n'));
      bytes.addAll([0x1B, 0x45, 0x00]); // Bold OFF
    } else {
      bytes.addAll(utf8.encode('${_lr('Kembalian', _rp(t.changeAmount), w)}\n'));
    }

    bytes.addAll(utf8.encode('$line\n'));

    // FOOTER RATA TENGAH + WORD-WRAP PER KATA
    bytes.addAll([0x1B, 0x61, 0x01]);
    for (final fLine in _wrapWords(footer, w)) {
      bytes.addAll(utf8.encode('$fLine\n'));
    }
    bytes.addAll([0x1B, 0x61, 0x00]);

    bytes.addAll([0x0A, 0x0A, 0x0A]); // Feed 3 baris
    bytes.addAll([0x1D, 0x56, 0x42, 0x00]); // Cut paper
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
  // BANGUN TEKS STRUK (58mm / 80mm — UNTUK SHARE TEKS & PDF)
  // =========================================================

  static String buildReceiptText(StoreModel store, TransactionDetailModel t, String paperSize) {
    final w = _lineWidth(paperSize);
    final line = '-' * w;
    final buf = StringBuffer();

    final businessName = store.businessName.trim();
    final storeName = (t.store['name']?.toString() ?? store.name).trim();
    final headerTitle = (businessName.isNotEmpty ? businessName : storeName).toUpperCase();
    final showBranch = storeName.isNotEmpty &&
        storeName.toLowerCase() != headerTitle.toLowerCase();
    final address = (t.store['address']?.toString() ?? store.address ?? '').trim();
    final phone = (t.store['phone']?.toString() ?? store.phone ?? '').trim();
    final footer = (t.store['receipt_footer']?.toString() ?? store.receiptFooter ?? 'Terima kasih telah berbelanja!').trim();

    for (final hLine in _wrapWords(headerTitle, w)) {
      buf.writeln(_center(hLine, w));
    }
    if (showBranch) {
      for (final bLine in _wrapWords(storeName, w)) {
        buf.writeln(_center(bLine, w));
      }
    }
    if (address.isNotEmpty) {
      for (final aLine in _wrapWords(address, w)) {
        buf.writeln(_center(aLine, w));
      }
    }
    if (phone.isNotEmpty) {
      for (final pLine in _wrapWords('Telp: $phone', w)) {
        buf.writeln(_center(pLine, w));
      }
    }
    buf.writeln(line);
    buf.writeln(_lr('Invoice', t.invoiceNumber, w));
    buf.writeln(_lr('Tanggal', t.createdAt, w));
    buf.writeln(_lr('Kasir', t.cashierName, w));
    if (t.customerName != null && t.customerName!.trim().isNotEmpty) {
      buf.writeln(_lr('Pelanggan', t.customerName!.trim(), w));
    }
    if (t.tableName != null && t.tableName!.isNotEmpty) {
      buf.writeln(_lr('Meja', t.tableName!, w));
    }
    buf.writeln(line);

    for (final item in t.items) {
      final tag = item.orderType != null ? ' [${item.orderType == 'DINE_IN' ? 'DI' : 'TA'}]' : '';
      for (final iLine in _wrapWords('${item.productName}$tag', w)) {
        buf.writeln(iLine);
      }
      buf.writeln(_lr('${item.quantity}x ${_rp(item.price)}', _rp(item.subtotal), w));
    }

    buf.writeln(line);
    buf.writeln(_lr('Subtotal', _rp(t.subtotal), w));
    if (t.discount > 0) buf.writeln(_lr('Diskon', '-${_rp(t.discount)}', w));
    if (t.tax > 0) buf.writeln(_lr('Pajak', _rp(t.tax), w));
    buf.writeln(_lr('TOTAL', _rp(t.grandTotal), w));
    if (t.debtSettlementAmount > 0) {
      buf.writeln(_lr('Bayar Bon Lama', _rp(t.debtSettlementAmount), w));
      buf.writeln(_lr('TOTAL TAGIHAN', _rp(t.grandTotal + t.debtSettlementAmount), w));
    }
    buf.writeln(line);

    if (t.payments.isEmpty && t.debtAmount > 0) {
      buf.writeln(_lr('Metode', 'KASBON', w));
    } else {
      for (final p in t.payments) {
        buf.writeln(_lr(p.paymentMethodName, _rp(p.amount), w));
      }
    }
    buf.writeln(_lr('Dibayar', _rp(t.totalPaid), w));
    if (t.debtAmount > 0) {
      buf.writeln(_lr('KASBON', _rp(t.debtAmount), w));
    } else {
      buf.writeln(_lr('Kembalian', _rp(t.changeAmount), w));
    }
    buf.writeln(line);
    for (final fLine in _wrapWords(footer, w)) {
      buf.writeln(_center(fLine, w));
    }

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
  // TES PRINTER (SEMUA KONEKSI — HEADER BESAR + WAKTU LOKAL)
  // =========================================================

  static Future<void> testPrint({
    required String connection,
    required String paperSize,
    required String target,
  }) async {
    final w = _lineWidth(paperSize);
    final line = '-' * w;
    final nowLocal = _localDateTimeNow();

    final bytes = <int>[];
    bytes.addAll([0x1B, 0x40]); // Init
    bytes.addAll([0x1B, 0x61, 0x01, 0x1B, 0x45, 0x01, 0x1D, 0x21, 0x11]); // Center + Bold + Big
    bytes.addAll(utf8.encode('SMART KASIR\n'));
    bytes.addAll([0x1D, 0x21, 0x00, 0x1B, 0x45, 0x00]); // Normal
    bytes.addAll(utf8.encode('Struk Uji Coba Printer\n\n'));

    bytes.addAll([0x1B, 0x61, 0x00]); // Left
    bytes.addAll(utf8.encode('$line\n'));
    bytes.addAll(utf8.encode('${_lr('Tipe Koneksi', connection, w)}\n'));
    bytes.addAll(utf8.encode('${_lr('Ukuran Kertas', '$paperSize mm', w)}\n'));
    if (target.isNotEmpty) {
      bytes.addAll(utf8.encode('${_lr('Target', target, w)}\n'));
    }
    bytes.addAll(utf8.encode('$line\n\n'));

    bytes.addAll([0x1B, 0x61, 0x01]); // Center
    bytes.addAll(utf8.encode('Printer siap digunakan!\n'));
    bytes.addAll(utf8.encode('$nowLocal\n'));
    bytes.addAll([0x1B, 0x61, 0x00]);
    bytes.addAll([0x0A, 0x0A, 0x0A]);
    bytes.addAll([0x1D, 0x56, 0x42, 0x00]);

    final plainFallback = StringBuffer()
      ..writeln(_center('SMART KASIR', w))
      ..writeln(_center('Struk Uji Coba Printer', w))
      ..writeln(line)
      ..writeln(_lr('Tipe Koneksi', connection, w))
      ..writeln(_lr('Ukuran Kertas', '$paperSize mm', w))
      ..writeln(line)
      ..writeln(_center('Printer siap digunakan!', w))
      ..writeln(_center(nowLocal, w));

    await _sendRawBytes(
      connection: connection,
      target: target,
      bytes: bytes,
      jobName: 'Tes_Printer_SmartKasir',
      pdfFallbackBuilder: () => _buildSimpleTextPdf(plainFallback.toString(), paperSize),
    );
  }

  static Future<void> printTransactionPhysical(StoreModel store, TransactionDetailModel t) async {
    final cfg = await SettingsService.loadPrinterConfig();
    final connection = cfg['connection']?.toString() ?? 'BLUETOOTH';
    final paperSize = cfg['paper_size']?.toString() ?? '58';
    final target = cfg['target']?.toString() ?? '';

    await _sendRawBytes(
      connection: connection,
      target: target,
      bytes: _buildReceiptEscPosBytes(store, t, paperSize),
      jobName: 'Struk_${t.invoiceNumber}',
      pdfFallbackBuilder: () => buildTransactionPdf(store, t, paperSize),
    );
  }

  // =========================================================
  // QRIS & INFO TRANSFER / E-WALLET
  // =========================================================

  static Future<Uint8List> _downloadBytes(String imageUrl) async {
    final httpClient = HttpClient();
    httpClient.connectionTimeout = const Duration(seconds: 8);
    try {
      final req = await httpClient.getUrl(Uri.parse(imageUrl));
      final res = await req.close();
      if (res.statusCode != 200) {
        throw Exception('Gagal mengunduh gambar QRIS (HTTP ${res.statusCode}).');
      }
      final builder = BytesBuilder(copy: false);
      await for (final chunk in res) {
        builder.add(chunk);
      }
      return builder.takeBytes();
    } finally {
      httpClient.close();
    }
  }

  /// Baca isi teks QRIS (000201...) langsung dari gambar poster tanpa perlu potong manual
  static Future<String?> _extractQrPayloadFromBytes(Uint8List rawBytes) async {
    File? tempFile;
    MobileScannerController? scanner;
    try {
      final dir = await getTemporaryDirectory();
      tempFile = File('${dir.path}/qris_scan_${DateTime.now().millisecondsSinceEpoch}.png');
      await tempFile.writeAsBytes(rawBytes, flush: true);

      scanner = MobileScannerController(
        autoStart: false,
        formats: const [BarcodeFormat.qrCode],
      );
      final capture = await scanner.analyzeImage(tempFile.path);
      if (capture == null || capture.barcodes.isEmpty) return null;

      for (final bc in capture.barcodes) {
        final v = bc.rawValue?.trim() ?? '';
        if (v.startsWith('000201')) return v;
      }
      final first = capture.barcodes.first.rawValue?.trim() ?? '';
      return first.isNotEmpty ? first : null;
    } catch (_) {
      return null;
    } finally {
      try {
        await scanner?.dispose();
      } catch (_) {}
      try {
        if (tempFile != null && await tempFile.exists()) {
          await tempFile.delete();
        }
      } catch (_) {}
    }
  }

  /// Render teks QRIS menjadi QR hitam-putih murni lalu ubah ke strip ESC/POS (GS v 0).
  /// Kompatibel dengan semua printer thermal 58mm/80mm (anti "2BFQR CREAT ERR!").
  static Future<List<int>> _qrPayloadToEscPosRaster(String payload, String paperSize) async {
    final int size = paperSize == '80' ? 448 : 320;
    const double pad = 16.0;
    final double qrSize = size - (pad * 2);

    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(size.toDouble(), size.toDouble()),
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Container(
          width: size.toDouble(),
          height: size.toDouble(),
          color: PdfColors.white,
          padding: const pw.EdgeInsets.all(pad),
          child: pw.Center(
            child: pw.BarcodeWidget(
              barcode: pw.Barcode.qrCode(),
              data: payload,
              width: qrSize,
              height: qrSize,
              drawText: false,
            ),
          ),
        ),
      ),
    );

    final pdfBytes = await doc.save();
    final rasterPage = await Printing.raster(pdfBytes, pages: const [0], dpi: 72.0).first;
    final int w = rasterPage.width;
    final int hTotal = rasterPage.height;
    final Uint8List rgba = rasterPage.pixels;

    final int bytesPerRow = (w + 7) ~/ 8;
    final int xL = bytesPerRow & 0xFF;
    final int xH = (bytesPerRow >> 8) & 0xFF;

    final raster = <int>[];
    const int stripHeight = 24;

    for (int startY = 0; startY < hTotal; startY += stripHeight) {
      final int h = (startY + stripHeight > hTotal) ? (hTotal - startY) : stripHeight;
      final int yL = h & 0xFF;
      final int yH = (h >> 8) & 0xFF;

      raster.addAll([0x1D, 0x76, 0x30, 0x00, xL, xH, yL, yH]);

      for (int y = startY; y < startY + h; y++) {
        for (int xByte = 0; xByte < bytesPerRow; xByte++) {
          int b = 0;
          for (int bit = 0; bit < 8; bit++) {
            final int x = xByte * 8 + bit;
            if (x < w) {
              final int idx = (y * w + x) * 4;
              final int r = rgba[idx];
              final int g = rgba[idx + 1];
              final int bl = rgba[idx + 2];
              final double lum = 0.299 * r + 0.587 * g + 0.114 * bl;
              if (lum < 128) {
                b |= (1 << (7 - bit));
              }
            }
          }
          raster.add(b);
        }
      }
    }

    return raster;
  }

  /// Fallback raster tajam per strip 24 baris jika gambar bukan QR standar
  static Future<List<int>> _rawBytesToEscPosRaster(Uint8List rawBytes, String paperSize) async {
    final codec = await ui.instantiateImageCodec(rawBytes);
    final frame = await codec.getNextFrame();
    final srcImg = frame.image;

    final int canvasW = paperSize == '80' ? 448 : 320;
    const int pad = 12;
    final int innerW = canvasW - (pad * 2);
    final int innerH = ((srcImg.height * innerW) / srcImg.width).round().clamp(64, 900);
    final int canvasH = innerH + (pad * 2);

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(
      recorder,
      ui.Rect.fromLTWH(0, 0, canvasW.toDouble(), canvasH.toDouble()),
    );
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, canvasW.toDouble(), canvasH.toDouble()),
      ui.Paint()..color = const ui.Color(0xFFFFFFFF),
    );
    canvas.drawImageRect(
      srcImg,
      ui.Rect.fromLTWH(0, 0, srcImg.width.toDouble(), srcImg.height.toDouble()),
      ui.Rect.fromLTWH(pad.toDouble(), pad.toDouble(), innerW.toDouble(), innerH.toDouble()),
      ui.Paint()..filterQuality = ui.FilterQuality.none,
    );

    final picture = recorder.endRecording();
    final outImg = await picture.toImage(canvasW, canvasH);
    srcImg.dispose();

    try {
      final byteData = await outImg.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (byteData == null) {
        throw Exception('Gagal membaca piksel gambar QRIS.');
      }

      final int bytesPerRow = canvasW ~/ 8;
      final int xL = bytesPerRow & 0xFF;
      final int xH = (bytesPerRow >> 8) & 0xFF;
      final rgba = byteData.buffer.asUint8List();

      final raster = <int>[];
      const int stripHeight = 24;

      for (int startY = 0; startY < canvasH; startY += stripHeight) {
        final int h = (startY + stripHeight > canvasH) ? (canvasH - startY) : stripHeight;
        final int yL = h & 0xFF;
        final int yH = (h >> 8) & 0xFF;

        raster.addAll([0x1D, 0x76, 0x30, 0x00, xL, xH, yL, yH]);

        for (int y = startY; y < startY + h; y++) {
          for (int xByte = 0; xByte < bytesPerRow; xByte++) {
            int b = 0;
            for (int bit = 0; bit < 8; bit++) {
              final int x = xByte * 8 + bit;
              final int idx = (y * canvasW + x) * 4;
              final int r = rgba[idx];
              final int g = rgba[idx + 1];
              final int bl = rgba[idx + 2];
              final double lum = 0.299 * r + 0.587 * g + 0.114 * bl;
              if (lum < 120) {
                b |= (1 << (7 - bit));
              }
            }
            raster.add(b);
          }
        }
      }
      return raster;
    } finally {
      outImg.dispose();
    }
  }

  /// Cetak QRIS + nominal langsung ke printer thermal aktif (QR hitam-putih murni anti CREAT ERR)
  static Future<void> printQrisImagePhysical({
    required String label,
    required double amount,
    required String qrisImageUrl,
  }) async {
    final cfg = await SettingsService.loadPrinterConfig();
    final connection = cfg['connection']?.toString() ?? 'BLUETOOTH';
    final paperSize = cfg['paper_size']?.toString() ?? '58';
    final target = cfg['target']?.toString() ?? '';

    final rawBytes = await _downloadBytes(qrisImageUrl);
    final qrPayload = await _extractQrPayloadFromBytes(rawBytes);

    if (connection == 'USB_OTG') {
      final doc = pw.Document();
      doc.addPage(
        pw.Page(
          pageFormat: paperSize == '80' ? PdfPageFormat.roll80 : PdfPageFormat.roll57,
          margin: const pw.EdgeInsets.all(8),
          build: (_) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Text(label, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
              pw.SizedBox(height: 4),
              pw.Text('TAGIHAN: ${_rp(amount)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
              pw.SizedBox(height: 8),
              if (qrPayload != null)
                pw.Center(
                  child: pw.BarcodeWidget(
                    barcode: pw.Barcode.qrCode(),
                    data: qrPayload,
                    width: 140,
                    height: 140,
                    drawText: false,
                  ),
                )
              else
                pw.Center(child: pw.Image(pw.MemoryImage(rawBytes), width: 135, fit: pw.BoxFit.contain)),
              pw.SizedBox(height: 6),
              pw.Text('Scan QRIS di atas untuk membayar', style: const pw.TextStyle(fontSize: 8)),
            ],
          ),
        ),
      );
      await Printing.layoutPdf(name: 'QRIS_${amount.toStringAsFixed(0)}', onLayout: (_) async => doc.save());
      return;
    }

    final List<int> qrEscPos = qrPayload != null
        ? await _qrPayloadToEscPosRaster(qrPayload, paperSize)
        : await _rawBytesToEscPosRaster(rawBytes, paperSize);

    final bytes = <int>[];
    bytes.addAll([0x1B, 0x40]); // Init
    bytes.addAll([0x1B, 0x61, 0x01]); // Center
    bytes.addAll([0x1B, 0x45, 0x01]); // Bold ON
    bytes.addAll(utf8.encode('$label\n'));
    bytes.addAll([0x1D, 0x21, 0x01]); // Double height
    bytes.addAll(utf8.encode('TAGIHAN: ${_rp(amount)}\n'));
    bytes.addAll([0x1D, 0x21, 0x00, 0x1B, 0x45, 0x00]); // Normal
    bytes.addAll(utf8.encode('\n'));
    bytes.addAll(qrEscPos);
    bytes.addAll(utf8.encode('\nScan QRIS di atas untuk membayar\n'));
    bytes.addAll([0x1B, 0x61, 0x00]);
    bytes.addAll([0x0A, 0x0A, 0x0A]);
    bytes.addAll([0x1D, 0x56, 0x42, 0x00]);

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
      const chunkSize = 128;
      for (int i = 0; i < bytes.length; i += chunkSize) {
        final end = (i + chunkSize > bytes.length) ? bytes.length : i + chunkSize;
        final ok = await PrintBluetoothThermal.writeBytes(bytes.sublist(i, end));
        if (!ok) throw Exception('Printer Bluetooth gagal mencetak QRIS.');
        await Future.delayed(const Duration(milliseconds: 35));
      }
      await Future.delayed(const Duration(milliseconds: 150));
      return;
    }

    // WIFI / LAN
    await _sendRawBytes(
      connection: connection,
      target: target,
      bytes: bytes,
      jobName: 'QRIS_${amount.toStringAsFixed(0)}',
      pdfFallbackBuilder: () => _buildSimpleTextPdf('$label\nTAGIHAN: ${_rp(amount)}', paperSize),
    );
  }

  /// Cetak slip instruksi pembayaran Transfer Bank / E-Wallet dengan teks besar & jelas
  static Future<void> printTransferInfoPhysical({
    required String label,
    required double amount,
    String? accountInfo,
  }) async {
    final cfg = await SettingsService.loadPrinterConfig();
    final connection = cfg['connection']?.toString() ?? 'BLUETOOTH';
    final paperSize = cfg['paper_size']?.toString() ?? '58';
    final target = cfg['target']?.toString() ?? '';
    final w = _lineWidth(paperSize);
    final line = '-' * w;
    final info = (accountInfo ?? '').trim();
    final nowLocal = _localDateTimeNow();

    if (connection == 'USB_OTG') {
      final doc = pw.Document();
      doc.addPage(
        pw.Page(
          pageFormat: paperSize == '80' ? PdfPageFormat.roll80 : PdfPageFormat.roll57,
          margin: const pw.EdgeInsets.all(8),
          build: (_) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Text('INFO PEMBAYARAN', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9)),
              pw.SizedBox(height: 2),
              pw.Text(label.toUpperCase(), textAlign: pw.TextAlign.center, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
              pw.SizedBox(height: 6),
              pw.Text('TAGIHAN:', style: const pw.TextStyle(fontSize: 9)),
              pw.Text(_rp(amount), style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 15)),
              pw.Divider(thickness: 0.7),
              if (info.isNotEmpty) ...[
                pw.Text('Tujuan Transfer / E-Wallet:', style: const pw.TextStyle(fontSize: 8.5)),
                pw.SizedBox(height: 4),
                pw.Text(
                  info,
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12),
                ),
                pw.Divider(thickness: 0.7),
              ],
              pw.Text(
                'Mohon tunjukkan bukti bayar ke kasir setelah selesai',
                textAlign: pw.TextAlign.center,
                style: const pw.TextStyle(fontSize: 8),
              ),
              pw.SizedBox(height: 4),
              pw.Text(nowLocal, style: const pw.TextStyle(fontSize: 7.5)),
            ],
          ),
        ),
      );
      await Printing.layoutPdf(name: 'InfoBayar_${amount.toStringAsFixed(0)}', onLayout: (_) async => doc.save());
      return;
    }

    final bytes = <int>[];
    bytes.addAll([0x1B, 0x40]); // Init
    bytes.addAll([0x1B, 0x61, 0x01]); // Center
    bytes.addAll([0x1B, 0x45, 0x01]); // Bold ON
    bytes.addAll(utf8.encode('INFO PEMBAYARAN\n'));
    for (final lLine in _wrapWords(label.toUpperCase(), w)) {
      bytes.addAll(utf8.encode('$lLine\n'));
    }
    bytes.addAll(utf8.encode('$line\n'));

    // Nominal besar (double height + bold)
    bytes.addAll([0x1D, 0x21, 0x01]);
    bytes.addAll(utf8.encode('TAGIHAN: ${_rp(amount)}\n'));
    bytes.addAll([0x1D, 0x21, 0x00, 0x1B, 0x45, 0x00]); // Normal
    bytes.addAll(utf8.encode('$line\n'));

    if (info.isNotEmpty) {
      bytes.addAll(utf8.encode('Tujuan Transfer / E-Wallet:\n\n'));
      bytes.addAll([0x1B, 0x45, 0x01, 0x1D, 0x21, 0x01]);
      for (final iLine in _wrapWords(info, w)) {
        bytes.addAll(utf8.encode('$iLine\n'));
      }
      bytes.addAll([0x1D, 0x21, 0x00, 0x1B, 0x45, 0x00]);
      bytes.addAll(utf8.encode('\n$line\n'));
    }

    for (final fLine in _wrapWords('Mohon tunjukkan bukti bayar ke kasir setelah selesai.', w)) {
      bytes.addAll(utf8.encode('$fLine\n'));
    }
    bytes.addAll(utf8.encode('$nowLocal\n'));
    bytes.addAll([0x1B, 0x61, 0x00]);
    bytes.addAll([0x0A, 0x0A, 0x0A]);
    bytes.addAll([0x1D, 0x56, 0x42, 0x00]);

    await _sendRawBytes(
      connection: connection,
      target: target,
      bytes: bytes,
      jobName: 'InfoBayar_${amount.toStringAsFixed(0)}',
      pdfFallbackBuilder: () => _buildSimpleTextPdf('$label\nTAGIHAN: ${_rp(amount)}\n$info', paperSize),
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
    final businessName = store.businessName.trim();
    final storeName = (t.store['name']?.toString() ?? store.name).trim();
    final headerTitle = (businessName.isNotEmpty ? businessName : storeName).toUpperCase();
    final showBranch = storeName.isNotEmpty &&
        storeName.toLowerCase() != headerTitle.toLowerCase();
    final address = (t.store['address']?.toString() ?? store.address ?? '').trim();
    final phone = (t.store['phone']?.toString() ?? store.phone ?? '').trim();

    final bodyLines = buildReceiptText(store, t, paperSize).split('\n');
    final firstSep = bodyLines.indexWhere((l) => l.startsWith('---'));
    final bodyOnly = firstSep >= 0 ? bodyLines.sublist(firstSep).join('\n') : bodyLines.join('\n');

    final double headerFontSize = headerTitle.length <= 16
        ? 13
        : (headerTitle.length <= 24 ? 10.5 : 9.5);

    final doc = pw.Document();
    final pageFormat = paperSize == '80' ? PdfPageFormat.roll80 : PdfPageFormat.roll57;
    doc.addPage(
      pw.Page(
        pageFormat: pageFormat,
        margin: const pw.EdgeInsets.all(8),
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Center(
              child: pw.Text(
                headerTitle,
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(font: pw.Font.courierBold(), fontSize: headerFontSize),
              ),
            ),
            if (showBranch)
              pw.Center(
                child: pw.Text(
                  storeName,
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(font: pw.Font.courier(), fontSize: 8.5),
                ),
              ),
            if (address.isNotEmpty)
              pw.Center(
                child: pw.Text(
                  address,
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(font: pw.Font.courier(), fontSize: 8),
                ),
              ),
            if (phone.isNotEmpty)
              pw.Center(
                child: pw.Text(
                  'Telp: $phone',
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(font: pw.Font.courier(), fontSize: 8),
                ),
              ),
            pw.SizedBox(height: 2),
            pw.Text(bodyOnly, style: pw.TextStyle(font: pw.Font.courier(), fontSize: 8.5)),
          ],
        ),
      ),
    );
    return doc.save();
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
