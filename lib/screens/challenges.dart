import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/actions.dart';
import '../core/lu.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../providers.dart';
import '../widgets/common.dart';
import '../widgets/topbar.dart';

// ---------------------------------------------------------------------------- helpers
String _unit(Json ch, String lang) => loc(ch, 'unit', lang);

String _progressText(Json ch, Json st, String lang) {
  final u = _unit(ch, lang);
  final base = '${fmt(st['progress'] as num)} / ${fmt(st['target'] as num)}';
  return u.isEmpty ? base : '$base $u';
}

/// Last day of the challenge's current period (or its custom end date).
DateTime _deadline(Json ch) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final end = ch['end'];
  if (ch['custom'] == true && end is String && end.isNotEmpty) return parseDate(end);
  switch (ch['frequency']) {
    case 'weekly':
      return addDays(today, 7 - today.weekday);
    case 'monthly':
      return DateTime(today.year, today.month + 1, 0);
    default:
      return today;
  }
}

// String _resetText(Tr t, Json ch) {
//   final left = daysBetween(DateTime.now(), _deadline(ch));
//   if (ch['frequency'] == 'daily' && ch['custom'] != true) {
//     final now = DateTime.now();
//     final h = 24 - now.hour;
//     return '${t('resets_in')} ${h}h';
//   }
//   return '${t('ends_in')} ${left < 0 ? 0 : left + 1} ${t('days').toLowerCase()}';
// }

/// Asks for an amount (daily challenges with a numeric target).
Future<int?> _askAmount(BuildContext context, Tr t, Json ch, String lang) async {
  final ctrl = TextEditingController();
  final u = _unit(ch, lang);
  final v = await showDialog<int>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(t('enter_amount'), style: const TextStyle(fontWeight: FontWeight.w700)),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(hintText: t('amount'), suffixText: u),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('cancel'))),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(96, 46)),
          onPressed: () => Navigator.pop(ctx, int.tryParse(ctrl.text.trim())),
          child: Text(t('save')),
        ),
      ],
    ),
  );
  return v;
}

/// Logs progress for a challenge, asking for an amount when needed.
Future<void> logChallengeUi(BuildContext context, WidgetRef ref, Json ch) async {
  final t = ref.read(trProvider);
  final lang = ref.read(langProvider);
  final store = ref.read(storeProvider);
  var amount = 1;
  if (ch['frequency'] == 'daily' && (ch['target'] as num) > 1) {
    final v = await _askAmount(context, t, ch, lang);
    if (v == null || v <= 0 || !context.mounted) return;
    amount = v;
  }
  if (!context.mounted) return;
  await runAction(context, ref, () => store.logChallenge(ch['id'] as Object, amount: amount));
}

// ---------------------------------------------------------------------------- tile
class ChallengeTile extends ConsumerWidget {
  const ChallengeTile({super.key, required this.ch});
  final Json ch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(revProvider);
    final t = ref.watch(trProvider);
    final lang = ref.watch(langProvider);
    final c = BF.of(context);
    final store = ref.read(storeProvider);
    final st = store.challengeState(ch);
    final done = st['done'] == true;
    final target = st['target'] as int;
    final progress = st['progress'] as int;
    final freq = ch['frequency'] as String;
    final numeric = target > 1;
    final loggedToday = st['logged_today'] == true && freq != 'daily';

    Widget action;
    if (done) {
      action = Pill(label: t('completed'), icon: Lu.circleCheck, color: c.greenDeep, bg: c.greenSoft);
    } else if (loggedToday) {
      action = Pill(label: t('logged_today'), icon: Lu.check, color: c.text2);
    } else {
      final label = freq == 'daily' ? (numeric ? t('log_progress') : t('complete_challenge')) : t('add_step');
      action = FilledButton(
        style: FilledButton.styleFrom(minimumSize: const Size(0, 42), padding: const EdgeInsets.symmetric(horizontal: 18), textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        onPressed: () => logChallengeUi(context, ref, ch),
        child: Text(label),
      );
    }

    return Surface(
      onTap: () => push(context, ChallengeDetailScreen(challengeId: ch['id'] as Object)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          IconTile(icon: categoryIcon(ch['category'] as String), color: done ? c.greenDeep : c.text, bg: done ? c.greenSoft : c.soft),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(t(ch['category'] as String).toUpperCase(), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: c.text2, letterSpacing: .4)),
                if (ch['custom'] == true) ...[const SizedBox(width: 8), Icon(Lu.pencil, size: 12, color: c.text2)],
              ]),
              const SizedBox(height: 3),
              Text(loc(ch, 'title', lang), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, height: 1.25)),
              if (loc(ch, 'description', lang).isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(loc(ch, 'description', lang), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: c.text2, height: 1.3)),
              ],
            ]),
          ),
        ]),
        if (numeric) ...[
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: Text(_progressText(ch, st, lang), style: TextStyle(fontSize: 12, color: c.text2, fontWeight: FontWeight.w600))),
            Text('${(progress * 100 / target).round()}%', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 6),
          Bar(value: progress / target),
        ],
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: RewardChips(xp: (ch['xp_reward'] as num).toInt(), coins: (ch['coin_reward'] as num).toInt())),
          action,
        ]),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------- dashboard
