import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../providers/app_providers.dart';

/// Fotoğraf üzerinde duran buzlu cam yüzey (arama çubuğu, logo, butonlar).
class Glass extends StatelessWidget {
  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry padding;

  const Glass({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(18)),
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: AppColors.glass,
            borderRadius: borderRadius,
            border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Fotoğraf üzerinde yuvarlak cam buton (geri vb.).
class GlassIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const GlassIconButton({super.key, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Glass(
        borderRadius: BorderRadius.circular(100),
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, color: Colors.white, size: 22),
        ),
      ),
    );
  }
}

/// Logo + "Şehir Rehberi" yazısı.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(Icons.explore_rounded,
              size: 18, color: AppColors.onPrimary),
        ),
        const SizedBox(width: 8),
        Text('Şehir Rehberi',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
      ],
    );
  }
}

/// Fotoğrafın altını sayfa zeminine eriten koyu gradient.
class HeroFade extends StatelessWidget {
  const HeroFade({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0, 0.25, 0.6, 0.97],
          colors: [
            Color(0x66000000),
            Color(0x00000000),
            Color(0x55000000),
            AppColors.background,
          ],
        ),
      ),
    );
  }
}

/// Açık ⇄ koyu tema geçiş butonu. Fotoğraf üzerinde cam görünümlü,
/// düz zeminde ([onPhoto] false) tema yüzey rengiyle çizilir.
class ThemeToggleButton extends ConsumerWidget {
  final bool onPhoto;
  const ThemeToggleButton({super.key, this.onPhoto = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = AppColors.current.brightness == Brightness.dark;
    final icon = isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded;
    void toggle() => ref.read(themeModeProvider.notifier).state =
        isDark ? ThemeMode.light : ThemeMode.dark;

    return Tooltip(
      message: isDark ? 'Açık temaya geç' : 'Koyu temaya geç',
      child: onPhoto
          ? GlassIconButton(icon: icon, onTap: toggle)
          : IconButton(
              onPressed: toggle,
              icon: Icon(icon, color: AppColors.textPrimary),
              style: IconButton.styleFrom(
                backgroundColor: AppColors.surfaceAlt,
                fixedSize: const Size(44, 44),
              ),
            ),
    );
  }
}
