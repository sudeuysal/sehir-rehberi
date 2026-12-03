import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../data/api_client.dart';
import '../models/place_model.dart';
import '../providers/user_places_provider.dart';

/// Kullanıcı önerisi kartının alt kısmı: öneren kişi, güven rozeti ve
/// "Gittim, beğendim / beğenmedim" oyları.
class UserSuggestionPanel extends ConsumerWidget {
  final PlaceModel place;
  const UserSuggestionPanel({super.key, required this.place});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final author = place.authorName ?? 'Anonim';
    final trust = ref.watch(authorTrustProvider(place.authorName));
    final votes = ref.watch(votesProvider)[place.id] ?? const PlaceVotes();
    final me = ref.watch(nicknameProvider);
    final isMine = me.isNotEmpty && author.toLowerCase() == me.toLowerCase();

    Future<void> vote(int value) async {
      try {
        // Hesabı yoksa önce takma ad al (oylar kişi başı tek olsun diye).
        if (ref.read(accountProvider).token == null) {
          final nick = await _askNickname(context);
          if (nick == null) return;
          await ref.read(accountProvider.notifier).ensure(nick);
        }
        await ref.read(communityProvider.notifier).vote(place.id, value);
      } on ApiException catch (e) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
              content: Text(e.status == 409
                  ? 'Bu takma ad alınmış, başka bir ad dene.'
                  : e.message)));
      }
    }

    final trustColor = switch (trust.label) {
      'Çok Güvenilir' => AppColors.success,
      'Güvenilir' => AppColors.accent,
      'Az Güvenilir' => const Color(0xFFE0864A),
      _ => AppColors.textSecondary,
    };

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.accentSoft,
              child: Text(author.characters.first.toUpperCase(),
                  style: t.labelLarge?.copyWith(
                      color: AppColors.accent, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Öneren: $author',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          t.labelLarge?.copyWith(fontWeight: FontWeight.w800)),
                  Text(
                      trust.total == 0
                          ? 'Henüz oy almadı'
                          : '%${trust.percent} beğeni • ${trust.total} oy',
                      style: t.labelSmall
                          ?.copyWith(color: AppColors.textSecondary)),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: trustColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(100),
                border: Border.all(color: trustColor),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.verified_rounded, size: 14, color: trustColor),
                const SizedBox(width: 4),
                Text(trust.label,
                    style: t.labelSmall?.copyWith(
                        color: trustColor, fontWeight: FontWeight.w800)),
              ]),
            ),
          ]),
          const SizedBox(height: 10),
          if (isMine)
            Text(
                'Bu senin önerin • ${votes.up} beğeni, ${votes.down} beğenmeme',
                style: t.labelSmall?.copyWith(color: AppColors.textSecondary))
          else ...[
            Text('Buraya gittin mi? Oyun önereni güvenilir yapar.',
                style: t.labelSmall?.copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: 6),
            Row(children: [
              Expanded(
                child: _VoteButton(
                  icon: Icons.thumb_up_alt_rounded,
                  label: 'Beğendim (${votes.up})',
                  selected: votes.mine == 1,
                  onTap: () => vote(1),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _VoteButton(
                  icon: Icons.thumb_down_alt_rounded,
                  label: 'Beğenmedim (${votes.down})',
                  selected: votes.mine == -1,
                  onTap: () => vote(-1),
                ),
              ),
            ]),
          ],
        ],
      ),
    );
  }
}

class _VoteButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _VoteButton(
      {required this.icon,
      required this.label,
      required this.selected,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.onPrimary : AppColors.textPrimary;
    return Material(
      color: selected ? AppColors.primary : AppColors.surfaceAlt,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: fg),
              const SizedBox(width: 6),
              Flexible(
                child: Text(label,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context)
                        .textTheme
                        .labelMedium
                        ?.copyWith(color: fg, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Oy vermeden önce bir kerelik takma ad sorar.
Future<String?> _askNickname(BuildContext context) {
  final c = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Takma adın ne?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Her kişi bir mekana bir kez oy verebilsin diye '
              'bir takma ad alıyoruz.'),
          const SizedBox(height: 12),
          TextField(
            controller: c,
            autofocus: true,
            maxLength: 24,
            decoration: const InputDecoration(hintText: 'örn. GezginSude'),
          ),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Vazgeç')),
        FilledButton(
            onPressed: () {
              final v = c.text.trim();
              if (v.length >= 2) Navigator.pop(ctx, v);
            },
            child: const Text('Devam')),
      ],
    ),
  );
}
