import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../models/city_model.dart';
import 'app_network_image.dart';

/// Şehrin fotoğraf adresi: elle seçilmişse o, değilse Türkçe Vikipedi'deki
/// sayfanın ana görseli (REST "page/summary" uç noktası, anahtarsız ve
/// tarayıcıdan da çağrılabilir).
final cityImageUrlProvider =
    FutureProvider.family<String?, CityModel>((ref, city) async {
  if (city.imageUrl != null) return city.imageUrl;
  final title = Uri.encodeComponent(
      (city.wikiTitle ?? city.name).replaceAll(' ', '_'));
  try {
    final res = await http.get(
      Uri.parse('https://tr.wikipedia.org/api/rest_v1/page/summary/$title'),
      headers: const {'Accept': 'application/json'},
    );
    if (res.statusCode != 200) return null;
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (data['type'] == 'disambiguation') return null;
    final img = (data['originalimage'] ?? data['thumbnail'])
        as Map<String, dynamic>?;
    final src = img?['source'] as String?;
    // SVG'ler genelde harita/bayrak; fotoğraf değil.
    if (src == null || src.toLowerCase().endsWith('.svg')) return null;
    return src;
  } catch (_) {
    return null;
  }
});

/// Şehrin fotoğrafını gösterir; yüklenirken shimmer, yoksa şık yedek.
class CityPhoto extends ConsumerWidget {
  final CityModel? city;
  const CityPhoto({super.key, required this.city});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = city;
    if (c == null) {
      return const AppNetworkImage(
          url: null, fallbackIcon: Icons.location_city_rounded);
    }
    return ref.watch(cityImageUrlProvider(c)).when(
          loading: () => const ShimmerBox(),
          error: (_, __) => const AppNetworkImage(
              url: null, fallbackIcon: Icons.location_city_rounded),
          data: (url) => AppNetworkImage(
              url: url, fallbackIcon: Icons.location_city_rounded),
        );
  }
}
