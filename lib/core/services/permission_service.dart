import 'dart:io';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../widgets/popup_notifikasi.dart';

class PermissionService {
  /// Dipanggil otomatis saat aplikasi dibuka (SplashScreen).
  /// Meminta izin Notifikasi, Perangkat Sekitar (Bluetooth), dan Kamera jika belum diberikan.
  static Future<void> requestInitialPermissions() async {
    if (!Platform.isAndroid) return;

    final targets = <Permission>[
      Permission.notification,
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.camera,
    ];

    final toRequest = <Permission>[];
    for (final p in targets) {
      final status = await p.status;
      if (!status.isGranted && !status.isPermanentlyDenied) {
        toRequest.add(p);
      }
    }

    if (toRequest.isNotEmpty) {
      await toRequest.request();
    }
  }

  /// Dipanggil khusus sebelum scan/cetak Bluetooth di HalamanPrinter.
  /// Jika sebelumnya ditolak, akan meminta ulang atau mengarahkan ke Pengaturan HP.
  static Future<bool> ensureBluetoothPermissions(BuildContext context) async {
    if (!Platform.isAndroid) return true;

    final scanStatus = await Permission.bluetoothScan.request();
    final connStatus = await Permission.bluetoothConnect.request();

    if (scanStatus.isGranted && connStatus.isGranted) {
      return true;
    }

    if (!context.mounted) return false;

    final permanent = scanStatus.isPermanentlyDenied || connStatus.isPermanentlyDenied;
    await PopupNotifikasi.show(
      context,
      type: NotificationType.warning,
      title: 'Izin Perangkat Sekitar Diperlukan',
      message: permanent
          ? 'Izin Bluetooth / Perangkat Sekitar ditolak permanen. Buka Pengaturan HP lalu aktifkan izin Perangkat Sekitar agar printer Bluetooth dapat ditemukan.'
          : 'Aktifkan izin Perangkat Sekitar agar Smart Kasir dapat mencari dan terhubung ke printer Bluetooth.',
      buttonText: permanent ? 'Buka Pengaturan' : 'Mengerti',
      onConfirm: () {
        if (permanent) openAppSettings();
      },
    );
    return false;
  }

  /// Dipanggil jika ingin memastikan izin Notifikasi aktif dari menu Notifikasi.
  static Future<bool> ensureNotificationPermission(BuildContext context) async {
    if (!Platform.isAndroid) return true;

    final status = await Permission.notification.request();
    if (status.isGranted) return true;

    if (!context.mounted) return false;
    if (status.isPermanentlyDenied) {
      await PopupNotifikasi.show(
        context,
        type: NotificationType.warning,
        title: 'Izin Notifikasi Nonaktif',
        message: 'Aktifkan izin Notifikasi di Pengaturan HP agar Anda tidak melewatkan pemberitahuan penting.',
        buttonText: 'Buka Pengaturan',
        onConfirm: () => openAppSettings(),
      );
    }
    return false;
  }
}
