import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/theme/app_theme.dart';
import '../data/mock_database.dart';
import '../models/place_model.dart';
import 'app_network_image.dart';
import 'user_suggestion_panel.dart';

String formatKm(double km) =>
    km < 1 ? '${(km * 1000).round()} m' : '${km.toStringAsFixed(1)} km';

/// Etiket: `Giyim • Old Money`. Kullanıcının seçtiği tarzlardan biri mekanda
/// varsa o gösterilir; yoksa mekanın ilk tarzı.
String placeTagLine(PlaceModel p, [Set<String> preferredSubs = const {}]) {
  final cat = MockDatabase.categoryById(p.categoryId);
  final shortCat = cat.name.split(' ').first;
  final subId = p.subCategoryIds.firstWhere(preferredSubs.contains,
      orElse: () => p.subCategoryIds.isEmpty ? '' : p.subCategoryIds.first);
  final sub = subId.isEmpty ? null : MockDatabase.subCategoryById(subId)?.name;
  return sub == null ? shortCat : '$shortCat • $sub';
}

Future<void> openDirections(BuildContext context, PlaceModel p) async {
  final lat = p.location.lat, lng = p.location.lng;
  final isApple = !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);
  final uri = isApple
      ? Uri.parse('https://maps.apple.com/?daddr=$lat,$lng&dirflg=d')
      : Uri.parse('https://www.google.com/maps/dir/?api=1'
          '&destination=$lat,$lng&travelmode=driving');
  final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Harita uygulaması açılamadı.')));
  }
}

class PlaceCard extends StatelessWidget {
  final RankedPlace item;
  final int? rank;
  final Set<String> preferredSubs;

  const PlaceCard(
      {super.key, required this.item, this.rank, this.preferredSubs = const {}});

  @override
  Widget build(BuildContext context) {
    final p = item.place;
    final t = Theme.of(context).textTheme;
    final cat = MockDatabase.categoryById(p.categoryId);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.cardBr,
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.soft,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 150,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                AppNetworkImage(url: p.imageUrl, fallbackIcon: cat.icon),
                Positioned(
                  left: 12,
                  top: 12,
                  child: _Badge(
                    color: const Color(0x99000000),
                    child: Text(placeTagLine(p, preferredSubs),
                        style: t.labelSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: Colors.white)),
                  ),
                ),
                if (rank != null && rank! <= 3)
                  Positioned(
                    right: 12,
                    top: 12,
                    child: _Badge(
                      color: AppColors.accent,
                      child: Text('#$rank Öne Çıkan',
                          style: t.labelSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: Colors.white)),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(p.name,
                          style: t.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800)),
                    ),
                    if (p.priceLabel != null) ...[
                      const SizedBox(width: 8),
                      Text(p.priceLabel!,
                          style: t.titleSmall?.copyWith(
                              color: AppColors.success,
                              fontWeight: FontWeight.w800)),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 10,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (p.hasRating) ...[
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.star_rounded,
                            color: AppColors.accent, size: 18),
                        const SizedBox(width: 2),
                        Text(p.rating!.toStringAsFixed(1),
                            style: t.labelLarge
                                ?.copyWith(fontWeight: FontWeight.w800)),
                        Text(' (${p.reviewCount} yorum)',
                            style: t.labelMedium
                                ?.copyWith(color: AppColors.textSecondary)),
                      ]),
                      _ScorePill(score: item.popularityScore),
                    ],
                    if (p.openingHours != null)
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.schedule_rounded,
                            size: 15, color: AppColors.textSecondary),
                        const SizedBox(width: 3),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 220),
                          child: Text(p.openingHours!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.labelMedium
                                  ?.copyWith(color: AppColors.textSecondary)),
                        ),
                      ]),
                    _SourceChip(source: p.source),
                  ],
                ),
                const SizedBox(height: 6),
                Row(children: [
                  Icon(Icons.near_me_rounded,
                      size: 16, color: AppColors.textSecondary),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '${formatKm(item.distanceKm)} uzaklıkta • ~${item.driveMinutes} dk sürüş',
                      style: t.bodySmall
                          ?.copyWith(color: AppColors.textSecondary),
                    ),
                  ),
                ]),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceAlt,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text.rich(TextSpan(children: [
                    TextSpan(
                        text: 'Neden burası? ',
                        style: t.bodySmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.accent)),
                    TextSpan(
                        text: p.whyHere,
                        style: t.bodySmall
                            ?.copyWith(color: AppColors.textSecondary)),
                  ])),
                ),
                if (p.source == PlaceSource.user) ...[
                  const SizedBox(height: 12),
                  UserSuggestionPanel(place: p),
                ],
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => openDirections(context, p),
                    icon: const Icon(Icons.directions_rounded, size: 20),
                    label: const Text('Haritada Aç / Yol Tarifi Al'),
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(44)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final Color color;
  final Widget child;
  const _Badge({required this.color, required this.child});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
            color: color, borderRadius: BorderRadius.circular(10)),
        child: child,
      );
}

/// Verinin nereden geldiğini açıkça gösterir.
class _SourceChip extends StatelessWidget {
  final PlaceSource source;
  const _SourceChip({required this.source});

  @override
  Widget build(BuildContext context) {
    final label = switch (source) {
      PlaceSource.openStreetMap => 'OpenStreetMap',
      PlaceSource.google => 'Google',
      PlaceSource.sample => 'Örnek veri',
      PlaceSource.user => 'Kullanıcı Önerisi',
    };
    final isUser = source == PlaceSource.user;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: isUser ? AppColors.accentSoft : null,
        border: Border.all(color: isUser ? AppColors.accent : AppColors.border),
      ),
      child: Text(isUser ? '♥ $label' : label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: isUser ? AppColors.accent : AppColors.textMuted,
              fontWeight: isUser ? FontWeight.w800 : FontWeight.w600)),
    );
  }
}

class _ScorePill extends StatelessWidget {
  final double score;
  const _ScorePill({required this.score});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: AppColors.accentSoft,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text('Tercih skoru ${score.round()}/100',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppColors.accent, fontWeight: FontWeight.w700)),
      );
}
