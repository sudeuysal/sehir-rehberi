import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_theme.dart';
import '../models/category_model.dart';
import '../models/geo_point.dart';
import '../providers/app_providers.dart';
import '../data/api_client.dart';
import '../providers/user_places_provider.dart';
import '../widgets/glass.dart';

/// "Mekan Ekle" — kullanıcı çok beğendiği bir mekanı önerir. Eklenen mekan,
/// aynı şehirde uygun kategori seçildiğinde önerilerde "Kullanıcı Önerisi"
/// etiketiyle çıkar.
class AddPlaceScreen extends ConsumerStatefulWidget {
  const AddPlaceScreen({super.key});

  @override
  ConsumerState<AddPlaceScreen> createState() => _AddPlaceScreenState();
}

class _AddPlaceScreenState extends ConsumerState<AddPlaceScreen> {
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _note = TextEditingController();
  final _author = TextEditingController();

  @override
  void initState() {
    super.initState();
    _author.text = ref.read(nicknameProvider);
    final city = ref.read(selectedCityProvider);
    if (city != null) {
      Future.microtask(
          () => ref.read(communityProvider.notifier).loadCity(city.id));
    }
    // Kayıtlı takma ad sonradan yüklenirse alanı doldur.
    ref.listenManual(nicknameProvider, (_, next) {
      if (_author.text.isEmpty && next.isNotEmpty) {
        setState(() => _author.text = next);
      }
    });
  }

  String? _categoryId;
  final Set<String> _subIds = {};

