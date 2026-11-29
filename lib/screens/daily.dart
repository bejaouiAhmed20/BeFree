import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/actions.dart';
import '../core/lu.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../providers.dart';
import '../widgets/common.dart';

String longDate(Tr t, DateTime d) => '${d.day} ${monthName(t, d.month)} ${d.year}';

// ============================================================================ Daily check-in
class CheckinScreen extends ConsumerStatefulWidget {
  const CheckinScreen({super.key, this.initial});
  final bool? initial;
  @override
  ConsumerState<CheckinScreen> createState() => _CheckinState();
}

class _CheckinState extends ConsumerState<CheckinScreen> {
  bool? _choice;
  String? _mood;
  final _note = TextEditingController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _choice = widget.initial;
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final t = ref.read(trProvider);
    final choice = _choice;
    if (choice == null) {
      snack(context, t('pick_answer'));
      return;
    }
    final ok = await confirm(
      context,
      ref,
      title: t('confirm_checkin'),
      message: choice ? t('confirm_yes_msg') : t('confirm_no_msg'),
      yes: t('submit'),
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    final store = ref.read(storeProvider);
    final res = await runAction(context, ref, () => store.doCheckin(success: choice, note: _note.text, mood: _mood));
    if (!mounted) return;
    setState(() => _busy = false);
    if (res != null) {
      if (!choice) snack(context, t('checked_in_off'));
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(revProvider);
    final t = ref.watch(trProvider);
    final c = BF.of(context);
    final store = ref.read(storeProvider);
    final now = DateTime.now();

    if (store.checkedInToday) {
      return Scaffold(
        appBar: BFAppBar(title: t('checkin_page_title')),
        body: EmptyState(icon: Lu.circleCheck, text: t('one_per_day')),
      );
    }

    Widget answer(bool yes) {
      final sel = _choice == yes;
      final color = yes ? c.greenDeep : c.red;
      return Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _choice = yes),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 8),
            decoration: BoxDecoration(
              color: sel ? color : c.bg,
              borderRadius: BorderRadius.circular(kRadius),
              border: Border.all(color: color, width: 2),
            ),
            child: Column(children: [
              Icon(yes ? Lu.check : Lu.x, size: 40, color: sel ? Colors.white : color),
              const SizedBox(height: 10),
              Text(yes ? t('yes_btn') : t('no_btn'), textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700, color: sel ? Colors.white : color)),
            ]),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: BFAppBar(title: t('checkin_page_title')),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
        Text(longDate(t, now), style: TextStyle(color: c.text2, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Text(t('checkin_question'), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, height: 1.2)),
        const SizedBox(height: 24),
        Row(children: [answer(true), const SizedBox(width: 14), answer(false)]),
        const SizedBox(height: 24),
        Text(t('mood'), style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final e in moods.entries)
            GestureDetector(
              onTap: () => setState(() => _mood = _mood == e.key ? null : e.key),
              child: Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _mood == e.key ? c.greenSoft : c.soft,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _mood == e.key ? c.green : Colors.transparent, width: 2),
                ),
                child: Text(e.value, style: const TextStyle(fontSize: 24)),
              ),
            ),
        ]),
        const SizedBox(height: 20),
        Text(t('note_optional'), style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        TextField(controller: _note, minLines: 3, maxLines: 6, maxLength: 500, decoration: InputDecoration(hintText: t('note_hint'))),
        const SizedBox(height: 16),
        FilledButton(onPressed: _busy ? null : _submit, child: Text(t('submit'))),
        const SizedBox(height: 12),
        Center(child: Text(t('honesty_note'), style: TextStyle(color: c.text2, fontSize: 12))),
      ]),
    );
  }
}

// ============================================================================ Streak details
class StreakScreen extends ConsumerWidget {
  const StreakScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(revProvider);
    final t = ref.watch(trProvider);
    final lang = ref.watch(langProvider);
    final c = BF.of(context);
    final store = ref.read(storeProvider);
    final info = store.streakInfo();
    final current = info['current'] as int;
    final best = info['best'] as int;
    final runs = (info['runs'] as List).cast<Json>();
    final lvl = store.streakLevel();
    final next = store.nextMilestone();
    final earned = store.userAchievements().map((e) => e['achievement_id']).toSet();
    final streakAch = store.achievements().where((a) => a['condition_type'] == 'streak').toList();

