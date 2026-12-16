import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:printing/printing.dart';
import '../../models/auth_models.dart';
import '../../models/shift_models.dart';
import 'permission_service.dart';
import 'settings_service.dart';

class ReportPrinterService {
  static String _rp(num? v) {
    final val = v ?? 0;
    final neg = val < 0;
    final s = val.abs().toStringAsFixed(0);
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      final idx = s.length - i;
      buf.write(s[i]);
      if (idx > 1 && idx % 3 == 1) buf.write('.');
    }
    return '${neg ? '-' : ''}Rp$buf';
  }

  static String _nowLocal() {
    final n = DateTime.now();
    String two(int x) => x.toString().padLeft(2, '0');
    return '${n.year}-${two(n.month)}-${two(n.day)} ${two(n.hour)}:${two(n.minute)}:${two(n.second)}';
  }

  static String _line(int width, [String ch = '-']) => List.filled(width, ch).join();

  static String _lr(String left, String right, int width) {
    final l = left.trim();
    final r = right.trim();
    if (l.length + r.length + 1 <= width) {
      return '$l${' ' * (width - l.length - r.length)}$r';
    }
    final maxLeft = (width - r.length - 1).clamp(4, width);
    final cutLeft = l.length > maxLeft ? l.substring(0, maxLeft) : l;
    final space = (width - cutLeft.length - r.length).clamp(1, width);
    return '$cutLeft${' ' * space}$r';
  }

  static String _center(String text, int width) {
    final t = text.trim();
    if (t.length >= width) return t.substring(0, width);
    final pad = ((width - t.length) / 2).floor();
    return '${' ' * pad}$t';
  }

  static List<int> _buildEscPosBytes(dynamic report, StoreModel store, String paperSize) {
    final width = paperSize == '80' ? 48 : 32;
    final period = report['period'] ?? {};
    final sales = report['sales'] ?? {};
    final profit = report['profit'] ?? {};
    final payments = report['payments'] ?? {};
    final List<dynamic> payItems = (payments['items'] is List) ? payments['items'] : [];
    final List<dynamic> productsOut = (report['products_out'] is List) ? report['products_out'] : [];
    final List<dynamic> returnItems = (report['return_items'] is List) ? report['return_items'] : [];
    final cash = report['cash_summary'] ?? {};
    final debt = report['debt_summary'];

    final sb = StringBuffer();
    sb.writeln(_center('LAPORAN PENJUALAN', width));
    sb.writeln(_center(store.businessName, width));
    sb.writeln(_center(store.name, width));
    sb.writeln(_center('${period['date_from'] ?? ''} s/d ${period['date_to'] ?? ''}', width));
    sb.writeln(_center('Cetak: ${_nowLocal()}', width));
    sb.writeln(_line(width, '='));

    // 1. Ringkasan Penjualan
    sb.writeln('RINGKASAN PENJUALAN');
    sb.writeln(_lr('Jml Transaksi', '${sales['tx_count'] ?? 0}', width));
    sb.writeln(_lr('Penjualan Kotor', _rp(sales['gross_sales'] as num?), width));
    sb.writeln(_lr('Total Diskon', _rp(sales['total_discount'] as num?), width));
    sb.writeln(_lr('Total Pajak', _rp(sales['total_tax'] as num?), width));
    sb.writeln(_lr('Total Retur', '-${_rp(sales['total_refund'] as num?)}', width));
    sb.writeln(_lr('OMZET BERSIH', _rp(sales['net_sales'] as num?), width));
    sb.writeln(_lr('HPP Bersih', _rp(profit['net_hpp'] as num?), width));
    sb.writeln(_lr('LABA KOTOR', _rp(profit['gross_profit'] as num?), width));
    sb.writeln(_line(width));

    // 2. Uang Masuk per Metode Pembayaran
    sb.writeln('UANG MASUK PER METODE');
    if (payItems.isEmpty) {
      sb.writeln('  (Belum ada penerimaan)');
    } else {
      for (final p in payItems) {
        final label = '${p['label'] ?? p['method']} (${p['tx_count']}x)';
        sb.writeln(_lr(label, _rp(p['total_amount'] as num?), width));
        final ref = (p['refund_amount'] as num?) ?? 0;
        if (ref > 0) {
          sb.writeln(_lr('  - Refund', '-${_rp(ref)}', width));
          sb.writeln(_lr('  = Neto', _rp(p['net_amount'] as num?), width));
        }
      }
    }
    sb.writeln(_lr('TOTAL MASUK', _rp(payments['grand_total'] as num?), width));
    sb.writeln(_line(width));

    // 3. Ringkasan Kasbon & Piutang (jika ada)
    if (debt is Map) {
      final newDebtCount = (debt['new_debt_count'] as num?)?.toInt() ?? 0;
      final newDebtAmount = (debt['new_debt_amount'] as num?) ?? 0;
      final debtPaidCount = (debt['debt_paid_count'] as num?)?.toInt() ?? 0;
      final debtPaidAmount = (debt['debt_paid_amount'] as num?) ?? 0;
      final debtPaidCash = (debt['debt_paid_cash'] as num?) ?? 0;
      final debtPaidNonCash = (debt['debt_paid_non_cash'] as num?) ?? 0;
      final outCount = ((debt['outstanding_debt_count'] ?? debt['active_debt_count']) as num?)?.toInt() ?? 0;
      final outAmount = ((debt['total_outstanding_debt'] ?? debt['outstanding_amount']) as num?) ?? 0;

      if (newDebtCount > 0 || debtPaidCount > 0 || outAmount > 0) {
        sb.writeln('KASBON & PIUTANG');
        sb.writeln(_lr('Kasbon Baru (${newDebtCount}x)', _rp(newDebtAmount), width));
        sb.writeln(_lr('Pelunasan (${debtPaidCount}x)', _rp(debtPaidAmount), width));
        if (debtPaidAmount > 0) {
          sb.writeln(_lr('  Tunai', _rp(debtPaidCash), width));
          sb.writeln(_lr('  Non-Tunai', _rp(debtPaidNonCash), width));
        }
        sb.writeln(_lr('Sisa Piutang (${outCount}x)', _rp(outAmount), width));
        sb.writeln(_line(width));
      }
    }

    // 4. Ringkasan Kas Shift
    final openCash = (cash['opening_cash'] as num?) ?? 0;
    final cashIn = (cash['cash_in'] as num?) ?? 0;
    final cashOut = (cash['cash_out'] as num?) ?? 0;
    if (openCash > 0 || cashIn > 0 || cashOut > 0) {
      sb.writeln('REKAP KAS SHIFT');
      sb.writeln(_lr('Modal Awal', _rp(openCash), width));
      sb.writeln(_lr('Kas Masuk', _rp(cashIn), width));
      sb.writeln(_lr('Kas Keluar', '-${_rp(cashOut)}', width));
      sb.writeln(_line(width));
    }

    // 5. Barang Keluar (Hasil Jual)
    sb.writeln('BARANG KELUAR (${productsOut.length} item)');
    if (productsOut.isEmpty) {
      sb.writeln('  (Tidak ada penjualan)');
    } else {
      for (final it in productsOut) {
        final name = '${it['product_name'] ?? '-'}';
        final qty = '${it['total_qty'] ?? 0}x';
        sb.writeln(name.length > width ? name.substring(0, width) : name);
        sb.writeln(_lr('  $qty', _rp(it['total_revenue'] as num?), width));
      }
    }
    sb.writeln(_line(width));

    // 6. Barang Retur
    sb.writeln('BARANG RETUR (${returnItems.length} item)');
    if (returnItems.isEmpty) {
      sb.writeln('  (Tidak ada retur)');
    } else {
      for (final r in returnItems) {
        final name = '${r['product_name'] ?? '-'}';
        final qty = '${r['quantity'] ?? 0}x (${r['refund_method'] ?? ''})';
        sb.writeln(name.length > width ? name.substring(0, width) : name);
        sb.writeln(_lr('  $qty', '-${_rp(r['amount'] as num?)}', width));
      }
    }
    sb.writeln(_line(width, '='));
    sb.writeln(_center('Smart Kasir POS', width));
    sb.writeln('\n\n\n');

    final List<int> bytes = [
      0x1B, 0x40, // ESC @ init printer
      ...utf8.encode(sb.toString()),
      0x1D, 0x56, 0x41, 0x10, // Partial cut
    ];
    return bytes;
  }

  static List<int> _buildShiftEscPosBytes(ShiftModel shift, StoreModel store, String paperSize) {
    final width = paperSize == '80' ? 48 : 32;
    final sb = StringBuffer();

    sb.writeln(_center('LAPORAN SHIFT KASIR', width));
    sb.writeln(_center(store.businessName, width));
    sb.writeln(_center(store.name, width));
    sb.writeln(_center('Cetak: ${_nowLocal()}', width));
    sb.writeln(_line(width, '='));

    sb.writeln(_lr('Shift', shift.shiftName ?? 'Shift #${shift.shiftId}', width));
    sb.writeln(_lr('Kasir', shift.cashierName, width));
    sb.writeln(_lr('Status', shift.status, width));
    sb.writeln(_lr('Dibuka', shift.openedAt, width));
    sb.writeln(_lr('Ditutup', shift.closedAt ?? '-', width));
    sb.writeln(_lr('Jml Transaksi', '${shift.transactionCount}', width));
    sb.writeln(_line(width));

    sb.writeln('REKAP KAS');
    sb.writeln(_lr('Modal Awal', _rp(shift.openingCash), width));
    sb.writeln(_lr('Kas Masuk', _rp(shift.totalCashIn), width));
    sb.writeln(_lr('Kas Keluar', _rp(shift.totalCashOut), width));
    sb.writeln(_lr('Tunai Bersih', _rp(shift.netCashSales), width));
    sb.writeln(_lr('KAS SEHARUSNYA', _rp(shift.expectedCash), width));

    if (shift.status == 'CLOSED') {
      sb.writeln(_lr('KAS FISIK', _rp(shift.actualCash), width));
      final diffPrefix = shift.difference >= 0 ? '+' : '';
      sb.writeln(_lr('SELISIH', '$diffPrefix${_rp(shift.difference)}', width));
    }

    if (shift.paymentBreakdown.isNotEmpty) {
      sb.writeln(_line(width));
      sb.writeln('RINGKASAN PEMBAYARAN');
      for (final p in shift.paymentBreakdown) {
        sb.writeln(_lr('${p.method} (${p.txCount}x)', _rp(p.totalAmount), width));
      }
    }

    final debt = shift.debtSummary;
    if (debt != null) {
      final newDebtCount = (debt['new_debt_count'] as num?)?.toInt() ?? 0;
      final newDebtAmount = (debt['new_debt_amount'] as num?) ?? 0;
      final debtPaidCount = (debt['debt_paid_count'] as num?)?.toInt() ?? 0;
      final debtPaidAmount = (debt['debt_paid_amount'] as num?) ?? 0;
      final debtPaidCash = (debt['debt_paid_cash'] as num?) ?? 0;
      final debtPaidNonCash = (debt['debt_paid_non_cash'] as num?) ?? 0;

      if (newDebtCount > 0 || debtPaidCount > 0) {
        sb.writeln(_line(width));
        sb.writeln('RINGKASAN KASBON SHIFT');
        sb.writeln(_lr('Kasbon Baru (${newDebtCount}x)', _rp(newDebtAmount), width));
        sb.writeln(_lr('Pelunasan (${debtPaidCount}x)', _rp(debtPaidAmount), width));
        if (debtPaidAmount > 0) {
          sb.writeln(_lr('  Tunai', _rp(debtPaidCash), width));
          sb.writeln(_lr('  Non-Tunai', _rp(debtPaidNonCash), width));
        }
      }
    }

    sb.writeln(_line(width, '='));
    sb.writeln(_center('Smart Kasir POS', width));
    sb.writeln('\n\n\n');

    return [
      0x1B, 0x40,
      ...utf8.encode(sb.toString()),
      0x1D, 0x56, 0x41, 0x10,
    ];
  }

  /// Cetak Laporan Shift otomatis mengikuti koneksi printer yang aktif.
  static Future<String> printShiftAuto(
    BuildContext context, {
    required ShiftModel shift,
    required StoreModel store,
  }) async {
    final cfg = await SettingsService.loadPrinterConfig();
    final connection = (cfg['connection']?.toString() ?? 'USB_OTG').toUpperCase();
    final paperSize = cfg['paper_size']?.toString() ?? '58';
    final target = (cfg['target']?.toString() ?? '').trim();

    if (connection == 'BLUETOOTH') {
      final allowed = await PermissionService.ensureBluetoothPermissions(context);
      if (!allowed) throw Exception('Izin Bluetooth ditolak.');
      if (target.isEmpty) {
        throw Exception('Printer Bluetooth belum dipilih di menu Printer.');
      }

      bool connected = await PrintBluetoothThermal.connectionStatus;
      if (!connected) {
        connected = await PrintBluetoothThermal.connect(macPrinterAddress: target);
      }
      if (!connected) {
        throw Exception('Gagal terhubung ke printer Bluetooth ($target). Pastikan printer menyala.');
      }

      final bytes = _buildShiftEscPosBytes(shift, store, paperSize);
      final ok = await PrintBluetoothThermal.writeBytes(bytes);
      if (!ok) throw Exception('Gagal mengirim laporan shift ke printer Bluetooth.');
      return 'Bluetooth Thermal (${paperSize}mm)';
    }

    if (connection == 'WIFI' || connection == 'LAN') {
      if (target.isEmpty) {
        throw Exception('Alamat IP:Port printer $connection belum diatur di menu Printer.');
      }
      final parts = target.split(':');
      final host = parts.first.trim();
      final port = parts.length > 1 ? (int.tryParse(parts[1].trim()) ?? 9100) : 9100;

      final socket = await Socket.connect(host, port, timeout: const Duration(seconds: 6));
      try {
        socket.add(_buildShiftEscPosBytes(shift, store, paperSize));
        await socket.flush();
      } finally {
        await socket.close();
      }
      return '$connection ($host:$port • ${paperSize}mm)';
    }

    await printShiftPdf(shift: shift, store: store);
    return 'Sistem Print Android (USB OTG / PDF)';
  }

  /// Cetak atau simpan PDF Laporan Shift.
  static Future<void> printShiftPdf({
    required ShiftModel shift,
    required StoreModel store,
  }) async {
    final doc = pw.Document();
    final diffPrefix = shift.difference >= 0 ? '+' : '';

    final debt = shift.debtSummary;
    final newDebtCount = (debt?['new_debt_count'] as num?)?.toInt() ?? 0;
    final newDebtAmount = (debt?['new_debt_amount'] as num?) ?? 0;
    final debtPaidCount = (debt?['debt_paid_count'] as num?)?.toInt() ?? 0;
    final debtPaidAmount = (debt?['debt_paid_amount'] as num?) ?? 0;
    final debtPaidCash = (debt?['debt_paid_cash'] as num?) ?? 0;
    final debtPaidNonCash = (debt?['debt_paid_non_cash'] as num?) ?? 0;
    final hasDebtActivity = newDebtCount > 0 || debtPaidCount > 0;
    final debtSectionNo = shift.paymentBreakdown.isNotEmpty ? 3 : 2;

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (_) => [
          pw.Text('LAPORAN SHIFT KASIR', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 4),
          pw.Text('${store.businessName} — ${store.name}', style: const pw.TextStyle(fontSize: 12)),
          pw.Text(
            '${shift.shiftName ?? 'Shift #${shift.shiftId}'}  |  Kasir: ${shift.cashierName}  |  Dicetak: ${_nowLocal()}',
            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
          ),
          pw.Divider(height: 20),

          pw.Text('1. Rekapitulasi Kas Shift', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: const ['Keterangan', 'Nilai'],
            data: [
              ['Status Shift', shift.status],
              ['Waktu Dibuka', shift.openedAt],
              ['Waktu Ditutup', shift.closedAt ?? '-'],
              ['Jumlah Transaksi', '${shift.transactionCount}'],
              ['Modal Awal', _rp(shift.openingCash)],
              ['Kas Masuk', _rp(shift.totalCashIn)],
              ['Kas Keluar', _rp(shift.totalCashOut)],
              ['Penjualan Tunai Bersih', _rp(shift.netCashSales)],
              ['Kas Seharusnya', _rp(shift.expectedCash)],
              if (shift.status == 'CLOSED') ['Kas Fisik', _rp(shift.actualCash)],
              if (shift.status == 'CLOSED') ['Selisih Kas', '$diffPrefix${_rp(shift.difference)}'],
            ],
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
            cellStyle: const pw.TextStyle(fontSize: 10),
          ),
          if (shift.paymentBreakdown.isNotEmpty) ...[
            pw.SizedBox(height: 16),
            pw.Text('2. Ringkasan Metode Pembayaran', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              headers: const ['Metode Pembayaran', 'Jumlah Transaksi', 'Total'],
              data: shift.paymentBreakdown
                  .map((p) => [p.method, '${p.txCount}x', _rp(p.totalAmount)])
                  .toList(),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
              cellStyle: const pw.TextStyle(fontSize: 10),
            ),
          ],
          if (hasDebtActivity) ...[
            pw.SizedBox(height: 16),
            pw.Text('$debtSectionNo. Ringkasan Kasbon Shift',
                style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              headers: const ['Keterangan', 'Nilai'],
              data: [
                ['Kasbon Baru (${newDebtCount}x)', _rp(newDebtAmount)],
                ['Pelunasan Kasbon (${debtPaidCount}x)', _rp(debtPaidAmount)],
                if (debtPaidAmount > 0) ['  - Bayar Tunai', _rp(debtPaidCash)],
                if (debtPaidAmount > 0) ['  - Bayar Non-Tunai', _rp(debtPaidNonCash)],
              ],
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
              cellStyle: const pw.TextStyle(fontSize: 10),
            ),
          ],
        ],
      ),
    );

    await Printing.layoutPdf(
      name: 'Laporan_Shift_${shift.shiftId}_${store.name}.pdf',
      onLayout: (_) async => doc.save(),
    );
  }

  /// Cetak otomatis mengikuti koneksi printer yang tersimpan di Pengaturan Printer.
  static Future<String> printAuto(
    BuildContext context, {
    required dynamic report,
    required StoreModel store,
  }) async {
    final cfg = await SettingsService.loadPrinterConfig();
    final connection = (cfg['connection']?.toString() ?? 'USB_OTG').toUpperCase();
    final paperSize = cfg['paper_size']?.toString() ?? '58';
    final target = (cfg['target']?.toString() ?? '').trim();

    if (connection == 'BLUETOOTH') {
      final allowed = await PermissionService.ensureBluetoothPermissions(context);
      if (!allowed) throw Exception('Izin Bluetooth ditolak.');
      if (target.isEmpty) {
        throw Exception('Printer Bluetooth belum dipilih di menu Printer.');
      }

      bool connected = await PrintBluetoothThermal.connectionStatus;
      if (!connected) {
        connected = await PrintBluetoothThermal.connect(macPrinterAddress: target);
      }
      if (!connected) {
        throw Exception('Gagal terhubung ke printer Bluetooth ($target). Pastikan printer menyala.');
      }

      final bytes = _buildEscPosBytes(report, store, paperSize);
      final ok = await PrintBluetoothThermal.writeBytes(bytes);
      if (!ok) throw Exception('Gagal mengirim data laporan ke printer Bluetooth.');
      return 'Bluetooth Thermal (${paperSize}mm)';
    }

    if (connection == 'WIFI' || connection == 'LAN') {
      if (target.isEmpty) {
        throw Exception('Alamat IP:Port printer $connection belum diatur di menu Printer.');
      }
      final parts = target.split(':');
      final host = parts.first.trim();
      final port = parts.length > 1 ? (int.tryParse(parts[1].trim()) ?? 9100) : 9100;

      final socket = await Socket.connect(host, port, timeout: const Duration(seconds: 6));
      try {
        socket.add(_buildEscPosBytes(report, store, paperSize));
        await socket.flush();
      } finally {
        await socket.close();
      }
      return '$connection ($host:$port • ${paperSize}mm)';
    }

    // Mode USB_OTG atau default: buka dialog cetak Android dengan format PDF rapi
    await printPdfA4(report: report, store: store);
    return 'Sistem Print Android (USB OTG / PDF)';
  }

  /// Cetak atau simpan/bagikan PDF A4 lengkap.
  static Future<void> printPdfA4({
    required dynamic report,
    required StoreModel store,
  }) async {
    final period = report['period'] ?? {};
    final sales = report['sales'] ?? {};
    final profit = report['profit'] ?? {};
    final payments = report['payments'] ?? {};
    final List<dynamic> payItems = (payments['items'] is List) ? payments['items'] : [];
    final List<dynamic> productsOut = (report['products_out'] is List) ? report['products_out'] : [];
    final List<dynamic> returnItems = (report['return_items'] is List) ? report['return_items'] : [];
    final cash = report['cash_summary'] ?? {};
    final debt = report['debt_summary'];

    final newDebtCount = debt is Map ? ((debt['new_debt_count'] as num?)?.toInt() ?? 0) : 0;
    final newDebtAmount = debt is Map ? ((debt['new_debt_amount'] as num?) ?? 0) : 0;
    final debtPaidCount = debt is Map ? ((debt['debt_paid_count'] as num?)?.toInt() ?? 0) : 0;
    final debtPaidAmount = debt is Map ? ((debt['debt_paid_amount'] as num?) ?? 0) : 0;
    final debtPaidCash = debt is Map ? ((debt['debt_paid_cash'] as num?) ?? 0) : 0;
    final debtPaidNonCash = debt is Map ? ((debt['debt_paid_non_cash'] as num?) ?? 0) : 0;
    final outCount = debt is Map
        ? (((debt['outstanding_debt_count'] ?? debt['active_debt_count']) as num?)?.toInt() ?? 0)
        : 0;
    final outAmount = debt is Map
        ? (((debt['total_outstanding_debt'] ?? debt['outstanding_amount']) as num?) ?? 0)
        : 0;
    final hasDebtInfo = newDebtCount > 0 || debtPaidCount > 0 || outAmount > 0;

    final prodSectionNo = hasDebtInfo ? 4 : 3;
    final retSectionNo = hasDebtInfo ? 5 : 4;

    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (_) => [
          pw.Text('LAPORAN PENJUALAN LENGKAP', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 4),
          pw.Text('${store.businessName} — ${store.name}', style: const pw.TextStyle(fontSize: 12)),
          pw.Text('Periode: ${period['date_from'] ?? ''} s/d ${period['date_to'] ?? ''}  |  Dicetak: ${_nowLocal()}',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
          pw.Divider(height: 20),

          // 1. Ringkasan Keuangan
          pw.Text('1. Ringkasan Penjualan & Keuntungan', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: const ['Keterangan', 'Nilai'],
            data: [
              ['Jumlah Transaksi', '${sales['tx_count'] ?? 0}'],
              ['Penjualan Kotor', _rp(sales['gross_sales'] as num?)],
              ['Total Diskon', _rp(sales['total_discount'] as num?)],
              ['Total Pajak', _rp(sales['total_tax'] as num?)],
              ['Total Retur / Refund', '-${_rp(sales['total_refund'] as num?)}'],
              ['Omzet Bersih', _rp(sales['net_sales'] as num?)],
              ['HPP Bersih', _rp(profit['net_hpp'] as num?)],
              ['Laba Kotor (${profit['margin_percent'] ?? 0}%)', _rp(profit['gross_profit'] as num?)],
              ['Modal Awal Shift', _rp(cash['opening_cash'] as num?)],
              ['Kas Masuk / Keluar Shift', '${_rp(cash['cash_in'] as num?)} / -${_rp(cash['cash_out'] as num?)}'],
            ],
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
            cellStyle: const pw.TextStyle(fontSize: 10),
          ),
          pw.SizedBox(height: 16),

          // 2. Uang Masuk per Metode Pembayaran
          pw.Text('2. Total Uang Masuk per Metode Pembayaran', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: const ['Metode Pembayaran', 'Jml Tx', 'Uang Masuk', 'Refund', 'Neto Masuk'],
            data: payItems.isEmpty
                ? const [['Belum ada data pembayaran', '0', 'Rp0', 'Rp0', 'Rp0']]
                : [
                    ...payItems.map((p) => [
                          '${p['label'] ?? p['method']}',
                          '${p['tx_count'] ?? 0}',
                          _rp(p['total_amount'] as num?),
                          _rp(p['refund_amount'] as num?),
                          _rp(p['net_amount'] as num?),
                        ]),
                    ['TOTAL PENERIMAAN', '', _rp(payments['grand_total'] as num?), '', ''],
                  ],
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
            cellStyle: const pw.TextStyle(fontSize: 10),
          ),
          pw.SizedBox(height: 16),

          // 3. Ringkasan Kasbon & Piutang (jika ada)
          if (hasDebtInfo) ...[
            pw.Text('3. Ringkasan Kasbon & Piutang', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              headers: const ['Keterangan', 'Nilai'],
              data: [
                ['Kasbon Baru Periode Ini (${newDebtCount}x)', _rp(newDebtAmount)],
                ['Pelunasan Kasbon Periode Ini (${debtPaidCount}x)', _rp(debtPaidAmount)],
                if (debtPaidAmount > 0) ['  - Bayar Tunai', _rp(debtPaidCash)],
                if (debtPaidAmount > 0) ['  - Bayar Non-Tunai', _rp(debtPaidNonCash)],
                ['Total Sisa Piutang Aktif (${outCount}x)', _rp(outAmount)],
              ],
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
              cellStyle: const pw.TextStyle(fontSize: 10),
            ),
            pw.SizedBox(height: 16),
          ],

          // Barang Keluar Hasil Jual
          pw.Text('$prodSectionNo. Rincian Barang Keluar (Hasil Jual)',
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: const ['No', 'Nama Produk / Layanan', 'Qty', 'Total Penjualan', 'Laba Kotor'],
            data: productsOut.isEmpty
                ? const [['-', 'Tidak ada barang terjual pada periode ini', '0', 'Rp0', 'Rp0']]
                : List.generate(productsOut.length, (i) {
                    final it = productsOut[i];
                    return [
                      '${i + 1}',
                      '${it['product_name'] ?? '-'}',
                      '${it['total_qty'] ?? 0}',
                      _rp(it['total_revenue'] as num?),
                      _rp(it['gross_profit'] as num?),
                    ];
                  }),
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
            cellStyle: const pw.TextStyle(fontSize: 9.5),
          ),
          pw.SizedBox(height: 16),

          // Barang Retur
          pw.Text('$retSectionNo. Rincian Barang Retur',
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: const ['No. Retur / Invoice', 'Produk', 'Qty', 'Metode', 'Refund', 'Alasan'],
            data: returnItems.isEmpty
                ? const [['-', 'Tidak ada barang retur pada periode ini', '0', '-', 'Rp0', '-']]
                : returnItems.map((r) => [
                      '${r['return_number'] ?? ''}\n(${r['invoice_number'] ?? ''})',
                      '${r['product_name'] ?? '-'}',
                      '${r['quantity'] ?? 0}',
                      '${r['refund_method'] ?? '-'}',
                      '-${_rp(r['amount'] as num?)}',
                      '${r['reason'] ?? '-'}',
                    ]).toList(),
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9.5),
            cellStyle: const pw.TextStyle(fontSize: 9),
          ),
        ],
      ),
    );

    await Printing.layoutPdf(
      name: 'Laporan_${store.name}_${period['date_from']}_${period['date_to']}.pdf',
      onLayout: (_) async => doc.save(),
    );
  }
}
