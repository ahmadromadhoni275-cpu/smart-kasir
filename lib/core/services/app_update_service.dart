import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../network/dio_client.dart';
import '../theme/tema.dart';

class AppUpdateService {
  static const MethodChannel _channel = MethodChannel('com.smartkasir.app/device_info');
  static bool _checkedThisSession = false;
  static bool _isChecking = false;

  static Future<dynamic> getLocalVersion() async {
    if (!Platform.isAndroid) {
      return {'versionName': '1.0.0', 'buildNumber': 1};
    }
    try {
      final res = await _channel.invokeMethod('getAppVersion');
      if (res is Map) {
        return {
          'versionName': (res['versionName'] ?? '1.0.0').toString(),
          'buildNumber': int.tryParse('${res['buildNumber'] ?? 1}') ?? 1,
        };
      }
    } catch (_) {}
    return {'versionName': '1.0.0', 'buildNumber': 1};
  }

  static Future<void> checkForUpdate(
    BuildContext context, {
    bool forceCheck = false,
  }) async {
    if (_isChecking) return;
    if (_checkedThisSession && !forceCheck) return;
    _isChecking = true;

    try {
      final local = await getLocalVersion();
      final String currentVersion = (local['versionName'] ?? '1.0.0').toString();
      final int currentBuild = int.tryParse('${local['buildNumber'] ?? 1}') ?? 1;

      final res = await DioClient.instance.get('/app/info');
      final data = res.data?['data'];
      if (data is! Map) return;

      final upd = data['update'];
      if (upd is! Map) return;

      // Kunci sesi hanya setelah respons /app/info berhasil dibaca
      _checkedThisSession = true;

      final String latestVersion = (upd['latest_version'] ?? currentVersion).toString();
      final int latestBuild = int.tryParse('${upd['latest_build'] ?? 0}') ?? 0;
      final bool forceUpdate = upd['force_update'] == true;
      final String updateUrl = (upd['update_url'] ?? '').toString().trim();
      final String releaseNotes = (upd['release_notes'] ?? '').toString().trim();

      if (latestBuild <= currentBuild || updateUrl.isEmpty) return;
      if (!context.mounted) return;

      final bool isPlayStore = updateUrl.contains('play.google.com');

      await showDialog<void>(
        context: context,
        barrierDismissible: !forceUpdate,
        builder: (ctx) => PopScope(
          canPop: !forceUpdate,
          child: AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.smartBlue.withAlpha(25),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.system_update_rounded, color: AppColors.smartBlue),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Pembaruan Tersedia',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.smartBlue.withAlpha(18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Versi Anda: v$currentVersion ($currentBuild)\nVersi Terbaru: v$latestVersion ($latestBuild)',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.smartBlue,
                      ),
                    ),
                  ),
                  if (releaseNotes.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Yang Baru:',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      releaseNotes,
                      style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Text(
                    isPlayStore
                        ? 'Pembaruan akan membuka Google Play Store. Data dan akun Anda tetap aman.'
                        : 'File APK akan diunduh langsung. Cukup buka file unduhan untuk menimpa versi lama tanpa hapus aplikasi.',
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            actions: [
              if (!forceUpdate)
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Nanti'),
                ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  backgroundColor: AppColors.smartBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: Icon(isPlayStore ? Icons.shop_rounded : Icons.download_rounded, size: 18),
                label: const Text('Update Sekarang', style: TextStyle(fontWeight: FontWeight.w800)),
                onPressed: () async {
                  final uri = Uri.tryParse(updateUrl);
                  if (uri != null) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                  if (!forceUpdate && ctx.mounted) {
                    Navigator.pop(ctx);
                  }
                },
              ),
            ],
          ),
        ),
      );
    } catch (_) {
    } finally {
      _isChecking = false;
    }
  }
}
