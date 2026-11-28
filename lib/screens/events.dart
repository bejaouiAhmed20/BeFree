import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/actions.dart';
import '../core/lu.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../providers.dart';
import '../widgets/common.dart';
import '../widgets/topbar.dart';
import '../widgets/visuals.dart';

Color _evColor(Json ev) => hexColor((ev['color'] ?? '#22C55E').toString());

String _statusLine(Tr t, Json p) {
  switch (p['status']) {
    case 'upcoming':
      return '${t('starts_in')} ${p['starts_in']} ${t('day')}';
    case 'completed':
      return t('event_completed');
    case 'ended':
      return t('event_ended');
    default:
      return '${p['days_left']} ${t('days_left')}';
  }
}

class _EventCard extends ConsumerWidget {
  const _EventCard({required this.ev, this.part});
  final Json ev;
  final Json? part;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(trProvider);
    final lang = ref.watch(langProvider);
    final c = BF.of(context);
    final color = _evColor(ev);
    final p = part;
    return Surface(
      onTap: () => push(context, EventDetailScreen(eventId: ev['id'] as Object)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          IconTile(icon: luIcon(ev['icon']?.toString()), color: color, bg: color.withOpacity(.14), size: 52),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(loc(ev, 'title', lang), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 3),
              Text(
                p == null ? '${ev['duration_days']} ${t('n_days')} · ${t('start_${ev['start_rule']}')}' : _statusLine(t, p),
                style: TextStyle(fontSize: 13, color: c.text2),
              ),
            ]),
          ),
          Icon(chevron(context), color: c.text2),
        ]),
        if (p != null) ...[
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: Text('${p['progress']} ${t('of')} ${p['required']}', style: TextStyle(fontSize: 12, color: c.text2, fontWeight: FontWeight.w600))),
            Text('${((p['progress'] as int) * 100 / (p['required'] as int)).round()}%', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
          ]),
          const SizedBox(height: 6),
          Bar(value: (p['progress'] as int) / (p['required'] as int), color: color),
        ],
        const SizedBox(height: 12),
        RewardChips(xp: (ev['xp_reward'] as num).toInt(), coins: (ev['coin_reward'] as num).toInt()),
      ]),
    );
  }
}

// ============================================================================ dashboard
class EventsScreen extends ConsumerWidget {
  const EventsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(revProvider);
    final t = ref.watch(trProvider);
    final c = BF.of(context);
    final store = ref.read(storeProvider);
    final active = store.activeParticipations();
    final activeIds = active.map((p) => (p['event'] as Json)['id']).toSet();
    final others = store.events().where((e) => !activeIds.contains(e['id'])).toList();
    final featured = others.where((e) => e['featured'] == true).toList();
    final rest = others.where((e) => e['featured'] != true).toList();
    final done = store.eventHistory();

    return Column(children: [
      TopBar(title: t('nav_events')),
      Expanded(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 24), children: [
          Text(t('events'), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
          if (active.isNotEmpty) ...[
            SectionHeader(t('active_events'), trailing: '${active.length}'),
            for (final p in active) ...[
              _EventCard(ev: p['event'] as Json, part: p),
              const SizedBox(height: 10),
            ],
          ],
          if (featured.isNotEmpty) ...[
            SectionHeader(t('featured')),
            for (final e in featured) ...[
              _EventCard(ev: e),
              const SizedBox(height: 10),
            ],
          ],
          if (rest.isNotEmpty) ...[
            SectionHeader(t('available_events')),
            for (final e in rest) ...[
              _EventCard(ev: e),
              const SizedBox(height: 10),
            ],
          ],
          if (active.isEmpty && featured.isEmpty && rest.isEmpty) EmptyState(icon: Lu.calendarDays, text: t('no_active_events')),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => push(context, const EventHistoryScreen()),
            icon: const Icon(Lu.history, size: 18),
            label: Text('${t('event_history')}${done.isEmpty ? '' : ' (${done.length})'}'),
          ),
          const SizedBox(height: 14),
          Text(t('leaderboard_note'), style: TextStyle(color: c.text2, fontSize: 12, height: 1.4)),
        ]),
      ),
    ]);
  }
}

// ============================================================================ details
class EventDetailScreen extends ConsumerWidget {
  const EventDetailScreen({super.key, required this.eventId});
  final Object eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(revProvider);
    final t = ref.watch(trProvider);
    final lang = ref.watch(langProvider);
    final c = BF.of(context);
    final store = ref.read(storeProvider);
    final ev = store.event(eventId);
    if (ev == null) {
      return Scaffold(appBar: BFAppBar(title: t('events')), body: EmptyState(icon: Lu.calendarDays, text: t('err_not_found')));
    }
    final p = store.participation(eventId);
    final status = p?['status'] as String?;
    final inProgress = status == 'upcoming' || status == 'active' || (status == 'completed' && p?['claimed'] != true);
    final color = _evColor(ev);
    final itemId = ev['reward_item_id'];
    final rewardItem = itemId is int ? store.item(itemId) : null;
    final preview = store.eventStartFor(ev);

