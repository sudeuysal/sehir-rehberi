import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/router/app_router.dart';
import '../core/theme/app_theme.dart';
import '../data/repositories/place_repository.dart';
import '../models/category_model.dart';
import '../providers/app_providers.dart';
import '../services/location_service.dart';
import '../widgets/city_app_bar.dart';
import '../widgets/location_selector.dart';
import '../widgets/pressable.dart';

class SingleTargetScreen extends ConsumerWidget {
  const SingleTargetScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final categories = ref.watch(categoriesProvider);
    final selectedCat = ref.watch(singleCategoryProvider);
    final selectedSub = ref.watch(singleSubCategoryProvider);

    return Scaffold(
      appBar: const CityAppBar(title: 'Tek Hedef Keşif'),
      body: categories.when(
        loading: () => Center(child: CircularProgressIndicator(color: AppColors.accent)),
        error: (e, _) => Center(child: Text('$e')),
        data: (cats) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
              children: [
                const LocationSelector(compact: true),
                const SizedBox(height: 24),
                Text('Ne arıyorsun?', style: t.titleLarge),
                const SizedBox(height: 4),
                Text('Bir kategori seç, ardından tarzını belirle.',
                    style: t.bodyMedium
                        ?.copyWith(color: AppColors.textSecondary)),
                const SizedBox(height: 16),
                LayoutBuilder(builder: (context, c) {
                  final cols = c.maxWidth > 500 ? 3 : 2;
                  final w = (c.maxWidth - (cols - 1) * 12) / cols;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final cat in cats)
                        SizedBox(
                          width: w,
                          child: _CategoryTile(
                            category: cat,
                            selected: cat.id == selectedCat,
                            onTap: () {
                              ref.read(singleCategoryProvider.notifier).state =
                                  cat.id;
                              ref
                                  .read(singleSubCategoryProvider.notifier)
                                  .state = null;
                            },
                          ),
                        ),
                    ],
                  );
                }),
                AnimatedSize(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutCubic,
                  child: selectedCat == null
                      ? const SizedBox(width: double.infinity)
                      : _SubCategoryPanel(
                          category:
                              cats.firstWhere((c) => c.id == selectedCat),
                          selectedSub: selectedSub,
                          onSelect: (id) => ref
                              .read(singleSubCategoryProvider.notifier)
                              .state = id,
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: FilledButton.icon(
          onPressed: selectedCat == null || selectedSub == null
              ? null
              : () {
                  ref.read(resultsQueryProvider.notifier).state = ResultsQuery(
                    AppMode.singleTarget,
                    [CategorySelection(selectedCat, {selectedSub})],
                  );
                  ref.read(sortOptionProvider.notifier).state =
                      SortOption.popular;
                  ref.read(resultsViewProvider.notifier).state =
                      ResultsView.list;
                  context.push(AppRoutes.results);
                },
          icon: const Icon(Icons.auto_awesome_rounded),
          label: const Text('En İyileri Göster'),
        ),
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final CategoryModel category;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryTile(
      {required this.category, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 96,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: AppRadius.cardBr,
          border: Border.all(
              color: selected ? AppColors.primary : AppColors.border),
          boxShadow: AppShadows.soft,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(category.icon,
                color: selected ? AppColors.onPrimary : AppColors.accent),
            Text(category.name,
                maxLines: 2,
                style: t.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: selected ? AppColors.onPrimary : AppColors.textPrimary)),
          ],
        ),
      ),
    );
  }
}

class _SubCategoryPanel extends StatelessWidget {
  final CategoryModel category;
  final String? selectedSub;
  final ValueChanged<String> onSelect;

  const _SubCategoryPanel(
      {required this.category,
      required this.selectedSub,
      required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${category.name} • Tarz seç', style: t.titleMedium),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in category.subCategories)
                ChoiceChip(
                  label: Text(s.name),
                  selected: s.id == selectedSub,
                  onSelected: (_) => onSelect(s.id),
                  labelStyle: t.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: s.id == selectedSub
                        ? AppColors.onPrimary
                        : AppColors.textPrimary,
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
