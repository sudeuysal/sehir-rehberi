import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/router/app_router.dart';
import '../core/theme/app_theme.dart';
import '../data/repositories/osm_place_repository.dart';
import '../data/turkey_cities.dart';
import '../models/city_model.dart';
import '../providers/app_providers.dart';
import '../providers/user_places_provider.dart';
import '../widgets/city_photo.dart';
import '../widgets/glass.dart';
import '../widgets/pressable.dart';
import '../widgets/turkey_map.dart';

/// Haritada işaretli (henüz girilmemiş) şehir.
final mapPickedCityIdProvider = StateProvider<String>((ref) => 'istanbul');

/// 01 — Harita üzerinden şehir seçimi.
class MapSelectionScreen extends ConsumerWidget {
  const MapSelectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final cities = ref.watch(citiesProvider);
    final pickedId = ref.watch(mapPickedCityIdProvider);

    return Scaffold(
      body: SafeArea(
        child: cities.when(
          loading: () =>
              Center(child: CircularProgressIndicator(color: AppColors.accent)),
          error: (e, _) => Center(child: Text('Şehirler yüklenemedi: $e')),
          data: (list) {
            final picked = list.firstWhere((c) => c.id == pickedId,
                orElse: () => list.first);
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(children: [
                    BrandMark(),
                    Spacer(),
                    ThemeToggleButton(),
                  ]),
                  const SizedBox(height: 20),
                  Text('Harita Üzerinden Seçim', style: t.headlineMedium),
                  const SizedBox(height: 4),
                  Text('Keşfetmek istediğin şehri haritadan seç',
                      style: t.bodyLarge
                          ?.copyWith(color: AppColors.textSecondary)),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: TurkeyMap(
                        cities: list,
                        selected: picked,
                        onSelect: (c) => ref
                            .read(mapPickedCityIdProvider.notifier)
                            .state = c.id,
                      ),
                    ),
                  ),
                  _PickedCityCard(
                    city: picked,
                    onTap: () async {
                      final c = await showCitySearchSheet(context, list);
                      if (c != null) {
                        ref.read(mapPickedCityIdProvider.notifier).state = c.id;
                      }
                    },
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: () {
                      ref.read(selectedCityProvider.notifier).state = picked;
                      // Kullanıcı mod/aktivite seçerken mekanlar arka planda
                      // hazırlansın.
                      final repo = ref.read(placeRepositoryProvider);
                      if (repo is OsmPlaceRepository) repo.prefetch(picked);
                      ref
                          .read(communityProvider.notifier)
                          .loadCity(picked.id, force: true);
                      ref.read(tripSelectionProvider.notifier).clear();
                      context.push(AppRoutes.mode);
                    },
                    child: const Text('Şehre Giriş Yap'),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// 81 il arasında ad ya da plaka koduyla arama yapılan alt sayfa.
Future<CityModel?> showCitySearchSheet(
    BuildContext context, List<CityModel> cities) {
  return showModalBottomSheet<CityModel>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _CitySearchSheet(cities: cities),
  );
}

class _CitySearchSheet extends StatefulWidget {
  final List<CityModel> cities;
  const _CitySearchSheet({required this.cities});

  @override
  State<_CitySearchSheet> createState() => _CitySearchSheetState();
}

class _CitySearchSheetState extends State<_CitySearchSheet> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final q = TurkeyCities.idOf(_q.trim());
    final list = widget.cities
        .where((c) =>
            q.isEmpty || c.id.contains(q) || c.plateCode.startsWith(q))
        .toList();

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.75,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
              20, 0, 20, MediaQuery.of(context).viewInsets.bottom),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Şehir seç', style: t.titleLarge),
              const SizedBox(height: 12),
              TextField(
                autofocus: true,
                onChanged: (v) => setState(() => _q = v),
                decoration: const InputDecoration(
                  hintText: 'Şehir adı veya plaka kodu (örn. 01)',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: list.isEmpty
                    ? Center(
                        child: Text('Eşleşen şehir yok.',
                            style: t.bodyMedium?.copyWith(
                                color: AppColors.textSecondary)))
                    : ListView.builder(
                        itemCount: list.length,
                        itemBuilder: (_, i) {
                          final c = list[i];
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              backgroundColor: AppColors.accentSoft,
                              child: Text(c.plateCode,
                                  style: t.labelLarge?.copyWith(
                                      color: AppColors.accent,
                                      fontWeight: FontWeight.w800)),
                            ),
                            title: Text(c.name,
                                style: t.titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700)),
                            subtitle: Text(c.tagline,
                                style: t.bodySmall?.copyWith(
                                    color: AppColors.textSecondary)),
                            onTap: () => Navigator.pop(context, c),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickedCityCard extends StatelessWidget {
  final CityModel city;
  final VoidCallback onTap;
  const _PickedCityCard({required this.city, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Pressable(
      onTap: onTap,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: Container(
          key: ValueKey(city.id),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadius.cardBr,
            border: Border.all(color: AppColors.border),
            boxShadow: AppShadows.soft,
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  width: 84,
                  height: 64,
                  child: CityPhoto(city: city),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(city.displayName,
                        style: t.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(city.tagline,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodySmall
                            ?.copyWith(color: AppColors.textSecondary)),
                  ],
                ),
              ),
              Icon(Icons.unfold_more_rounded, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
