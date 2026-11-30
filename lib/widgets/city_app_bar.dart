import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_theme.dart';
import '../providers/app_providers.dart';
import 'city_photo.dart';
import 'glass.dart';

/// Seçili şehrin fotoğrafını arka plan yapan, tasarım diline uygun üst bar.
class CityAppBar extends ConsumerWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget> actions;

  const CityAppBar({super.key, required this.title, this.actions = const []});

  @override
  Size get preferredSize => const Size.fromHeight(132);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final city = ref.watch(selectedCityProvider);
    final t = Theme.of(context).textTheme;
    final topPad = MediaQuery.of(context).padding.top;

    return SizedBox(
      height: preferredSize.height + topPad,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CityPhoto(city: city),
          const HeroFade(),
          Padding(
            padding: EdgeInsets.fromLTRB(16, topPad + 8, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    GlassIconButton(
                      icon: Icons.arrow_back_rounded,
                      onTap: () => context.canPop() ? context.pop() : null,
                    ),
                    const Spacer(),
                    ...actions,
                    const SizedBox(width: 8),
                    const ThemeToggleButton(onPhoto: true),
                  ],
                ),
                const Spacer(),
                Text(title,
                    style: t.headlineSmall?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5)),
                if (city != null)
                  Text(city.displayName,
                      style: t.labelLarge?.copyWith(
                          color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