    return Scaffold(
      appBar: BFAppBar(title: t('events')),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 32), children: [
        Container(
          height: 150,
          decoration: BoxDecoration(color: color.withOpacity(.14), borderRadius: BorderRadius.circular(24)),
          child: Center(child: Icon(luIcon(ev['icon']?.toString()), size: 72, color: color)),
        ),
        const SizedBox(height: 16),
        Text(loc(ev, 'title', lang), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, height: 1.2)),
        const SizedBox(height: 8),
        Text(loc(ev, 'description', lang), style: TextStyle(fontSize: 15, color: c.text2, height: 1.5)),
        const SizedBox(height: 18),
        Surface(
          child: Column(children: [
            _InfoRow(label: t('duration'), value: '${ev['duration_days']} ${t('n_days')}'),
            _InfoRow(label: t('required_days'), value: '${ev['required_days']}'),
            _InfoRow(label: t('starts_on'), value: p != null ? fmtDate(parseDate(p['start'] as String)) : (preview == DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day) ? t('today') : fmtDate(preview))),
            _InfoRow(label: t('ends_on'), value: p != null ? fmtDate(parseDate(p['end'] as String)) : fmtDate(addDays(preview, (ev['duration_days'] as int) - 1)), last: true),
          ]),
        ),
        const SizedBox(height: 14),
        Text(t('event_how'), style: TextStyle(color: c.text2, fontSize: 13, height: 1.4)),
        SectionHeader(t('rewards')),
        Row(children: [
          Expanded(child: RewardChips(xp: (ev['xp_reward'] as num).toInt(), coins: (ev['coin_reward'] as num).toInt())),
          if (rewardItem != null) BadgeView(item: rewardItem, size: 44),
        ]),
        if (p != null) ...[
          SectionHeader(t('participation')),
          Surface(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(_statusLine(t, p), style: const TextStyle(fontWeight: FontWeight.w700))),
                Text('${((p['progress'] as int) * 100 / (p['required'] as int)).round()}%', style: const TextStyle(fontWeight: FontWeight.w800)),
              ]),
              const SizedBox(height: 10),
              Bar(value: (p['progress'] as int) / (p['required'] as int), color: color, height: 12),
              const SizedBox(height: 8),
              Text('${p['progress']} ${t('of')} ${p['required']}', style: TextStyle(color: c.text2, fontSize: 13)),
            ]),
          ),
        ],
        const SizedBox(height: 22),
        if (status == 'completed' && p?['claimed'] != true)
          FilledButton(
            onPressed: () async {
              final res = await runAction(context, ref, () => store.claimEvent(eventId));
              if (res != null && context.mounted && res['item'] != null) {
                final it = res['item'] as Json;
                await showCelebration(context, icon: Lu.gift, color: c.greenDeep, title: t('item_unlocked'), subtitle: loc(it, 'name', lang), custom: SizedBox(height: 90, child: ItemPreview(item: it, height: 90)));
              }
            },
            child: Text(t('claim_rewards')),
          )
        else if (inProgress)
          Surface(filled: true, child: Center(child: Text(t('joined'), style: TextStyle(fontWeight: FontWeight.w700, color: c.greenDeep))))
        else
          FilledButton(
            onPressed: () => runAction(context, ref, () => store.joinEvent(eventId), showReward: false),
            child: Text(t('join_event')),
          ),
        if (status == 'ended') ...[
          const SizedBox(height: 10),
          Center(child: Text(t('event_not_completed'), style: TextStyle(color: c.text2, fontSize: 13))),
        ],
        const SizedBox(height: 16),
        Text(t('leaderboard_note'), style: TextStyle(color: c.text2, fontSize: 12, height: 1.4)),
      ]),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value, this.last = false});
  final String label;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final c = BF.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: c.border))),
      child: Row(children: [
        Text(label, style: TextStyle(color: c.text2)),
        const SizedBox(width: 12),
        Expanded(child: Text(value, textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w700))),
      ]),
    );
  }
}

// ============================================================================ history
class EventHistoryScreen extends ConsumerWidget {
  const EventHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(revProvider);
    final t = ref.watch(trProvider);
    final lang = ref.watch(langProvider);
    final c = BF.of(context);
    final list = ref.read(storeProvider).eventHistory();
    return Scaffold(
      appBar: BFAppBar(title: t('event_history')),
      body: list.isEmpty
          ? EmptyState(icon: Lu.history, text: t('nothing_yet'))
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final h = list[i];
                final ev = h['event'] as Json;
                final ok = h['completed'] == true;
                return Surface(
                  onTap: () => push(context, EventDetailScreen(eventId: ev['id'] as Object)),
                  child: Row(children: [
                    IconTile(icon: ok ? Lu.circleCheck : Lu.x, color: ok ? c.greenDeep : c.red, bg: ok ? c.greenSoft : c.redSoft, size: 46),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(loc(ev, 'title', lang), style: const TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text('${fmtDate(parseDate(h['start'] as String))} - ${fmtDate(parseDate(h['end'] as String))} · ${h['progress']}/${h['required']}', style: TextStyle(fontSize: 12, color: c.text2)),
                      ]),
                    ),
                    if (ok) RewardChips(xp: (ev['xp_reward'] as num).toInt(), coins: 0),
                  ]),
                );
              },
            ),
    );
  }
}
