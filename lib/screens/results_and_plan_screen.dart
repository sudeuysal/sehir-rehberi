import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../providers/app_providers.dart';
import '../services/location_service.dart';
import '../widgets/app_network_image.dart';
import '../widgets/city_app_bar.dart';
import '../widgets/location_selector.dart';
import '../widgets/place_card.dart';
import '../widgets/route_timeline.dart';

class ResultsAndPlanScreen extends ConsumerWidget {
  const ResultsAndPlanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(resultsQueryProvider);
    final view = ref.watch(resultsViewProvider);
    final sort = ref.watch(sortOptionProvider);

    return Scaffold(
      appBar: CityAppBar(
          title: query?.mode == AppMode.tripPlanner
              ? 'Gezi Planın'
              : 'En İyi Seçenekler'),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Column(
                  children: [
                    const LocationSelector(compact: true),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<ResultsView>(
                        segments: const [
                          ButtonSegment(
                              value: ResultsView.list,
                              icon: Icon(Icons.view_agenda_outlined),
                              label: Text('Liste')),
                          ButtonSegment(
                              value: ResultsView.route,
                              icon: Icon(Icons.timeline_rounded),
                              label: Text('Rota / Sıralı Plan')),
                        ],
                        selected: {view},
                        showSelectedIcon: false,
                        onSelectionChanged: (s) => ref
                            .read(resultsViewProvider.notifier)
                            .state = s.first,
                        style: ButtonStyle(
                          backgroundColor: WidgetStateProperty.resolveWith(
                              (s) => s.contains(WidgetState.selected)
                                  ? AppColors.primary
                                  : AppColors.surfaceAlt),
                          foregroundColor: WidgetStateProperty.resolveWith(
                              (s) => s.contains(WidgetState.selected)
                                  ? AppColors.onPrimary
                                  : AppColors.textPrimary),
                          side: WidgetStatePropertyAll(
                              BorderSide(color: AppColors.border)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (view == ResultsView.list)
                SizedBox(
                  height: 56,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 10),
                    children: [
                      for (final o in SortOption.values)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(o.label),
                            selected: sort == o,
                            onSelected: (_) => ref
                                .read(sortOptionProvider.notifier)
                                .state = o,
                            labelStyle: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: sort == o
                                        ? AppColors.onPrimary
                                        : AppColors.textPrimary),
                          ),
                        ),
                    ],
                  ),
                )
              else
                const SizedBox(height: 8),
              Expanded(
                child: view == ResultsView.list
                    ? const _ListView()
                    : const _RouteView(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ListView extends ConsumerWidget {
  const _ListView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final places = ref.watch(sortedPlacesProvider);
    final subs = ref.watch(selectedSubCategoryIdsProvider);
    return places.when(
      loading: () => const _LoadingList(),
      error: (e, _) => _Message(text: 'Sonuçlar alınamadı: $e'),
      data: (list) => list.isEmpty
          ? const _Message(text: 'Bu seçim için mekan bulunamadı.')
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 14),
              itemBuilder: (_, i) => PlaceCard(
                  item: list[i], rank: i + 1, preferredSubs: subs),
            ),
    );
  }
}

class _RouteView extends ConsumerWidget {
  const _RouteView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final steps = ref.watch(routePlanProvider);
    final label = ref.watch(locationReferenceProvider.select((s) => s.label));
    final start = ref.watch(locationReferenceProvider.select((s) => s.point)) ??
        ref.watch(selectedCityProvider)!.center;
    return steps.when(
      loading: () => const _LoadingList(),
      error: (e, _) => _Message(text: 'Rota oluşturulamadı: $e'),
      data: (list) => list.isEmpty
          ? const _Message(text: 'Rota için uygun mekan bulunamadı.')
          : RouteTimeline(
              steps: list,
              startLabel: label,
              start: start,
              preferredSubs: ref.watch(selectedSubCategoryIdsProvider)),
    );
  }
}

class _LoadingList extends StatelessWidget {
  const _LoadingList();

  @override
  Widget build(BuildContext context) => ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        itemCount: 4,
        separatorBuilder: (_, __) => const SizedBox(height: 14),
        itemBuilder: (context, i) => i == 0
            ? Row(children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: AppColors.accent),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Gerçek mekanlar OpenStreetMap\'ten getiriliyor… '
                    'İlk yükleme 30 saniye kadar sürebilir.',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: AppColors.textSecondary),
                  ),
                ),
              ])
            : ShimmerBox(height: 300, radius: AppRadius.cardBr),
      );
}

class _Message extends StatelessWidget {
  final String text;
  const _Message({required this.text});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(text,
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .bodyLarge
                  ?.copyWith(color: AppColors.textSecondary)),
        ),
      );
}