    return Scaffold(
      appBar: BFAppBar(title: t('streak_details')),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
        Center(
          child: Container(
            width: 110,
            height: 110,
            decoration: BoxDecoration(color: c.greenSoft, shape: BoxShape.circle),
            child: Icon(Lu.flame, size: 56, color: c.greenDeep),
          ),
        ),
        const SizedBox(height: 14),
        Center(child: Text('$current', style: const TextStyle(fontSize: 56, fontWeight: FontWeight.w800, height: 1))),
        Center(child: Text(t('current_streak'), style: TextStyle(color: c.text2, fontWeight: FontWeight.w600))),
        const SizedBox(height: 20),
        Row(children: [
          Expanded(child: _Tile(label: t('best_streak'), value: '$best', icon: Lu.trophy)),
          const SizedBox(width: 12),
          Expanded(child: _Tile(label: t('streak_level'), value: lvl == null ? '-' : loc(lvl, 'name', lang), icon: Lu.medal)),
        ]),
        const SizedBox(height: 14),
        Surface(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t('next_milestone'), style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            if (next == null)
              Text(t('max_level_reached'), style: TextStyle(color: c.text2))
            else ...[
              Row(children: [
                Expanded(child: Text(loc(next, 'name', lang), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
                Text('$current / ${next['days']}', style: TextStyle(color: c.text2, fontWeight: FontWeight.w600)),
              ]),
              const SizedBox(height: 10),
              Bar(value: current / (next['days'] as int), height: 12),
              const SizedBox(height: 8),
              Text('${(next['days'] as int) - current} ${t('days_to_go')}', style: TextStyle(color: c.text2, fontSize: 13)),
            ],
          ]),
        ),
        SectionHeader(t('streak_history')),
        if (runs.isEmpty)
          Surface(filled: true, child: Text(t('no_streaks_yet'), style: TextStyle(color: c.text2)))
        else
          for (final r in runs.take(12)) ...[
            Surface(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(children: [
                Icon(Lu.flame, size: 20, color: c.greenDeep),
                const SizedBox(width: 12),
                Expanded(child: Text('${fmtDate(parseDate(r['start'] as String))}  -  ${fmtDate(parseDate(r['end'] as String))}', style: const TextStyle(fontWeight: FontWeight.w600))),
                Text('${r['length']} ${t('days')}', style: TextStyle(color: c.greenDeep, fontWeight: FontWeight.w700)),
              ]),
            ),
            const SizedBox(height: 8),
          ],
        SectionHeader(t('unlockable')),
        for (final a in streakAch) ...[
          Surface(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(children: [
              IconTile(icon: earned.contains(a['id']) ? luIcon(a['icon']?.toString()) : Lu.lock, color: earned.contains(a['id']) ? c.greenDeep : c.text2, bg: earned.contains(a['id']) ? c.greenSoft : c.soft, size: 42),
              const SizedBox(width: 12),
              Expanded(child: Text(loc(a, 'title', lang), style: const TextStyle(fontWeight: FontWeight.w700))),
              Text(earned.contains(a['id']) ? t('unlocked') : '$best / ${a['condition_value']}', style: TextStyle(color: earned.contains(a['id']) ? c.greenDeep : c.text2, fontSize: 13, fontWeight: FontWeight.w600)),
            ]),
          ),
          const SizedBox(height: 8),
        ],
      ]),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.label, required this.value, required this.icon});
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final c = BF.of(context);
    return Surface(
      filled: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 20, color: c.text2),
        const SizedBox(height: 8),
        Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        Text(label, style: TextStyle(color: c.text2, fontSize: 12)),
      ]),
    );
  }
}

// ============================================================================ Calendar + day details
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});
  @override
  ConsumerState<CalendarScreen> createState() => _CalendarState();
}

