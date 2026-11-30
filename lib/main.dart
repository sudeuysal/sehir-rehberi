import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'providers/app_providers.dart';
import 'widgets/phone_frame.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: SehirRehberiApp()));
}

Brightness? _lastBrightness;

class SehirRehberiApp extends ConsumerWidget {
  const SehirRehberiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    final platform = MediaQuery.platformBrightnessOf(context);
    final isDark = mode == ThemeMode.dark ||
        (mode == ThemeMode.system && platform == Brightness.dark);
    final palette = isDark ? AppPalette.dark : AppPalette.light;

    SystemChrome.setSystemUIOverlayStyle(
        isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark);

    // Renkler AppColors üzerinden okunduğu için, tema değişince Theme'e bağlı
    // olmayan widget'lar da dahil tüm ağaç yeniden çizilmeli.
    if (_lastBrightness != null && _lastBrightness != palette.brightness) {
      WidgetsBinding.instance.addPostFrameCallback(
          (_) => WidgetsBinding.instance.reassembleApplication());
    }
    _lastBrightness = palette.brightness;

    return MaterialApp.router(
      title: 'Şehir Rehberi',
      debugShowCheckedModeBanner: false,
      // AppTheme.of aktif paleti de günceller.
      theme: AppTheme.of(palette),
      routerConfig: ref.watch(routerProvider),
      // Bilgisayardaki tarayıcıda telefon çerçevesi içinde göster.
      builder: (context, child) => PhoneFrame(child: child!),
      locale: const Locale('tr', 'TR'),
      supportedLocales: const [Locale('tr', 'TR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}
