import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/router/app_router.dart';
import '../core/theme/app_theme.dart';
import '../providers/app_providers.dart';
import '../providers/user_places_provider.dart';
import '../widgets/city_photo.dart';
import '../widgets/glass.dart';
import '../widgets/location_selector.dart';
import '../widgets/pressable.dart';

class ModeSelectionScreen extends ConsumerWidget {
  const ModeSelectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final city = ref.watch(selectedCityProvider);
    final t = Theme.of(context).textTheme;
    if (city == null) return const SizedBox.shrink();
    final heroHeight =
        (MediaQuery.of(context).size.height * 0.42).clamp(300.0, 420.0);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: SizedBox(
              height: heroHeight,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CityPhoto(city: city),
                  const HeroFade(),
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 20, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            GlassIconButton(
                              icon: Icons.arrow_back_rounded,
                              onTap: () => context.pop(),
                            ),
                            const Spacer(),
                            const ThemeToggleButton(onPhoto: true),
                          ]),
                          const Spacer(),
                          Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(city.displayName,
                                    style: t.displaySmall?.copyWith(
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -1)),
                                Text(city.tagline,
                                    style: t.bodyLarge?.copyWith(
                                        color: AppColors.textSecondary)),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const LocationSelector(),
                      const SizedBox(height: 24),
                      Text('Nasıl keşfetmek istersin?', style: t.titleLarge),
                      const SizedBox(height: 12),
                      _ModeCard(
                        icon: Icons.track_changes_rounded,
                        title: 'Tek Hedef Odaklı Keşif',
                        description:
                            'Aklımda tek bir ihtiyaç var. En iyi ve en çok tercih edilen noktayı hemen bul.',
                        badge: 'Hızlı',
                        onTap: () {
                          ref.read(appModeProvider.notifier).state =
                              AppMode.singleTarget;
                          context.push(AppRoutes.single);
                        },
                      ),
                      const SizedBox(height: 14),
                      _ModeCard(
                        icon: Icons.route_rounded,
                        title: 'Akıllı Gezi Planı Oluştur',
                        description:
                            'Birden fazla aktivite seçip kendime özel adım adım şehir rotası hazırlamak istiyorum.',
                        badge: 'Önerilen',
                        highlighted: true,
                        onTap: () {
                          ref.read(appModeProvider.notifier).state =
                              AppMode.tripPlanner;
                          context.push(AppRoutes.planner);
                        },
                      ),
                      const SizedBox(height: 24),
                      _AddPlaceTile(
                          count: ref
                              .watch(userPlacesProvider)
                              .where((p) => p.cityId == city.id)
                              .length,
                          onTap: () => context.push(AppRoutes.addPlace)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Mod kartlarından ayrı duran "Mekan Ekle" girişi.
class _AddPlaceTile extends StatelessWidget {
  final int count;
  final VoidCallback onTap;
  const _AddPlaceTile({required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.accentSoft,
          borderRadius: AppRadius.cardBr,
          border: Border.all(color: AppColors.accent.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(Icons.add_location_alt_rounded,
                  color: AppColors.onPrimary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Beğendiğin bir mekanı ekle',
                      style: t.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary)),
                  const SizedBox(height: 2),
                  Text(
                      count == 0
                          ? 'Önerin gezi planlarında herkese çıksın'
                          : 'Bu şehirde $count kullanıcı önerisi var',
                      style: t.bodySmall
                          ?.copyWith(color: AppColors.textSecondary)),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: AppColors.accent),
          ],
        ),
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final String badge;
  final bool highlighted;
  final VoidCallback onTap;

  const _ModeCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.badge,
    required this.onTap,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final fg = highlighted ? AppColors.onPrimary : AppColors.textPrimary;
    final sub = highlighted
        ? AppColors.onPrimary.withValues(alpha: 0.7)
        : AppColors.textSecondary;

    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: highlighted ? AppColors.primary : AppColors.surface,
          borderRadius: AppRadius.cardBr,
          border: Border.all(
              color: highlighted ? AppColors.primary : AppColors.border),
          boxShadow: AppShadows.soft,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: highlighted
                        ? AppColors.onPrimary
                        : AppColors.accentSoft,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, size: 28, color: AppColors.accent),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    // Dolgulu kartta rozet ters renkli olur ki kaybolmasın.
                    color: highlighted ? AppColors.onPrimary : AppColors.accent,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text(badge,
                      style: t.labelSmall?.copyWith(
                          color: highlighted
                              ? AppColors.primary
                              : AppColors.onPrimary,
                          fontWeight: FontWeight.w800)),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(title,
                style: t.titleLarge
                    ?.copyWith(color: fg, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(description, style: t.bodyMedium?.copyWith(color: sub)),
            const SizedBox(height: 16),
            Row(children: [
              Text('Başla',
                  style: t.labelLarge
                      ?.copyWith(color: fg, fontWeight: FontWeight.w800)),
              const SizedBox(width: 4),
              Icon(Icons.arrow_forward_rounded, size: 18, color: fg),
            ]),
          ],
        ),
      ),
    );
  }
}
