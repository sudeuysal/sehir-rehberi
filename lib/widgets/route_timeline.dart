import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/theme/app_theme.dart';
import '../data/mock_database.dart';
import '../models/geo_point.dart';
import '../models/place_model.dart';
import '../models/route_step_model.dart';
import 'place_card.dart';

String _hhmm(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

/// Tüm durakları sırayla içeren Google Maps yol tarifini açar.
Future<void> startFullRoute(
    BuildContext context, GeoPoint start, List<RouteStepModel> steps) async {
  if (steps.isEmpty) return;
  String ll(GeoPoint p) => '${p.lat},${p.lng}';
  final stops = [for (final s in steps) s.rankedPlace.place.location];
  final uri = Uri.https('www.google.com', '/maps/dir/', {
    'api': '1',
    'origin': ll(start),
    'destination': ll(stops.last),
    if (stops.length > 1)
      'waypoints': stops.sublist(0, stops.length - 1).map(ll).join('|'),
    'travelmode': 'driving',
  });
  final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Harita uygulaması açılamadı.')));
  }
}

/// 04 — Akıllı Gezi Planı zaman çizelgesi.
class RouteTimeline extends StatelessWidget {
  final List<RouteStepModel> steps;
  final String startLabel;
  final GeoPoint start;
  final Set<String> preferredSubs;

  const RouteTimeline({
    super.key,
    required this.steps,
    required this.startLabel,
    required this.start,
    this.preferredSubs = const {},
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final totalKm = steps.fold<double>(0, (s, e) => s + e.legDistanceKm);
    final totalMin = steps.fold<int>(0, (s, e) => s + e.legMinutes);

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Akıllı Gezi Planı',
                            style: t.headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 2),
                        Text(
                            '${steps.length} durak • ${formatKm(totalKm)} • ~$totalMin dk sürüş',
                            style: t.bodyMedium
                                ?.copyWith(color: AppColors.textSecondary)),
                        Text('Başlangıç: $startLabel',
                            style: t.bodySmall
                                ?.copyWith(color: AppColors.textMuted)),
                      ],
                    ),
                  ),
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.accentSoft,
                      border: Border.all(
                          color: AppColors.accent.withValues(alpha: 0.6)),
                    ),
                    child: Icon(Icons.route_rounded,
                        color: AppColors.accent, size: 30),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              for (final (i, step) in steps.indexed)
                _StepRow(
                  step: step,
                  isLast: i == steps.length - 1,
                  preferredSubs: preferredSubs,
                ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(20, 4, 20, 16),
          child: FilledButton.icon(
            onPressed: () => startFullRoute(context, start, steps),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.accent,
              foregroundColor: AppColors.onPrimary,
            ),
            icon: const Icon(Icons.navigation_rounded),
            label: const Text('Rotayı Başlat'),
          ),
        ),
      ],
    );
  }
}

class _StepRow extends StatelessWidget {
  final RouteStepModel step;
  final bool isLast;
  final Set<String> preferredSubs;

  const _StepRow({
    required this.step,
    required this.isLast,
    required this.preferredSubs,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Saat + nokta + noktalı çizgi
          SizedBox(
            width: 58,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 14),
                Text(_hhmm(step.eta),
                    style: t.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          SizedBox(
            width: 20,
            child: Column(
              children: [
                const SizedBox(height: 18),
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                          color: AppColors.accent.withValues(alpha: 0.6),
                          blurRadius: 8),
                    ],
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: CustomPaint(
                      size: const Size(2, double.infinity),
                      painter: _DottedLine(AppColors.accent),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _StopCard(step: step, preferredSubs: preferredSubs),
            ),
          ),
        ],
      ),
    );
  }
}

class _StopCard extends StatelessWidget {
  final RouteStepModel step;
  final Set<String> preferredSubs;
  const _StopCard({required this.step, required this.preferredSubs});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final r = step.rankedPlace;
    final p = r.place;
    final subs = _orderedSubs(p, preferredSubs);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.surfaceAlt, AppColors.surface],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.soft,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.name,
                    style:
                        t.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final (i, s) in subs.take(2).indexed)
                      _Tag(label: s, filled: i == 0),
                  ],
                ),
                const SizedBox(height: 8),
                Row(children: [
                  Icon(Icons.near_me_rounded,
                      size: 13, color: AppColors.textMuted),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '${formatKm(step.legDistanceKm)} • ~${step.legMinutes} dk • ${p.address}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.labelSmall
                          ?.copyWith(color: AppColors.textSecondary),
                    ),
                  ),
                ]),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            children: [
              _VibeBadge(
                  score: r.popularityScore,
                  isRating: p.hasRating,
                  isUser: p.source == PlaceSource.user),
              const SizedBox(height: 6),
              IconButton(
                tooltip: 'Yol tarifi',
                visualDensity: VisualDensity.compact,
                onPressed: () => openDirections(context, p),
                icon: Icon(Icons.directions_rounded, color: AppColors.accent),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Kullanıcının seçtiği tarzlar önce gelecek şekilde alt kategori adları.
  static List<String> _orderedSubs(PlaceModel p, Set<String> preferred) {
    final ids = [...p.subCategoryIds]
      ..sort((a, b) =>
          (preferred.contains(b) ? 1 : 0) - (preferred.contains(a) ? 1 : 0));
    final names = [
      for (final id in ids)
        if (MockDatabase.subCategoryById(id) case final s?)
          s.name.split(' /').first
    ];
    return names.isEmpty
        ? [MockDatabase.categoryById(p.categoryId).name]
        : names;
  }
}

class _Tag extends StatelessWidget {
  final String label;
  final bool filled;
  const _Tag({required this.label, required this.filled});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: filled ? AppColors.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(
              color: filled ? AppColors.accent : AppColors.border),
        ),
        child: Text(label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: filled ? AppColors.onPrimary : AppColors.textPrimary)),
      );
}

/// Sağ üstteki yuvarlak "%NN Vibe Uyumu" rozeti.
class _VibeBadge extends StatelessWidget {
  final double score;

  /// false ise skor kullanıcı puanından değil, OSM kaydının doluluğundan gelir.
  final bool isRating;

  /// Kullanıcının eklediği mekanda skor yerine kalp gösterilir.
  final bool isUser;
  const _VibeBadge(
      {required this.score, required this.isRating, this.isUser = false});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      width: 54,
      height: 54,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.accent,
        boxShadow: [
          BoxShadow(
              color: AppColors.accent.withValues(alpha: 0.45), blurRadius: 12),
        ],
      ),
      alignment: Alignment.center,
      child: isUser
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.favorite_rounded,
                    size: 20, color: AppColors.onPrimary),
                Text('Kullanıcı\nÖnerisi',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 7.5,
                        height: 1.05,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onPrimary)),
              ],
            )
          : Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('%${score.round()}',
              style: t.labelLarge?.copyWith(
                  color: AppColors.onPrimary, fontWeight: FontWeight.w900)),
          Text(isRating ? 'Vibe\nUyumu' : 'Bilgi\nSkoru',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 7.5,
                  height: 1.05,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onPrimary)),
        ],
      ),
    );
  }
}

class _DottedLine extends CustomPainter {
  final Color color;
  _DottedLine(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color.withValues(alpha: 0.7);
    for (double y = 6; y < size.height; y += 8) {
      canvas.drawCircle(Offset(size.width / 2, y), 1.4, paint);
    }
  }

  @override
  bool shouldRepaint(_DottedLine old) => old.color != color;
}
