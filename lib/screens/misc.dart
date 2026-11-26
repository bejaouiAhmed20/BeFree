import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/lu.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../providers.dart';
import '../widgets/common.dart';

String _stamp(String iso) {
  final d = DateTime.parse(iso).toLocal();
  return '${fmtDate(d)}  ${two(d.hour)}:${two(d.minute)}';
}

// ============================================================================ notification center
class NotificationCenterScreen extends ConsumerStatefulWidget {
  const NotificationCenterScreen({super.key});
  @override
  ConsumerState<NotificationCenterScreen> createState() => _NotifState();
}

class _NotifState extends ConsumerState<NotificationCenterScreen> {
  @override
  Widget build(BuildContext context) {
    ref.watch(revProvider);
    final t = ref.watch(trProvider);
    final lang = ref.watch(langProvider);
    final c = BF.of(context);
    final store = ref.read(storeProvider);
    final list = store.notifications();

    (IconData, String) describe(Json n) {
      final ref0 = n['ref'];
      switch (n['type']) {
        case 'achievement':
          final a = store.achievements().where((x) => x['id'] == ref0).toList();
          return (Lu.award, '${t('n_achievement')}: ${a.isEmpty ? '' : loc(a.first, 'title', lang)}');
        case 'level':
          return (Lu.trendingUp, '${t('n_level')} $ref0');
        case 'challenge':
          final ch = ref0 == null ? null : store.challenge(ref0 as Object);
          return (Lu.target, '${t('n_challenge')}: ${ch == null ? '' : loc(ch, 'title', lang)}');
        case 'event_joined':
          final ev = ref0 is int ? store.event(ref0) : null;
          return (Lu.calendarDays, '${t('n_event_joined')} ${ev == null ? '' : loc(ev, 'title', lang)}');
        default:
          final ev = ref0 is int ? store.event(ref0) : null;
          return (Lu.partyPopper, '${t('n_event_done')}: ${ev == null ? '' : loc(ev, 'title', lang)}');
      }
    }

    return Scaffold(
      appBar: BFAppBar(
        title: t('notification_center'),
        actions: [
          if (store.unreadCount > 0)
            TextButton(
              onPressed: () async {
                await store.markNotificationsRead();
                refreshAll(ref);
              },
              child: Text(t('mark_all_read')),
            ),
        ],
      ),
      body: list.isEmpty
          ? EmptyState(icon: Lu.bell, text: t('no_notifications'))
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final n = list[i];
                final d = describe(n);
                final unread = n['read'] != true;
                return Surface(
                  padding: const EdgeInsets.all(14),
                  child: Row(children: [
                    IconTile(icon: d.$1, color: c.greenDeep, bg: c.greenSoft, size: 42),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(d.$2, style: TextStyle(fontWeight: unread ? FontWeight.w800 : FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text(_stamp(n['at'] as String), style: TextStyle(fontSize: 12, color: c.text2)),
                      ]),
                    ),
                    if (unread) Container(width: 9, height: 9, decoration: BoxDecoration(color: c.red, shape: BoxShape.circle)),
                  ]),
                );
              },
            ),
    );
  }
}

// ============================================================================ coin / XP history
class _HistoryList extends ConsumerWidget {
  const _HistoryList({required this.rows, required this.unit, required this.icon});
  final List<Json> rows;
  final String unit;
  final IconData icon;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(trProvider);
    final c = BF.of(context);
    if (rows.isEmpty) return EmptyState(icon: icon, text: t('nothing_yet'));
    var earned = 0;
    var spent = 0;
    for (final r in rows) {
      final a = (r['amount'] as num).toInt();
      if (a >= 0) {
        earned += a;
      } else {
        spent += -a;
      }
    }
    return ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 32), children: [
      Row(children: [
        Expanded(child: Surface(filled: true, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t('earned'), style: TextStyle(color: c.text2, fontSize: 12)), Text('+${fmt(earned)}', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: c.greenDeep))]))),
        if (spent > 0) ...[
          const SizedBox(width: 10),
          Expanded(child: Surface(filled: true, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t('spent'), style: TextStyle(color: c.text2, fontSize: 12)), Text('-${fmt(spent)}', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: c.red))]))),
        ],
      ]),
      const SizedBox(height: 12),
      for (final r in rows) ...[
        Surface(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(children: [
            IconTile(icon: icon, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t('r_${r['reason'] ?? r['type']}'), style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(_stamp((r['created_at'] ?? r['at'] ?? DateTime.now().toIso8601String()).toString()), style: TextStyle(fontSize: 12, color: c.text2)),
              ]),
            ),
            Text('${(r['amount'] as num) >= 0 ? '+' : ''}${fmt(r['amount'] as num)} $unit', style: TextStyle(fontWeight: FontWeight.w800, color: (r['amount'] as num) >= 0 ? c.greenDeep : c.red)),
          ]),
        ),
        const SizedBox(height: 8),
      ],
    ]);
  }
}

class CoinHistoryScreen extends ConsumerWidget {
  const CoinHistoryScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(revProvider);
    final t = ref.watch(trProvider);
    final store = ref.read(storeProvider);
    return Scaffold(appBar: BFAppBar(title: t('coin_history')), body: _HistoryList(rows: store.coinTransactions(), unit: '', icon: Lu.coins));
  }
}

class XpHistoryScreen extends ConsumerWidget {
  const XpHistoryScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(revProvider);
    final t = ref.watch(trProvider);
    final store = ref.read(storeProvider);
    return Scaffold(appBar: BFAppBar(title: t('xp_history')), body: _HistoryList(rows: store.xpTransactions(), unit: 'XP', icon: Lu.zap));
  }
}