  /// 'gps' ya da şehirdeki referans noktasının id'si.
  String? _locationKey;
  GeoPoint? _gpsPoint;
  bool _gpsLoading = false;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _note.dispose();
    _author.dispose();
    super.dispose();
  }

  Future<void> _useGps() async {
    setState(() {
      _locationKey = 'gps';
      _gpsLoading = true;
    });
    try {
      final p = await ref.read(locationServiceProvider).currentPosition();
      if (mounted) setState(() => _gpsPoint = p);
    } catch (e) {
      if (!mounted) return;
      setState(() => _locationKey = null);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Konum alınamadı: $e')));
    } finally {
      if (mounted) setState(() => _gpsLoading = false);
    }
  }

  GeoPoint? _selectedPoint() {
    final city = ref.read(selectedCityProvider);
    if (city == null || _locationKey == null) return null;
    if (_locationKey == 'gps') return _gpsPoint;
    return city.referencePoints
        .firstWhere((r) => r.id == _locationKey,
            orElse: () => city.referencePoints.first)
        .location;
  }

  String? get _missing {
    if (_author.text.trim().length < 2) return 'Takma adını yaz';
    if (_name.text.trim().length < 2) return 'Mekanın adını yaz';
    if (_categoryId == null) return 'Bir kategori seç';
    if (_selectedPoint() == null) return 'Mekanın nerede olduğunu seç';
    return null;
  }

  Future<void> _save() async {
    final city = ref.read(selectedCityProvider);
    final point = _selectedPoint();
    if (city == null || point == null || _missing != null) return;
    setState(() => _saving = true);
    try {
      await ref.read(communityProvider.notifier).add(
            authorName: _author.text,
            cityId: city.id,
            name: _name.text,
            categoryId: _categoryId!,
            subCategoryIds: _subIds.toList(),
            location: point,
            address: _address.text.trim().isEmpty
                ? '${city.name} merkez'
                : _address.text,
            note: _note.text,
          );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.status == 409
              ? '“${_author.text.trim()}” adı başkasına ait, başka bir takma ad dene.'
              : e.message)));
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
            '“${_name.text.trim()}” eklendi! Önerilerde ♥ Kullanıcı Önerisi olarak çıkacak.')));
    context.pop();
  }

  TextStyle _chipText(bool selected) => TextStyle(
      color: selected ? AppColors.onPrimary : AppColors.textPrimary,
      fontWeight: selected ? FontWeight.w800 : FontWeight.w600);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final city = ref.watch(selectedCityProvider);
    final categories = ref.watch(categoriesProvider).valueOrNull ?? const [];
    final me = ref.watch(nicknameProvider);
    final myPlaces = ref
        .watch(userPlacesProvider)
        .where((p) =>
            p.cityId == city?.id &&
            me.isNotEmpty &&
            p.authorName?.toLowerCase() == me.toLowerCase())
        .toList();
    if (city == null) return const SizedBox.shrink();

    CategoryModel? category;
    for (final c in categories) {
      if (c.id == _categoryId) category = c;
    }

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                Row(children: [
                  IconButton(
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  const Spacer(),
                  const ThemeToggleButton(),
                ]),
                const SizedBox(height: 8),
                Text('Mekan Ekle', style: t.headlineMedium),
                const SizedBox(height: 4),
                Text(
                    '${city.name}\'da çok beğendiğin bir yeri öner, '
                    'gezi planlarında herkese çıksın.',
                    style: t.bodyLarge
                        ?.copyWith(color: AppColors.textSecondary)),
                const SizedBox(height: 24),
                _Label('Senin adın (önerilerde görünür)'),
                TextField(
                  controller: _author,
                  onChanged: (_) => setState(() {}),
                  maxLength: 24,
                  decoration: InputDecoration(
                    hintText: 'Takma ad, örn. GezginSude',
                    prefixIcon: const Icon(Icons.person_rounded),
                    helperText: _author.text.trim().length >= 2
                        ? 'Oy aldıkça güven puanın yükselecek'
                        : null,
                  ),
                ),
                const SizedBox(height: 12),
                _Label('Mekanın adı'),
                TextField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Örn. Köşebaşı Kahvecisi',
                    prefixIcon: Icon(Icons.storefront_rounded),
                  ),
                ),
                const SizedBox(height: 20),
                _Label('Kategori'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final c in categories)
                      ChoiceChip(
                        avatar: Icon(c.icon,
                            size: 18,
                            color: _categoryId == c.id
                                ? AppColors.onPrimary
                                : AppColors.accent),
                        label: Text(c.name),
                        selected: _categoryId == c.id,
                        selectedColor: AppColors.primary,
                        labelStyle: TextStyle(
                            color: _categoryId == c.id
                                ? AppColors.onPrimary
                                : AppColors.textPrimary,
                            fontWeight: FontWeight.w600),
                        showCheckmark: false,
                        onSelected: (_) => setState(() {
                          _categoryId = c.id;
                          _subIds.clear();
                        }),
                      ),
                  ],
                ),
                if (category != null) ...[
                  const SizedBox(height: 16),
                  _Label('Tarzı (isteğe bağlı)'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in category.subCategories)
                        FilterChip(
                          label: Text(s.name),
                          selected: _subIds.contains(s.id),
                          selectedColor: AppColors.primary,
                          checkmarkColor: AppColors.onPrimary,
                          labelStyle: _chipText(_subIds.contains(s.id)),
                          onSelected: (v) => setState(() =>
                              v ? _subIds.add(s.id) : _subIds.remove(s.id)),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 20),
                _Label('Nerede?'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      avatar: _gpsLoading
                          ? SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: AppColors.accent))
                          : Icon(Icons.my_location_rounded,
                              size: 18,
                              color: _locationKey == 'gps'
                                  ? AppColors.onPrimary
                                  : AppColors.accent),
                      label: const Text('Şu an buradayım'),
                      selected: _locationKey == 'gps',
                      selectedColor: AppColors.primary,
                      labelStyle: _chipText(_locationKey == 'gps'),
                      showCheckmark: false,
                      onSelected: (_) => _useGps(),
                    ),
                    for (final r in city.referencePoints)
                      ChoiceChip(
                        avatar: Icon(Icons.place_rounded,
                            size: 18,
                            color: _locationKey == r.id
                                ? AppColors.onPrimary
                                : AppColors.accent),
                        label: Text('${r.name} civarı'),
                        selected: _locationKey == r.id,
                        selectedColor: AppColors.primary,
                        labelStyle: _chipText(_locationKey == r.id),
                        showCheckmark: false,
                        onSelected: (_) =>
                            setState(() => _locationKey = r.id),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _address,
                  decoration: const InputDecoration(
                    hintText: 'Adres / tarif (isteğe bağlı)',
                    prefixIcon: Icon(Icons.signpost_rounded),
                  ),
                ),
                const SizedBox(height: 20),
                _Label('Neden çok beğendin?'),
                TextField(
                  controller: _note,
                  maxLines: 3,
                  maxLength: 200,
                  decoration: const InputDecoration(
                    hintText:
                        'Örn. Kahvesi harika, manzarası muhteşem, fiyatlar uygun…',
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _missing == null && !_saving ? _save : null,
                  icon: const Icon(Icons.favorite_rounded),
                  label: Text(_missing ?? 'Mekanı Öner'),
                ),
                if (myPlaces.isNotEmpty) ...[
                  const SizedBox(height: 32),
                  Text('${city.name}\'da eklediklerin',
                      style: t.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  for (final p in myPlaces)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: AppRadius.cardBr,
                        border: Border.all(color: AppColors.border),
                      ),
                      child: ListTile(
                        leading: Icon(Icons.favorite_rounded,
                            color: AppColors.accent),
                        title: Text(p.name,
                            style: t.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700)),
                        subtitle: Text(p.whyHere,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: t.bodySmall
                                ?.copyWith(color: AppColors.textSecondary)),
                        trailing: IconButton(
                          tooltip: 'Sil',
                          icon: Icon(Icons.delete_outline_rounded,
                              color: AppColors.textSecondary),
                          onPressed: () => ref
                              .read(communityProvider.notifier)
                              .remove(p.id),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text,
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(fontWeight: FontWeight.w800)),
      );
}
