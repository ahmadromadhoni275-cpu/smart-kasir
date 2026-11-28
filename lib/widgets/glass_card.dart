import 'dart:ui';
import 'package:flutter/material.dart';
import '../core/theme/tema.dart';

class CrystalBackground extends StatelessWidget {
  final Widget child;
  const CrystalBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.backgroundGradientStart,
                AppColors.background,
                AppColors.backgroundGradientEnd,
                Color(0xFFE8F1FF),
              ],
              stops: [0.0, 0.38, 0.72, 1.0],
            ),
          ),
        ),
        // Orb cahaya biru kanan atas (sesuai HTML & mockup)
        Positioned(
          top: -160,
          right: -90,
          child: Container(
            width: 380,
            height: 380,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppColors.smartBlue.withAlpha(78),
                  AppColors.smartBlue.withAlpha(0),
                ],
              ),
            ),
          ),
        ),
        // Orb cahaya cyan kiri bawah
        Positioned(
          bottom: -210,
          left: -110,
          child: Container(
            width: 440,
            height: 440,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppColors.iceCyan.withAlpha(68),
                  AppColors.iceCyan.withAlpha(0),
                ],
              ),
            ),
          ),
        ),
        Positioned.fill(child: child),
      ],
    );
  }
}

class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final VoidCallback? onTap;
  final Color? color;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(22),
    this.borderRadius = 22,
    this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final card = ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: color ?? AppColors.card,
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(color: AppColors.glassBorder, width: 1.3),
            boxShadow: const [
              BoxShadow(
                color: AppColors.shadowBlue,
                blurRadius: 26,
                offset: Offset(0, 12),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );

    if (onTap == null) return card;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(borderRadius),
        onTap: onTap,
        child: card,
      ),
    );
  }
}

class SmartKasirLogo extends StatelessWidget {
  final double iconSize;
  final double titleSize;
  final bool horizontal;
  final String? subtitle;

  const SmartKasirLogo({
    super.key,
    this.iconSize = 68,
    this.titleSize = 26,
    this.horizontal = false,
    this.subtitle,
  });

  Widget _buildLogoImage() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(iconSize * 0.24),
      child: Image.asset(
        'assets/images/logo_smart_kasir.png',
        width: iconSize,
        height: iconSize,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => Container(
          width: iconSize,
          height: iconSize,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.smartBlue, AppColors.iceCyan],
            ),
            borderRadius: BorderRadius.circular(iconSize * 0.24),
          ),
          child: Icon(
            Icons.point_of_sale_rounded,
            color: AppColors.textOnPrimary,
            size: iconSize * 0.56,
          ),
        ),
      ),
    );
  }

  Widget _buildTitle() {
    return RichText(
      textAlign: horizontal ? TextAlign.left : TextAlign.center,
      text: TextSpan(
        style: TextStyle(
          fontSize: titleSize,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.6,
          height: 1.05,
        ),
        children: const [
          TextSpan(
            text: 'Smart ',
            style: TextStyle(color: AppColors.textPrimary),
          ),
          TextSpan(
            text: 'Kasir',
            style: TextStyle(color: AppColors.primaryEmerald),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (horizontal) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildLogoImage(),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildTitle(),
              if (subtitle != null) ...[
                const SizedBox(height: 3),
                Text(
                  subtitle!,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildLogoImage(),
        const SizedBox(height: 10),
        _buildTitle(),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}

class GradientButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final List<Color> colors;
  final double height;

  const GradientButton({
    super.key,
    required this.label,
    this.icon,
    required this.onPressed,
    this.colors = const [AppColors.smartBlue, AppColors.iceCyan],
    this.height = 52,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: colors),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: colors.first.withAlpha(90),
            blurRadius: 16,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onPressed,
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, color: AppColors.textOnPrimary, size: 20),
                  const SizedBox(width: 8),
                ],
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textOnPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AuthSegmentTabs extends StatelessWidget {
  final bool isLoginActive;
  final VoidCallback onTapLogin;
  final VoidCallback onTapRegister;

  const AuthSegmentTabs({
    super.key,
    required this.isLoginActive,
    required this.onTapLogin,
    required this.onTapRegister,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.cardSolid.withAlpha(170),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: _TabPill(
              label: 'Login',
              icon: Icons.lock_rounded,
              active: isLoginActive,
              onTap: onTapLogin,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _TabPill(
              label: 'Daftar',
              icon: Icons.person_add_alt_1_rounded,
              active: !isLoginActive,
              onTap: onTapRegister,
            ),
          ),
        ],
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  const _TabPill({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(13),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          gradient: active
              ? const LinearGradient(
                  colors: [AppColors.smartBlue, AppColors.iceCyan],
                )
              : null,
          color: active ? null : Colors.transparent,
          borderRadius: BorderRadius.circular(13),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: AppColors.smartBlue.withAlpha(80),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 17,
              color: active ? AppColors.textOnPrimary : AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: active ? AppColors.textOnPrimary : AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
