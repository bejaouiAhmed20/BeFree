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
import 'challenges.dart';
import 'daily.dart';
import 'events.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(revProvider);
    final t = ref.watch(trProvider);
    final lang = ref.watch(langProvider);
    final c = BF.of(context);
    final store = ref.read(storeProvider);

    final hour = DateTime.now().hour;
    final greet = hour < 12 ? t('good_morning') : (hour < 18 ? t('good_afternoon') : t('good_evening'));
    final name = (store.profile['username'] ?? '').toString();
    final info = store.streakInfo();
    final current = info['current'] as int;
    final best = info['best'] as int;
    final goal = (store.profile['primary_goal'] ?? '').toString();
    final todayRec = store.todayRecord;
    final overview = store.dailyOverview();
    final byCat = overview['byCategory'] as Map<String, bool>;
    final quests = store.dailyQuests();
    final days = store.daysMap();

    // Monday-first week strip
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final monday = addDays(today, -(today.weekday - 1));

    // event reminder: an event you joined, otherwise a featured one
    final active = store.activeParticipations();
    Json? eventCard;
    Json? part;
    if (active.isNotEmpty) {
      part = active.first;
      eventCard = part['event'] as Json;
    } else {
      final feat = store.events().where((e) => e['featured'] == true && store.participation(e['id'] as Object) == null).toList();
      if (feat.isNotEmpty) eventCard = feat.first;
    }

    return Column(children: [
      TopBar(title: t('nav_home')),
      Expanded(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
          Text(greet, style: TextStyle(fontSize: 14, color: c.text2, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Flexible(
              child: Text(
                name.isEmpty ? '👋' : '$name 👋',
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (store.streakLevel() != null) ...[
              const SizedBox(width: 8),
              RankBadge(rank: store.streakLevel(), lang: lang, iconSize: 28, fontSize: 13),
            ],
          ]),
          const SizedBox(height: 16),

          // ---- streak
          Surface(
            onTap: () => push(context, const StreakScreen()),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Pill(label: t('current_streak').toUpperCase(), icon: Lu.flame, color: c.greenDeep, bg: c.greenSoft),
                    const SizedBox(height: 12),
                    Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                      Text('$current ${t('streak_days')}', style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w800)),
                      const SizedBox(width: 8),
                      Text(t('streak_free'), style: TextStyle(fontSize: 20, color: c.greenDeep, fontWeight: FontWeight.w700)),
                    ]),
                    const SizedBox(height: 4),
                    Text('${t('personal_best')}: $best ${t('days').toLowerCase()} · ${t('keep_going')}', style: TextStyle(color: c.text2, fontSize: 13)),
                  ]),
                ),
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(color: c.greenSoft, shape: BoxShape.circle),
                  child: Icon(Lu.flame, size: 34, color: c.greenDeep),
                ),
              ]),
              const SizedBox(height: 18),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                for (var i = 0; i < 7; i++)
                  Builder(builder: (context) {
                    final ds = dateStr(addDays(monday, i));
                    final st = days[ds]?['status'] as String?;
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: st == null
                          ? null
                          : () async {
                              final nextStatus = st == 'success' ? 'fail' : 'success';
                              final ok = await confirm(
                                context,
                                ref,
                                title: t('change_day_status'),
                                message: nextStatus == 'fail' ? t('change_to_fail_confirm') : t('change_to_success_confirm'),
                                yes: t('yes'),
                                danger: nextStatus == 'fail',
                              );
                              if (!ok || !context.mounted) return;
                              await runAction(context, ref, () => store.setDayStatus(ds, nextStatus), showReward: false);
                            },
                      child: Column(children: [
                        Text(weekdayLetter(t, i + 1), style: TextStyle(fontSize: 12, color: i == today.weekday - 1 ? c.text : c.text2, fontWeight: i == today.weekday - 1 ? FontWeight.w800 : FontWeight.w500)),
                        const SizedBox(height: 6),
                        StatusCircle(
                          size: 32,
                          status: st,
                          isToday: i == today.weekday - 1,
                        ),
                      ]),
                    );
                  }),
              ]),
              const SizedBox(height: 10),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: InkWell(
                  onTap: () => push(context, const CalendarScreen()),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Lu.calendarDays, size: 16, color: c.greenDeep),
                      const SizedBox(width: 6),
                      Text(t('view_calendar'), style: TextStyle(color: c.greenDeep, fontWeight: FontWeight.w700, fontSize: 13)),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 14),

          // ---- check-in
          Surface(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(Lu.circleCheck, size: 20, color: c.greenDeep),
                const SizedBox(width: 8),
                Text(t('daily_checkin'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              ]),
              const SizedBox(height: 8),
              if (todayRec == null) ...[
                Text(goal.isEmpty ? t('checkin_question') : t('checkin_goal_q'), style: TextStyle(color: c.text2, fontSize: 14)),
                if (goal.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(goal, style: const TextStyle(fontWeight: FontWeight.w700)),
                ],
                const SizedBox(height: 16),
                Row(children: [
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: c.greenDeep, minimumSize: const Size.fromHeight(60)),
                      onPressed: () => push(context, const CheckinScreen(initial: true)),
                      icon: const Icon(Lu.check, size: 22),
                      label: Text(t('yes_stayed'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 14)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(foregroundColor: c.red, side: BorderSide(color: c.red, width: 1.5), minimumSize: const Size.fromHeight(60)),
                      onPressed: () => push(context, const CheckinScreen(initial: false)),
                      icon: const Icon(Lu.x, size: 22),
                      label: Text(t('no_slipped'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 14)),
                    ),
                  ),
                ]),
                const SizedBox(height: 12),
                Center(child: Text(t('honesty_note'), style: TextStyle(color: c.text2, fontSize: 12))),
              ] else
                Row(children: [
                  StatusCircle(status: todayRec['status'] as String?, size: 40),
                  const SizedBox(width: 12),
                  Expanded(child: Text(todayRec['status'] == 'success' ? t('checked_in_good') : t('checked_in_off'), style: const TextStyle(fontSize: 14, height: 1.4))),
                ]),
            ]),
          ),

          // ---- daily challenges
          SectionHeader(t('daily_challenges'), trailing: '${overview['done']} ${t('of')} ${overview['total']} ${t('x_of_y_done')}'),
          Row(children: [
            for (final cat in categories)
              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(color: byCat[cat] == true ? c.greenSoft : c.soft, borderRadius: BorderRadius.circular(16)),
                  child: Column(children: [
                    Icon(byCat[cat] == true ? Lu.circleCheck : categoryIcon(cat), size: 20, color: byCat[cat] == true ? c.greenDeep : c.text2),
                    const SizedBox(height: 4),
                    Text(t(cat), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: byCat[cat] == true ? c.greenDeep : c.text2)),
                  ]),
                ),
              ),
          ]),
          const SizedBox(height: 12),
          for (final q in quests) ...[
            ChallengeTile(ch: q),
            const SizedBox(height: 10),
          ],

          // ---- event reminder
          if (eventCard != null) ...[
            SectionHeader(t('event_reminder')),
            Surface(
              onTap: () => push(context, EventDetailScreen(eventId: eventCard!['id'] as Object)),
              child: Row(children: [
                IconTile(icon: luIcon(eventCard['icon']?.toString()), color: hexColor((eventCard['color'] ?? '#22C55E').toString()), size: 52),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(loc(eventCard, 'title', lang), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(
                      part == null
                          ? '${eventCard['duration_days']} ${t('n_days')} · ${t('start_${eventCard['start_rule']}')}'
                          : (part['status'] == 'upcoming'
                              ? '${t('starts_in')} ${part['starts_in']} ${t('day')}'
                              : '${part['progress']} ${t('of')} ${part['required']} · ${part['days_left']} ${t('days_left')}'),
                      style: TextStyle(color: c.text2, fontSize: 13),
                    ),
                  ]),
                ),
                Icon(chevron(context), color: c.text2),
              ]),
            ),
          ],
          const SizedBox(height: 22),
          Center(child: Text(t('footer_note'), style: TextStyle(color: c.text2, fontSize: 13))),
        ]),
      ),
    ]);
  }
}
