import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers.dart';
import 'backend.dart';
import 'lu.dart';
import 'theme.dart';
import 'util.dart';

/// Runs a store action, refreshes the screens, shows reward feedback and celebrations
/// (level up, new achievements). Returns the result map, or null on failure (an error message is shown).
Future<Json?> runAction(
  BuildContext context,
  WidgetRef ref,
  Future<dynamic> Function() action, {
  bool showReward = true,
}) async {
  final t = ref.read(trProvider);
  final lang = ref.read(langProvider);
  final store = ref.read(storeProvider);
  final messenger = ScaffoldMessenger.of(context);
  try {
    final levelBefore = store.level;
    final res = await action();
    refreshAll(ref);
    final levelAfter = store.level;
    final out = res is Map ? Json.from(res) : <String, dynamic>{};
    final unlocked = store.takeUnlocked();
    if (showReward) {
      final xp = (out['xp'] as num?)?.toInt() ?? 0;
      final coins = (out['coins'] as num?)?.toInt() ?? 0;
      if (xp > 0 || coins > 0) {
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(SnackBar(content: Text('+$xp XP   +$coins ${t('coins')}')));
      }
    }
    for (final a in unlocked) {
      if (!context.mounted) break;
      await showCelebration(
        context,
        icon: luIcon(a['icon']?.toString()),
        color: const Color(0xFFF59E0B),
        title: t('achievement_unlocked'),
        subtitle: loc(a, 'title', lang),
      );
    }
    if (context.mounted && levelAfter > levelBefore) {
      await showCelebration(
        context,
        icon: Lu.trendingUp,
        color: BF.of(context).green,
        title: t('level_up'),
        subtitle: '${t('reached_level')} $levelAfter',
      );
    }
    return out;
  } catch (e) {
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(localizedError(t, e))));
    return null;
  }
}

/// Simple celebration dialog (reward unlocked, level up, item unlocked).
Future<void> showCelebration(
  BuildContext context, {
  required IconData icon,
  required Color color,
  required String title,
  required String subtitle,
  Widget? custom,
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => Consumer(builder: (ctx, ref, _) {
      final t = ref.watch(trProvider);
      final animate = ref.watch(settingsProvider).animate;
      final badge = custom ??
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color.withOpacity(.16)),
            child: Icon(icon, size: 48, color: color),
          );
      return Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            animate
                ? TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 600),
                    curve: Curves.elasticOut,
                    builder: (_, v, child) => Transform.scale(scale: v, child: child),
                    child: badge,
                  )
                : badge,
            const SizedBox(height: 18),
            Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(subtitle, textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: BF.of(ctx).text2)),
            const SizedBox(height: 22),
            FilledButton(onPressed: () => Navigator.pop(ctx), child: Text(t('continue'))),
          ]),
        ),
      );
    }),
  );
}
