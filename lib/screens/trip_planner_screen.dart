import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/router/app_router.dart';
import '../core/theme/app_theme.dart';
import '../data/repositories/place_repository.dart';
import '../models/category_model.dart';
import '../providers/app_providers.dart';
import '../widgets/glass.dart';
import '../widgets/location_selector.dart';

class TripPlannerScreen extends ConsumerWidget {
  const TripPlannerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final categories = ref.watch(categoriesProvider);
    final selection = ref.watch(tripSelectionProvider);
    final count = ref.watch(tripSelectionCountProvider);

    return Scaffold(
      body: categories.when(
        loading: () => Center(child: CircularProgressIndicator(color: AppColors.accent)),
        error: (e, _) => Center(child: Text('$e')),
        data: (cats) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                  20, MediaQuery.of(context).padding.top + 8, 20, 120),
              children: [
                Row(children: [
                  IconButton(
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                    style: IconButton.styleFrom(
                        backgroundColor: AppColors.surfaceAlt),
                  ),
                  const Spacer(),
                  if (selection.isNotEmpty)
                    TextButton(
                      onPressed: () =>
                          ref.read(tripSelectionProvider.notifier).clear(),
                      child: Text('Temizle',
                          style: TextStyle(color: AppColors.accent)),
                    ),
                  const ThemeToggleButton(),
                ]),
                const SizedBox(height: 12),
                Text('Bugün ne arıyorsun?', style: t.headlineMedium),
                const SizedBox(height: 4),
                Text('Tarzını ve modunu seç',
                    style: t.bodyLarge
                        ?.copyWith(color: AppColors.textSecondary)),
                const SizedBox(height: 14),
                const LocationSelector(compact: true),
                const SizedBox(height: 16),
                for (final (i, cat) in cats.indexed) ...[
                  _ActivityAccordion(
                    index: i + 1,
                    category: cat,
                    selectedSubs: selection[cat.id],
                    onToggle: () => ref
                        .read(tripSelectionProvider.notifier)
                        .toggleCategory(cat.id),
                    onToggleSub: (sub) => ref
                        .read(tripSelectionProvider.notifier)
                        .toggleSub(cat.id, sub),
                  ),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: FilledButton.icon(
          onPressed: selection.isEmpty
              ? null
              : () {
                  ref.read(resultsQueryProvider.notifier).state = ResultsQuery(
                    AppMode.tripPlanner,
                    [
                      for (final e in selection.entries)
                        CategorySelection(e.key, e.value),
                    ],
                  );
                  ref.read(resultsViewProvider.notifier).state =
                      ResultsView.route;
                  context.push(AppRoutes.results);
                },
          icon: const Icon(Icons.route_rounded),
          label: Text('Planımı Oluştur ($count Seçim)'),
        ),
      ),
    );
  }
}

/// Tasarımdaki büyük aktivite kartı: başlık solda, illüstrasyon sağda,
/// seçilince tarz hapları açılır.
class _ActivityAccordion extends StatelessWidget {
  final int index;
  final CategoryModel category;
  final Set<String>? selectedSubs;
  final VoidCallback onToggle;
  final ValueChanged<String> onToggleSub;

  const _ActivityAccordion({
    required this.index,
    required this.category,
    required this.selectedSubs,
    required this.onToggle,
    required this.onToggleSub,
  });

  bool get _active => selectedSubs != null;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.surfaceAlt, AppColors.surface],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
            color: _active ? AppColors.accent : AppColors.border,
            width: _active ? 1.6 : 1),
        boxShadow: AppShadows.soft,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onToggle,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('$index. ${category.name}',
                            style: t.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 2),
                        Text(
                          _active
                              ? (selectedSubs!.isEmpty
                                  ? 'Tüm tarzlar • seçildi'
                                  : '${selectedSubs!.length} tarz seçildi')
                              : '${category.subCategories.length} tarz seçeneği',
                          style: t.bodySmall?.copyWith(
                              color: _active
                                  ? AppColors.accent
                                  : AppColors.textSecondary,
                              fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  _Illustration(icon: category.icon, active: _active),
                  const SizedBox(width: 4),
                  AnimatedRotation(
                    turns: _active ? 0.5 : 0,
                    duration: const Duration(milliseconds: 220),
                    child: Icon(Icons.keyboard_arrow_down_rounded,
                        color: AppColors.textSecondary),
                  ),
                ],
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: !_active
                    ? const SizedBox(width: double.infinity)
                    : Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final s in category.subCategories)
                              _SubPill(
                                label: s.name,
                                selected: selectedSubs!.contains(s.id),
                                onTap: () => onToggleSub(s.id),
                              ),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kartın sağındaki "illüstrasyon": parlayan daire içinde büyük ikon.
class _Illustration extends StatelessWidget {
  final IconData icon;
  final bool active;
  const _Illustration({required this.icon, required this.active});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [
          AppColors.accent.withValues(alpha: active ? 0.45 : 0.25),
          AppColors.accent.withValues(alpha: 0.0),
        ]),
      ),
      child: Icon(icon, size: 40, color: AppColors.accent),
    );
  }
}

class _SubPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _SubPill(
      {required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(
              color: selected ? AppColors.accent : AppColors.border,
              width: 1.3),
        ),
        child: Text(label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: selected ? AppColors.onPrimary : AppColors.textPrimary)),
      ),
    );
  }
}