class _CalendarState extends ConsumerState<CalendarScreen> {
  late DateTime _month;
  late String _selected;

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    _month = DateTime(n.year, n.month, 1);
    _selected = dateStr(n);
  }

  void _shift(int delta) => setState(() => _month = DateTime(_month.year, _month.month + delta, 1));

  Future<void> _editReflection(Json rec) async {
    final t = ref.read(trProvider);
    final ctrl = TextEditingController(text: (rec['note'] ?? '').toString());
    String? mood = rec['mood'] as String?;
    final date = rec['date'] as String;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t('daily_reflection'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Wrap(spacing: 8, children: [
              for (final e in moods.entries)
                GestureDetector(
                  onTap: () => setS(() => mood = mood == e.key ? null : e.key),
                  child: Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: mood == e.key ? BF.of(ctx).greenSoft : BF.of(ctx).soft, borderRadius: BorderRadius.circular(14)),
                    child: Text(e.value, style: const TextStyle(fontSize: 22)),
                  ),
                ),
            ]),
            const SizedBox(height: 12),
            TextField(controller: ctrl, minLines: 3, maxLines: 6, maxLength: 500, decoration: InputDecoration(hintText: t('note_hint'))),
            const SizedBox(height: 8),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t('save'))),
          ]),
        );
      }),
    );
    final text = ctrl.text;
    if (saved == true && mounted) {
      final store = ref.read(storeProvider);
      await runAction(context, ref, () => store.updateDay(date, note: text, mood: mood), showReward: false);
    }
  }

  Future<void> _toggleDayStatus(String date, String currentStatus) async {
    final t = ref.read(trProvider);
    final nextStatus = currentStatus == 'success' ? 'fail' : 'success';
    final ok = await confirm(
      context,
      ref,
      title: t('change_day_status'),
      message: nextStatus == 'fail' ? t('change_to_fail_confirm') : t('change_to_success_confirm'),
      yes: t('yes'),
      danger: nextStatus == 'fail',
    );
    if (!ok || !mounted) return;
    final store = ref.read(storeProvider);
    await runAction(context, ref, () => store.setDayStatus(date, nextStatus), showReward: false);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(revProvider);
    final t = ref.watch(trProvider);
    final lang = ref.watch(langProvider);
    final c = BF.of(context);
    final store = ref.read(storeProvider);
    final days = store.daysMap();
    final stats = store.monthStats(_month);
    final streak = store.streakInfo()['current'] as int;
    final todayS = store.today();
    final first = _month;
    final dim = DateTime(_month.year, _month.month + 1, 0).day;
    final lead = first.weekday - 1;
    final rows = ((lead + dim) / 7).ceil();
    final isThisMonth = _month.year == DateTime.now().year && _month.month == DateTime.now().month;

    final selDate = parseDate(_selected);
    final rec = days[_selected];
    final future = _selected.compareTo(todayS) > 0;
    final doneThatDay = store.challengesCompletedOn(_selected);
    final achThatDay = store.achievementsOn(_selected);

    String statusText;
    Color statusColor;
    Color statusBg;
    IconData statusIcon;
    if (rec != null && rec['status'] == 'success') {
      statusText = t('on_track');
      statusColor = c.greenDeep;
      statusBg = c.greenSoft;
      statusIcon = Lu.circleCheck;
    } else if (rec != null) {
      statusText = t('off_track');
      statusColor = c.red;
      statusBg = c.redSoft;
      statusIcon = Lu.x;
    } else {
      statusText = future ? t('future_day') : t('not_recorded');
      statusColor = c.text2;
      statusBg = c.soft;
      statusIcon = Lu.circle;
    }

    return Scaffold(
      appBar: BFAppBar(title: t('calendar')),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 32), children: [
        Row(children: [
          Expanded(
            child: Row(children: [
              Text('${monthName(t, _month.month).substring(0, 3)} ${_month.year}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              if (isThisMonth) ...[const SizedBox(width: 6), Pill(label: t('today'), color: c.greenDeep, bg: c.greenSoft)],
            ]),
          ),
          IconButton(onPressed: () => _shift(-1), icon: Icon(Directionality.of(context) == TextDirection.rtl ? Lu.chevronRight : Lu.chevronLeft)),
          IconButton(onPressed: () => _shift(1), icon: Icon(chevron(context))),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: _Stat(value: '${stats['success']}', label: t('good_days'), color: c.greenDeep)),
          const SizedBox(width: 8),
          Expanded(child: _Stat(value: '${stats['fail']}', label: t('off_days'), color: c.red)),
          const SizedBox(width: 8),
          Expanded(child: _Stat(value: stats['rate'] == null ? '-' : '${stats['rate']}%', label: t('success_rate'), color: c.text)),
          const SizedBox(width: 8),
          Expanded(child: _Stat(value: '$streak', label: t('streak'), color: c.text)),
        ]),
        const SizedBox(height: 16),
        Row(children: [
          for (var i = 1; i <= 7; i++) Expanded(child: Center(child: Text(weekdayLetter(t, i), style: TextStyle(color: c.text2, fontWeight: FontWeight.w700, fontSize: 12)))),
        ]),
        const SizedBox(height: 8),
        for (var r = 0; r < rows; r++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              for (var col = 0; col < 7; col++)
                Expanded(
                  child: Builder(builder: (context) {
                    final n = r * 7 + col - lead + 1;
                    if (n < 1 || n > dim) return const SizedBox(height: 44);
                    final d = DateTime(_month.year, _month.month, n);
                    final ds = dateStr(d);
                    final status = days[ds]?['status'] as String?;
                    final sel = ds == _selected;
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _selected = ds),
                      child: Container(
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: sel ? c.soft : Colors.transparent, borderRadius: BorderRadius.circular(14)),
                        child: StatusCircle(status: status, size: 32, isToday: ds == todayS, label: '$n'),
                      ),
                    );
                  }),
                ),
            ]),
          ),
        const SizedBox(height: 4),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _Legend(status: 'success', label: t('on_track')),
          const SizedBox(width: 18),
          _Legend(status: 'fail', label: t('off_track')),
          const SizedBox(width: 18),
          _Legend(status: null, label: t('upcoming')),
        ]),

        // ---- day details
        SectionHeader(t('selected_day')),
        Surface(
          child: Row(children: [
            Expanded(child: Text(longDate(t, selDate), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
            if (rec != null)
              InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () => _toggleDayStatus(_selected, (rec['status'] ?? 'fail').toString()),
                child: Pill(label: statusText, icon: statusIcon, color: statusColor, bg: statusBg),
              )
            else
              Pill(label: statusText, icon: statusIcon, color: statusColor, bg: statusBg),
          ]),
        ),
        const SizedBox(height: 12),
        Surface(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t('habits_challenges'), style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            if (doneThatDay.isEmpty)
              Text(t('nothing_that_day'), style: TextStyle(color: c.text2, fontSize: 14))
            else
              for (final ch in doneThatDay)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(children: [
                    IconTile(icon: categoryIcon(ch['category'] as String), size: 38),
                    const SizedBox(width: 12),
                    Expanded(child: Text(loc(ch, 'title', lang), style: const TextStyle(fontWeight: FontWeight.w600))),
                    RewardChips(xp: (ch['xp_reward'] as num).toInt(), coins: 0),
                  ]),
                ),
          ]),
        ),
        if (achThatDay.isNotEmpty) ...[
          const SizedBox(height: 12),
          Surface(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t('achievements_that_day'), style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              for (final a in achThatDay)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(children: [
                    IconTile(icon: luIcon(a['icon']?.toString()), color: c.greenDeep, bg: c.greenSoft, size: 38),
                    const SizedBox(width: 12),
                    Expanded(child: Text(loc(a, 'title', lang), style: const TextStyle(fontWeight: FontWeight.w600))),
                  ]),
                ),
            ]),
          ),
        ],
        const SizedBox(height: 12),
        Surface(
          filled: true,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(Lu.penLine, size: 18, color: c.text2),
              const SizedBox(width: 8),
              Expanded(child: Text(t('daily_reflection'), style: const TextStyle(fontWeight: FontWeight.w700))),
              if (rec != null && rec['mood'] != null) Text(moods[rec['mood']] ?? '', style: const TextStyle(fontSize: 22)),
            ]),
            const SizedBox(height: 10),
            Text(
              rec != null && (rec['note'] ?? '').toString().isNotEmpty ? rec['note'].toString() : t('no_reflection'),
              style: TextStyle(height: 1.5, color: rec != null && (rec['note'] ?? '').toString().isNotEmpty ? c.text : c.text2),
            ),
            if (rec != null) ...[
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _editReflection(rec),
                    icon: const Icon(Lu.pencil, size: 18),
                    label: Text(t('edit_reflection')),
                  ),
                ),
                if ((rec['note'] ?? '').toString().isNotEmpty) ...[
                  const SizedBox(width: 10),
                  IconButton.outlined(
                    tooltip: t('copy'),
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: rec['note'].toString()));
                      if (context.mounted) snack(context, t('copied'));
                    },
                    icon: const Icon(Lu.share2, size: 18),
                  ),
                ],
              ]),
            ],
          ]),
        ),
      ]),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, required this.color});
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = BF.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      decoration: BoxDecoration(color: c.soft, borderRadius: BorderRadius.circular(18)),
      child: Column(children: [
        Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color)),
        const SizedBox(height: 2),
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10, color: c.text2, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.status, required this.label});
  final String? status;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = BF.of(context);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      StatusCircle(status: status, size: 16),
      const SizedBox(width: 6),
      Text(label, style: TextStyle(fontSize: 12, color: c.text2, fontWeight: FontWeight.w600)),
    ]);
  }
}
