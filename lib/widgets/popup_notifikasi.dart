import 'dart:ui';
import 'package:flutter/material.dart';
import '../core/theme/tema.dart';

enum NotificationType { success, error, warning, info, loading }

class PopupNotifikasi {
  static Future<void> show(
    BuildContext context, {
    required NotificationType type,
    required String title,
    required String message,
    String buttonText = 'Mengerti',
    VoidCallback? onConfirm,
    bool barrierDismissible = true,
  }) {
    final config = _styleFor(type);

    return showGeneralDialog(
      context: context,
      barrierDismissible: type == NotificationType.loading ? false : barrierDismissible,
      barrierLabel: 'PopupNotifikasi',
      barrierColor: AppColors.navyActive.withAlpha(85),
      transitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (ctx, anim1, anim2) => const SizedBox.shrink(),
      transitionBuilder: (ctx, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutBack);
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.88, end: 1.0).animate(curved),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
              child: Center(
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    width: MediaQuery.of(ctx).size.width * 0.84,
                    constraints: const BoxConstraints(maxWidth: 360),
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.cardSolid.withAlpha(242),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.glassBorder, width: 1.5),
                      boxShadow: const [
                        BoxShadow(
                          color: AppColors.shadowBlue,
                          blurRadius: 28,
                          offset: Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: config.bgColor,
                            shape: BoxShape.circle,
                          ),
                          child: type == NotificationType.loading
                              ? const Padding(
                                  padding: EdgeInsets.all(16),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 3,
                                    color: AppColors.smartBlue,
                                  ),
                                )
                              : Icon(config.icon, color: config.color, size: 34),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          message,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.45,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        if (type != NotificationType.loading) ...[
                          const SizedBox(height: 22),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: config.color,
                                foregroundColor: AppColors.textOnPrimary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: () {
                                Navigator.of(ctx, rootNavigator: true).pop();
                                onConfirm?.call();
                              },
                              child: Text(buttonText),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  static void showLoading(
    BuildContext context, {
    String title = 'Memproses...',
    String message = 'Mohon tunggu sebentar.',
  }) {
    show(
      context,
      type: NotificationType.loading,
      title: title,
      message: message,
      barrierDismissible: false,
    );
  }

  static void close(BuildContext context) {
    if (Navigator.of(context, rootNavigator: true).canPop()) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }

  static _NotifStyle _styleFor(NotificationType type) {
    switch (type) {
      case NotificationType.success:
        return _NotifStyle(
          icon: Icons.check_circle_rounded,
          color: AppColors.primaryEmerald,
          bgColor: AppColors.successBackground,
        );
      case NotificationType.error:
        return _NotifStyle(
          icon: Icons.error_rounded,
          color: AppColors.error,
          bgColor: AppColors.error.withAlpha(32),
        );
      case NotificationType.warning:
        return _NotifStyle(
          icon: Icons.warning_amber_rounded,
          color: AppColors.warning,
          bgColor: AppColors.warning.withAlpha(32),
        );
      case NotificationType.info:
      case NotificationType.loading:
        return _NotifStyle(
          icon: Icons.info_rounded,
          color: AppColors.smartBlue,
          bgColor: AppColors.lightGray,
        );
    }
  }
}

class _NotifStyle {
  final IconData icon;
  final Color color;
  final Color bgColor;
  _NotifStyle({required this.icon, required this.color, required this.bgColor});
}