class ChallengesScreen extends ConsumerStatefulWidget {
  const ChallengesScreen({super.key});
  @override
  ConsumerState<ChallengesScreen> createState() => _ChallengesState();
}

class _ChallengesState extends ConsumerState<ChallengesScreen> {
  int _cat = 0; // 0 = all
  int _freq = 0;

  @override
  Widget build(BuildContext context) {
    ref.watch(revProvider);
    final t = ref.watch(trProvider);
    final lang = ref.watch(langProvider);
    final c = BF.of(context);
    final store = ref.read(storeProvider);

    final xp = store.xp;
    final lvl = store.level;
    final (inLevel, need) = levelInfo(xp, lvl, store.levelBase);
    final streakLvl = store.streakLevel();
    final freq = frequencies[_freq];
    var list = store.challengesFor(freq);
    if (_cat > 0) list = list.where((x) => x['category'] == categories[_cat - 1]).toList();
    var done = 0;
    for (final x in store.challengesFor(freq)) {
      if (store.challengeState(x)['done'] == true) done++;
    }
    final totalForFreq = store.challengesFor(freq).length;
    final title = freq == 'daily' ? t('daily_quests') : (freq == 'weekly' ? t('weekly_challenges') : t('monthly_challenges'));

    return Column(children: [
      TopBar(title: t('nav_challenges')),
      Expanded(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
          Surface(
            filled: true,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Pill(label: '${t('level').toUpperCase()} $lvl${streakLvl == null ? '' : ' · ${loc(streakLvl, 'name', lang).toUpperCase()}'}', icon: Lu.medal, color: c.greenDeep, bg: c.greenSoft),
                const Spacer(),
                Text('${(inLevel * 100 / need).round()}%', style: const TextStyle(fontWeight: FontWeight.w800)),
              ]),
              const SizedBox(height: 12),
              Text(t('active_growth_path'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Bar(value: inLevel / need, height: 12),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: Text('${fmt(inLevel)} / ${fmt(need)} XP', style: TextStyle(color: c.text2, fontSize: 12))),
                Icon(Lu.zap, size: 14, color: c.greenDeep),
                const SizedBox(width: 4),
                Text('${fmt(need - inLevel)} ${t('xp_remaining')}', style: TextStyle(color: c.greenDeep, fontWeight: FontWeight.w700, fontSize: 12)),
              ]),
            ]),
          ),
          const SizedBox(height: 16),
          FilterChips(labels: [t('all'), t('physical'), t('mental'), t('soul')], index: _cat, onChanged: (i) => setState(() => _cat = i)),
          const SizedBox(height: 12),
          SegTabs(labels: [t('daily'), t('weekly'), t('monthly')], index: _freq, onChanged: (i) => setState(() => _freq = i)),
          SectionHeader(title, trailing: '$done/$totalForFreq · ${_periodNote(t, freq)}'),
          if (list.isEmpty)
            Surface(filled: true, child: Center(child: Text(t('no_challenges'), style: TextStyle(color: c.text2), textAlign: TextAlign.center)))
          else
            for (final x in list) ...[
              ChallengeTile(ch: x),
              const SizedBox(height: 10),
            ],
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => push(context, const CreateChallengeScreen()),
                icon: const Icon(Lu.plus, size: 18),
                label: Text(t('create_challenge'), maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => push(context, const ChallengeHistoryScreen()),
                icon: const Icon(Lu.history, size: 18),
                label: Text(t('challenge_history'), maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
          ]),
        ]),
      ),
    ]);
  }

  String _periodNote(Tr t, String freq) => freq == 'daily' ? t('period_daily') : (freq == 'weekly' ? t('period_weekly') : t('period_monthly'));
}

