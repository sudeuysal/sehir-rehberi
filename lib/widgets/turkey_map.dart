import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../models/city_model.dart';

/// Türkiye sınırının sadeleştirilmiş (boylam, enlem) çokgeni.
const List<Offset> _turkeyOutline = [
  Offset(26.04, 40.73), Offset(26.36, 41.71), Offset(27.0, 42.0),
  Offset(28.0, 41.98), Offset(28.95, 41.3), Offset(29.1, 41.2),
  Offset(30.2, 41.2), Offset(31.4, 41.3), Offset(32.3, 41.73),
  Offset(33.5, 42.0), Offset(35.1, 42.02), Offset(35.5, 41.65),
  Offset(36.4, 41.25), Offset(37.5, 41.1), Offset(38.4, 40.95),
  Offset(39.5, 41.05), Offset(40.4, 41.0), Offset(41.55, 41.53),
  Offset(42.6, 41.6), Offset(43.5, 41.1), Offset(43.6, 40.5),
  Offset(44.4, 40.0), Offset(44.8, 39.7), Offset(44.4, 38.4),
  Offset(44.2, 37.9), Offset(44.8, 37.2), Offset(44.3, 37.0),
  Offset(43.0, 37.3), Offset(42.3, 37.2), Offset(41.2, 37.1),
  Offset(40.0, 36.9), Offset(39.0, 36.7), Offset(38.2, 36.9),
  Offset(37.0, 36.65), Offset(36.6, 36.85), Offset(36.2, 36.0),
  Offset(35.8, 36.3), Offset(36.15, 36.6), Offset(35.5, 36.6),
  Offset(34.6, 36.8), Offset(34.0, 36.3), Offset(33.3, 36.1),
  Offset(32.5, 36.1), Offset(31.5, 36.7), Offset(30.6, 36.8),
  Offset(30.4, 36.3), Offset(29.7, 36.15), Offset(29.1, 36.65),
  Offset(28.2, 36.7), Offset(27.4, 37.0), Offset(27.2, 37.4),
  Offset(26.3, 38.2), Offset(26.8, 38.7), Offset(26.1, 39.4),
  Offset(26.15, 40.0), Offset(26.6, 40.4),
];

const double _minLng = 25.6, _maxLng = 45.0, _minLat = 35.7, _maxLat = 42.3;

/// Coğrafi koordinatı, haritanın çizildiği kutuya yerleştirir.
class _Projection {
  final Rect box;
  _Projection(Size size) : box = _fit(size);

  static Rect _fit(Size size) {
    // Enlem 39° civarında boylam derecesi ~cos(39°) kadar kısalır.
    final aspect =
        (_maxLng - _minLng) * math.cos(39 * math.pi / 180) / (_maxLat - _minLat);
    var w = size.width, h = w / aspect;
    if (h > size.height) {
      h = size.height;
      w = h * aspect;
    }
    return Rect.fromLTWH(
        (size.width - w) / 2, (size.height - h) / 2, w, h);
  }

  Offset call(double lng, double lat) => Offset(
        box.left + (lng - _minLng) / (_maxLng - _minLng) * box.width,
        box.top + (_maxLat - lat) / (_maxLat - _minLat) * box.height,
      );
}

/// Şehir pinleri tıklanabilir, stilize Türkiye haritası.
class TurkeyMap extends StatelessWidget {
  final List<CityModel> cities;
  final CityModel? selected;
  final ValueChanged<CityModel> onSelect;

  const TurkeyMap({
    super.key,
    required this.cities,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final size = Size(c.maxWidth, c.maxHeight);
      final proj = _Projection(size);
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _MapPainter(
                fill: AppColors.surfaceAlt,
                stroke: AppColors.accent,
                grid: AppColors.border,
              ),
            ),
          ),
          for (final city in [
            ...cities.where((c) => c.id != selected?.id),
            ...cities.where((c) => c.id == selected?.id),
          ])
            _Pin(
              city: city,
              at: proj(city.center.lng, city.center.lat),
              selected: city.id == selected?.id,
              onTap: () => onSelect(city),
            ),
        ],
      );
    });
  }
}

class _MapPainter extends CustomPainter {
  final Color fill, stroke, grid;
  _MapPainter({required this.fill, required this.stroke, required this.grid});

  @override
  void paint(Canvas canvas, Size size) {
    final proj = _Projection(size);

    // Arka plandaki nokta ızgarası.
    final dot = Paint()..color = grid;
    for (double x = 8; x < size.width; x += 18) {
      for (double y = 8; y < size.height; y += 18) {
        canvas.drawCircle(Offset(x, y), 0.9, dot);
      }
    }

    final path = Path()
      ..addPolygon(
          [for (final p in _turkeyOutline) proj(p.dx, p.dy)], true);

    canvas.drawPath(
      path,
      Paint()
        ..color = stroke.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(
      path,
      Paint()
        ..color = stroke.withValues(alpha: 0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_MapPainter old) =>
      old.fill != fill || old.stroke != stroke || old.grid != grid;
}

class _Pin extends StatelessWidget {
  final CityModel city;
  final Offset at;
  final bool selected;
  final VoidCallback onTap;

  const _Pin({
    required this.city,
    required this.at,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    const pinSize = 30.0;

    // 81 ilde etiketler okunmaz olur: seçili olmayanlar küçük nokta.
    if (!selected) {
      const hit = 22.0;
      return Positioned(
        left: at.dx - hit / 2,
        top: at.dy - hit / 2,
        child: Tooltip(
          message: city.displayName,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: SizedBox(
              width: hit,
              height: hit,
              child: Center(
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.75),
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.background, width: 1),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Positioned(
      left: at.dx - pinSize / 2,
      top: at.dy - pinSize,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
                left: pinSize / 2 - 26,
                top: pinSize - 14,
                child: Container(
                  width: 52,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.rectangle,
                    borderRadius:
                        const BorderRadius.all(Radius.elliptical(26, 14)),
                    border: Border.all(
                        color: AppColors.accent.withValues(alpha: 0.7),
                        width: 1.5),
                    color: AppColors.accent.withValues(alpha: 0.12),
                  ),
                ),
              ),
            Icon(Icons.location_on_rounded,
                size: pinSize,
                color: AppColors.accent,
                shadows: [
                  Shadow(
                      color: AppColors.accent.withValues(alpha: 0.6),
                      blurRadius: 12),
                ]),
            Positioned(
              left: pinSize - 2,
              top: -4,
              child: Text.rich(
                TextSpan(children: [
                  TextSpan(
                      text: '${city.name} ',
                      style: TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w800)),
                  TextSpan(
                      text: city.plateCode,
                      style: TextStyle(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w800)),
                ]),
                softWrap: false,
                style: t.titleMedium?.copyWith(shadows: [
                  Shadow(color: AppColors.background, blurRadius: 6),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
