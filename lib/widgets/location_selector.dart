import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../providers/app_providers.dart';

/// "Konum Referansı Seçici" — GPS veya şehir içi özel nokta.
class LocationSelector extends ConsumerWidget {
  final bool compact;
  const LocationSelector({super.key, this.compact = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = ref.watch(locationReferenceProvider);
    final t = Theme.of(context).textTheme;

    ref.listen(locationReferenceProvider.select((s) => s.error), (_, err) {
      if (err != null) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(err)));
      }
    });

    return Material(
      color: AppColors.surface,
      borderRadius: AppRadius.cardBr,
      child: InkWell(
        borderRadius: AppRadius.cardBr,
        onTap: () => showLocationSheet(context),
        child: Container(
          padding: EdgeInsets.all(compact ? 12 : 16),
          decoration: BoxDecoration(
            borderRadius: AppRadius.cardBr,
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.accentSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: loc.isLoading
                    ? Padding(
                        padding: EdgeInsets.all(11),
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: AppColors.accent),
                      )
                    : Icon(
                        loc.type == ReferenceType.gps
                            ? Icons.my_location_rounded
                            : Icons.place_rounded,
                        color: AppColors.accent,
                        size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Mesafe referansı',
                        style: t.labelSmall
                            ?.copyWith(color: AppColors.textSecondary)),
                    Text(loc.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
              Text('Değiştir',
                  style: t.labelLarge?.copyWith(
                      color: AppColors.accent, fontWeight: FontWeight.w700)),
              Icon(Icons.chevron_right_rounded,
                  color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showLocationSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _LocationSheet(),
  );
}

class _LocationSheet extends ConsumerWidget {
  const _LocationSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final city = ref.watch(selectedCityProvider);
    final loc = ref.watch(locationReferenceProvider);
    final notifier = ref.read(locationReferenceProvider.notifier);
    final t = Theme.of(context).textTheme;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.8),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          children: [
            Text('Konum referansı', style: t.titleLarge),
            const SizedBox(height: 4),
            Text('Mekanlar bu noktaya olan mesafeye göre hesaplanır.',
                style: t.bodyMedium?.copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: 16),
            _OptionTile(
              icon: Icons.my_location_rounded,
              title: 'Mevcut GPS Konumum',
              subtitle: 'Cihazın anlık konumunu kullan',
              selected: loc.type == ReferenceType.gps && loc.error == null,
              onTap: () {
                Navigator.pop(context);
                notifier.useGps();
              },
            ),
            const SizedBox(height: 20),
            Text('ŞEHİR İÇİ ÖZEL NOKTA',
                style: t.labelSmall?.copyWith(
                    color: AppColors.textSecondary,
                    letterSpacing: 1.1,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            for (final p in city?.referencePoints ?? const []) ...[
              _OptionTile(
                icon: Icons.place_outlined,
                title: p.name,
                subtitle: p.description,
                selected: loc.type == ReferenceType.cityPoint &&
                    loc.point == p.location,
                onTap: () {
                  notifier.selectPoint(p);
                  Navigator.pop(context);
                },
              ),
              const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _OptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: selected ? AppColors.accent : AppColors.border,
              width: selected ? 1.5 : 1),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.accent),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                  Text(subtitle,
                      style: t.bodySmall
                          ?.copyWith(color: AppColors.textSecondary)),
                ],
              ),
            ),
            if (selected)
              Icon(Icons.check_circle_rounded, color: AppColors.accent),
          ],
        ),
      ),
    );
  }
}