// ---------------------------------------------------------------------------- details
class ChallengeDetailScreen extends ConsumerWidget {
  const ChallengeDetailScreen({super.key, required this.challengeId});
  final Object challengeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(revProvider);
    final t = ref.watch(trProvider);
    final lang = ref.watch(langProvider);
    final c = BF.of(context);
    final store = ref.read(storeProvider);
    final ch = store.challenge(challengeId);
    if (ch == null) {
      return Scaffold(appBar: BFAppBar(title: t('challenges')), body: EmptyState(icon: Lu.target, text: t('err_not_found')));
    }
    final st = store.challengeState(ch);
    final done = st['done'] == true;
    final target = st['target'] as int;
    final progress = st['progress'] as int;
    final freq = ch['frequency'] as String;
    final numeric = target > 1;
    final loggedToday = st['logged_today'] == true && freq != 'daily';
    final dl = _deadline(ch);

    String label;
    if (freq == 'daily') {
      label = numeric ? t('log_progress') : t('complete_challenge');
    } else {
      label = t('add_step');
    }

    return Scaffold(
      appBar: BFAppBar(title: t('challenges')),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
        Row(children: [
          IconTile(icon: categoryIcon(ch['category'] as String), size: 56, color: c.greenDeep, bg: c.greenSoft),
          const SizedBox(width: 14),
          Expanded(
            child: Wrap(spacing: 8, runSpacing: 6, children: [
              Pill(label: t(ch['category'] as String)),
              Pill(label: t(freq)),
            ]),
          ),
        ]),
        const SizedBox(height: 16),
        Text(loc(ch, 'title', lang), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, height: 1.2)),
        if (loc(ch, 'description', lang).isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(loc(ch, 'description', lang), style: TextStyle(fontSize: 15, color: c.text2, height: 1.5)),
        ],
        const SizedBox(height: 20),
        Surface(
          child: Column(children: [
            _Row(label: t('difficulty'), value: t(ch['difficulty'].toString())),
            _Row(label: t('deadline'), value: fmtDate(dl)),
            _Row(label: t('frequency'), value: freq == 'daily' ? t('period_daily') : (freq == 'weekly' ? t('period_weekly') : t('period_monthly'))),
            _Row(label: t('progress'), value: _progressText(ch, st, lang), last: true),
          ]),
        ),
        const SizedBox(height: 14),
        Bar(value: progress / target, height: 12),
        const SizedBox(height: 18),
        Text(t('reward'), style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        RewardChips(xp: (ch['xp_reward'] as num).toInt(), coins: (ch['coin_reward'] as num).toInt()),
        const SizedBox(height: 24),
        if (done)
          Surface(filled: true, child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Lu.circleCheck, color: c.greenDeep), const SizedBox(width: 8), Text(t('completed'), style: TextStyle(fontWeight: FontWeight.w700, color: c.greenDeep))]))
        else if (loggedToday)
          Surface(filled: true, child: Center(child: Text('${t('logged_today')} · ${t('step_once_day')}', style: TextStyle(color: c.text2, fontWeight: FontWeight.w600))))
        else
          FilledButton(onPressed: () => logChallengeUi(context, ref, ch), child: Text(label)),
        if (ch['custom'] == true) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: c.red),
            icon: const Icon(Lu.trash2, size: 18),
            label: Text(t('delete_challenge')),
            onPressed: () async {
              final ok = await confirm(context, ref, title: t('delete_challenge'), message: t('delete_challenge_q'), yes: t('delete'), danger: true);
              if (!ok || !context.mounted) return;
              await store.deleteChallenge(challengeId);
              refreshAll(ref);
              if (context.mounted) Navigator.of(context).pop();
            },
          ),
        ],
      ]),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value, this.last = false});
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

// ---------------------------------------------------------------------------- create
class CreateChallengeScreen extends ConsumerStatefulWidget {
  const CreateChallengeScreen({super.key});
  @override
  ConsumerState<CreateChallengeScreen> createState() => _CreateState();
}

