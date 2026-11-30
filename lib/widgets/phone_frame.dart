import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Geniş ekranda (bilgisayardaki tarayıcı) uygulamayı iPhone boyutunda bir
/// telefon çerçevesi içinde gösterir. Gerçek telefonda ve dar ekranda
/// uygulamaya hiç dokunmaz.
class PhoneFrame extends StatelessWidget {
  final Widget child;
  const PhoneFrame({super.key, required this.child});

  // iPhone 15 ekran ölçüleri (mantıksal piksel).
  static const _screen = Size(393, 852);
  static const _bezel = 12.0;
  static const _radius = 54.0;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final fits = mq.size.width > 600 &&
        mq.size.height > 500 &&
        kIsWeb; // Sadece tarayıcıda önizleme amaçlı.
    if (!fits) return child;

    final outer = Size(_screen.width + _bezel * 2, _screen.height + _bezel * 2);

    // FittedBox: telefon pencereye sığacak şekilde orantılı küçülür; hem
    // görüntü hem dokunma alanları birlikte ölçeklenir.
    return ColoredBox(
      color: const Color(0xFF2B2B30),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: FittedBox(
          child: Container(
            width: outer.width,
            height: outer.height,
            padding: const EdgeInsets.all(_bezel),
            decoration: BoxDecoration(
              color: const Color(0xFF0E0E10),
              borderRadius: BorderRadius.circular(_radius + _bezel),
              border: Border.all(color: const Color(0xFF55555C), width: 2),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x88000000),
                    blurRadius: 40,
                    offset: Offset(0, 20)),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(_radius),
              child: MediaQuery(
                data: mq.copyWith(
                  size: _screen,
                  padding: const EdgeInsets.only(top: 54, bottom: 34),
                  viewPadding: const EdgeInsets.only(top: 54, bottom: 34),
                ),
                child: Stack(
                  children: [
                    Positioned.fill(child: child),
                    const _StatusBar(),
                    const _HomeIndicator(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Saat, çentik (Dynamic Island) ve sinyal/pil ikonları.
class _StatusBar extends StatelessWidget {
  const _StatusBar();

  @override
  Widget build(BuildContext context) {
    final fg = Theme.of(context).brightness == Brightness.dark
        ? Colors.white
        : Colors.black;
    return IgnorePointer(
      child: SizedBox(
        height: 54,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 30),
          child: Row(
            children: [
              Text('9:41',
                  style: TextStyle(
                      color: fg, fontWeight: FontWeight.w700, fontSize: 16)),
              const Spacer(),
              Container(
                width: 124,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              const Spacer(),
              Icon(Icons.signal_cellular_alt_rounded, size: 17, color: fg),
              const SizedBox(width: 4),
              Icon(Icons.wifi_rounded, size: 17, color: fg),
              const SizedBox(width: 4),
              Icon(Icons.battery_full_rounded, size: 19, color: fg),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeIndicator extends StatelessWidget {
  const _HomeIndicator();

  @override
  Widget build(BuildContext context) {
    final fg = Theme.of(context).brightness == Brightness.dark
        ? Colors.white
        : Colors.black;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 8,
      child: IgnorePointer(
        child: Center(
          child: Container(
            width: 134,
            height: 5,
            decoration: BoxDecoration(
              color: fg.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ),
      ),
    );
  }
}