class _CreateState extends ConsumerState<CreateChallengeScreen> {
  final _name = TextEditingController();
  final _desc = TextEditingController();
  final _target = TextEditingController(text: '1');
  int _cat = 0;
  int _freq = 0;
  DateTime? _start;
  DateTime? _end;
  bool _reminder = false;

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    _target.dispose();
    super.dispose();
  }

  Future<void> _pick(bool start) async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: (start ? _start : _end) ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (d != null) setState(() => start ? _start = d : _end = d);
  }

  Future<void> _save() async {
    final store = ref.read(storeProvider);
    final target = int.tryParse(_target.text.trim()) ?? 1;
    final res = await runAction(
      context,
      ref,
      () => store.createChallenge(
        title: _name.text,
        description: _desc.text,
        category: categories[_cat],
        frequency: frequencies[_freq],
        target: target,
        start: _start == null ? null : dateStr(_start!),
        end: _end == null ? null : dateStr(_end!),
        reminder: _reminder,
      ),
      showReward: false,
    );
    if (res != null && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(trProvider);
    final c = BF.of(context);
    Widget dateField(String label, DateTime? v, bool start) => Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => _pick(start),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: c.soft, borderRadius: BorderRadius.circular(18)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: TextStyle(fontSize: 12, color: c.text2)),
                const SizedBox(height: 4),
                Text(v == null ? '-' : fmtDate(v), style: const TextStyle(fontWeight: FontWeight.w700)),
              ]),
            ),
          ),
        );

    return Scaffold(
      appBar: BFAppBar(title: t('create_challenge')),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
        Text(t('challenge_name'), style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        TextField(controller: _name, maxLength: 60, decoration: const InputDecoration(counterText: '')),
        const SizedBox(height: 14),
        Text(t('description'), style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        TextField(controller: _desc, minLines: 2, maxLines: 4, maxLength: 200, decoration: const InputDecoration(counterText: '')),
        const SizedBox(height: 14),
        Text(t('category'), style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        FilterChips(labels: [t('physical'), t('mental'), t('soul')], index: _cat, onChanged: (i) => setState(() => _cat = i)),
        const SizedBox(height: 14),
        Text(t('frequency'), style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        SegTabs(labels: [t('daily'), t('weekly'), t('monthly')], index: _freq, onChanged: (i) => setState(() => _freq = i)),
        const SizedBox(height: 14),
        Text(t('target'), style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        TextField(controller: _target, keyboardType: TextInputType.number),
        const SizedBox(height: 14),
        Row(children: [dateField(t('start_date'), _start, true), const SizedBox(width: 12), dateField(t('end_date'), _end, false)]),
        const SizedBox(height: 8),
        SwitchListTile(contentPadding: EdgeInsets.zero, value: _reminder, onChanged: (v) => setState(() => _reminder = v), title: Text(t('reminder'))),
        const SizedBox(height: 12),
        FilledButton(onPressed: _save, child: Text(t('save'))),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------- history
class ChallengeHistoryScreen extends ConsumerWidget {
  const ChallengeHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(revProvider);
    final t = ref.watch(trProvider);
    final lang = ref.watch(langProvider);
    final c = BF.of(context);
    final hist = ref.read(storeProvider).challengeHistory();

    Widget section(String status, String title) {
      final items = hist.where((h) => h['status'] == status).toList();
      if (items.isEmpty) return const SizedBox.shrink();
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SectionHeader(title, trailing: '${items.length}'),
        for (final h in items) ...[
          Builder(builder: (context) {
            final ch = h['challenge'] as Json;
            final color = status == 'completed' ? c.greenDeep : (status == 'active' ? c.text : c.red);
            return Surface(
              onTap: () => push(context, ChallengeDetailScreen(challengeId: ch['id'] as Object)),
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                IconTile(icon: categoryIcon(ch['category'] as String), size: 42, color: color, bg: status == 'completed' ? c.greenSoft : (status == 'expired' ? c.redSoft : c.soft)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(loc(ch, 'title', lang), style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(
                      status == 'completed' && h['completed_on'] != null
                          ? '${t('completed_on')} ${fmtDate(parseDate(h['completed_on'] as String))}'
                          : '${h['progress']} / ${h['target']} · ${t(ch['frequency'] as String)}',
                      style: TextStyle(fontSize: 12, color: c.text2),
                    ),
                  ]),
                ),
                if (status == 'completed') RewardChips(xp: (ch['xp_reward'] as num).toInt(), coins: 0),
              ]),
            );
          }),
          const SizedBox(height: 8),
        ],
      ]);
    }

    return Scaffold(
      appBar: BFAppBar(title: t('challenge_history')),
      body: hist.isEmpty
          ? EmptyState(icon: Lu.history, text: t('nothing_yet'))
          : ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 32), children: [
              section('active', t('active')),
              section('completed', t('completed')),
              section('expired', t('expired')),
            ]),
    );
  }
}
