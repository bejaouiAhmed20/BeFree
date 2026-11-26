import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/lu.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../providers.dart';
import '../widgets/common.dart';
import '../widgets/topbar.dart';
import '../widgets/visuals.dart';
import 'challenges.dart';
import 'daily.dart';
import 'misc.dart';
import 'settings_screen.dart';
import 'store_screen.dart';

// ============================================================================ profile overview
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(revProvider);
    final t = ref.watch(trProvider);
    final lang = ref.watch(langProvider);
    final c = BF.of(context);
    final store = ref.read(storeProvider);
    final prof = store.profile;
    final eq = store.equipped();
    final info = store.streakInfo();
    final (inLevel, need) = levelInfo(store.xp, store.level, store.levelBase);
    final earned = store.userAchievements().reversed.take(3).toList();
    final allAch = store.achievements();

    Widget stat(IconData icon, String value, String label) => Expanded(
          child: Surface(
            filled: true,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
            child: Column(children: [
              Icon(icon, size: 20, color: c.text2),
              const SizedBox(height: 6),
              Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              Text(label, style: TextStyle(fontSize: 11, color: c.text2), maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
        );

    Widget link(IconData icon, String label, Widget page, {bool last = false}) => Container(
          decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: c.border))),
          child: ListTile(
            leading: Icon(icon, size: 22),
            title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
            trailing: Icon(chevron(context), color: c.text2),
            onTap: () => push(context, page),
          ),
        );

    return Column(children: [
      TopBar(title: t('nav_profile')),
      Expanded(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 24), children: [
          ProfileCard(
            name: (prof['username'] ?? '').toString(),
            bio: (prof['bio'] ?? '').toString(),
            emoji: (prof['avatar'] ?? freeAvatars.first).toString(),
            bannerItem: eq['banner'],
            avatarItem: eq['avatar'],
            decoItem: eq['decoration'],
            animItem: eq['animation'],
            badges: store.equippedBadges(),
            rank: store.streakLevel(),
            lang: lang,
          ),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => push(context, const EditProfileScreen()),
                icon: const Icon(Lu.pencil, size: 18),
                label: Text(t('edit_profile'), maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => push(context, const SettingsScreen()),
                icon: const Icon(Lu.settings, size: 18),
                label: Text(t('settings'), maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
          ]),
          const SizedBox(height: 16),
          Surface(
            onTap: () => push(context, const LevelsScreen()),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text('${t('level')} ${store.level}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const Spacer(),
                Text('${fmt(inLevel)} / ${fmt(need)} XP', style: TextStyle(color: c.text2, fontSize: 13, fontWeight: FontWeight.w600)),
              ]),
              const SizedBox(height: 10),
              Bar(value: inLevel / need, height: 12),
            ]),
          ),
          const SizedBox(height: 12),
          // ---- Rank card ----
          Builder(builder: (context) {
            final rank = store.streakLevel();
            if (rank == null) return const SizedBox.shrink();
            final rankName = loc(rank, 'name', lang);
            final rankImgPath = rankImagePath(rank['name_en']?.toString());
            return Surface(
              filled: true,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(children: [
                Image.asset(rankImgPath, width: 56, height: 56, fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Icon(Icons.military_tech, size: 40)),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t('rank'), style: TextStyle(fontSize: 12, color: c.text2, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(rankName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFFD97706))),
                  Text('${info['current']} ${t('streak')}', style: TextStyle(fontSize: 12, color: c.text2)),
                ])),
              ]),
            );
          }),
          const SizedBox(height: 12),
          Row(children: [
            stat(Lu.coins, fmt(store.coins), t('coins')),
            const SizedBox(width: 10),
            stat(Lu.flame, '${info['current']}', t('streak')),
            const SizedBox(width: 10),
            stat(Lu.trophy, '${info['best']}', t('best_streak')),
          ]),
          SectionHeader(t('recent_achievements'), trailing: '${store.userAchievements().length}/${allAch.length}', onTrailing: () => push(context, const AchievementsScreen())),
          if (earned.isEmpty)
            Surface(filled: true, child: Text(t('no_achievements'), style: TextStyle(color: c.text2)))
          else
            for (final u in earned) ...[
              Builder(builder: (context) {
                final a = allAch.firstWhere((x) => x['id'] == u['achievement_id'], orElse: () => <String, dynamic>{});
                if (a.isEmpty) return const SizedBox.shrink();
                return Surface(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(children: [
                    IconTile(icon: luIcon(a['icon']?.toString()), color: c.greenDeep, bg: c.greenSoft, size: 42),
                    const SizedBox(width: 12),
                    Expanded(child: Text(loc(a, 'title', lang), style: const TextStyle(fontWeight: FontWeight.w700))),
                    RewardChips(xp: (a['xp_reward'] as num).toInt(), coins: 0),
                  ]),
                );
              }),
              const SizedBox(height: 8),
            ],
          const SizedBox(height: 10),
          Surface(
            padding: EdgeInsets.zero,
            child: Column(children: [
              link(Lu.palette, t('customize_profile'), const InventoryScreen(customize: true)),
              link(Lu.shoppingBag, t('inventory'), const InventoryScreen()),
              link(Lu.award, t('achievements'), const AchievementsScreen()),
              link(Lu.flame, t('streak_details'), const StreakScreen()),
              link(Lu.calendarDays, t('calendar'), const CalendarScreen()),
              link(Lu.chartNoAxesCombined, t('statistics'), const StatsScreen()),
              link(Lu.crown, t('levels'), const LevelsScreen()),
              link(Lu.history, t('challenge_history'), const ChallengeHistoryScreen()),
              link(Lu.zap, t('xp_history'), const XpHistoryScreen()),
              link(Lu.coins, t('coin_history'), const CoinHistoryScreen(), last: true),
            ]),
          ),
        ]),
      ),
    ]);
  }
}

// ============================================================================ edit profile
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});
  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileState();
}

class _EditProfileState extends ConsumerState<EditProfileScreen> {
  late final TextEditingController _name;
  late final TextEditingController _bio;
  late final TextEditingController _goal;
  late String _avatar;
  late final String _origAvatar;

  @override
  void initState() {
    super.initState();
    final p = ref.read(storeProvider).profile;
    _name = TextEditingController(text: (p['username'] ?? '').toString());
    _bio = TextEditingController(text: (p['bio'] ?? '').toString());
    _goal = TextEditingController(text: (p['primary_goal'] ?? '').toString());
    _avatar = (p['avatar'] ?? freeAvatars.first).toString();
    _origAvatar = _avatar;
  }

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    _goal.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final t = ref.read(trProvider);
    final store = ref.read(storeProvider);
    final eq = store.equipped();
    await store.updateProfile(username: _name.text, bio: _bio.text, goal: _goal.text, avatar: _avatar);
    // choosing a starter avatar replaces an equipped store avatar
    if (eq['avatar'] != null && _avatar != _origAvatar) {
      await store.unequipItem(eq['avatar']!['id'] as int);
    }
    if (!mounted) return;
    refreshAll(ref);
    snack(context, t('saved'));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(trProvider);
    final c = BF.of(context);
    return Scaffold(
      appBar: BFAppBar(title: t('edit_profile')),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
        Text(t('username'), style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        TextField(controller: _name, maxLength: 30, decoration: const InputDecoration(counterText: '')),
        const SizedBox(height: 16),
        Text(t('bio'), style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        TextField(controller: _bio, maxLength: 120, minLines: 2, maxLines: 3, decoration: InputDecoration(hintText: t('bio_hint'), counterText: '')),
        const SizedBox(height: 16),
        Text(t('primary_goal'), style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        TextField(controller: _goal, maxLength: 60, decoration: InputDecoration(hintText: t('goal_hint'), counterText: '')),
        const SizedBox(height: 16),
        Text(t('avatar'), style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Wrap(spacing: 12, runSpacing: 12, children: [
          for (final a in freeAvatars)
            GestureDetector(
              onTap: () => setState(() => _avatar = a),
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                    color: c.soft,
                    shape: BoxShape.circle,
                    border: Border.all(color: a == _avatar ? c.green : Colors.transparent, width: 3)),
                child: ClipOval(
                  child: Image.asset(a, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(Icons.person, size: 28)),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 28),
        FilledButton(onPressed: _save, child: Text(t('save'))),
      ]),
    );
  }
}

// ============================================================================ achievements
class AchievementsScreen extends ConsumerWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(revProvider);
    final t = ref.watch(trProvider);
    final lang = ref.watch(langProvider);
    final c = BF.of(context);
    final store = ref.read(storeProvider);
    final earned = store.userAchievements().map((e) => e['achievement_id']).toSet();
    final all = store.achievements();
    final sorted = [...all.where((a) => earned.contains(a['id'])), ...all.where((a) => !earned.contains(a['id']))];

    return Scaffold(
      appBar: BFAppBar(title: t('achievements')),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        itemCount: sorted.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          final a = sorted[i];
          final got = earned.contains(a['id']);
          final value = store.achievementValue(a['condition_type'] as String);
          final goal = a['condition_value'] as int;
          return Surface(
            child: Row(children: [
              IconTile(icon: got ? luIcon(a['icon']?.toString()) : Lu.lock, color: got ? c.greenDeep : c.text2, bg: got ? c.greenSoft : c.soft, size: 52),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(loc(a, 'title', lang), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  const SizedBox(height: 2),
                  Text(loc(a, 'description', lang), style: TextStyle(color: c.text2, fontSize: 13)),
                  if (!got) ...[
                    const SizedBox(height: 8),
                    Bar(value: value / goal, height: 6),
                    const SizedBox(height: 4),
                    Text('${value > goal ? goal : value} / $goal', style: TextStyle(color: c.text2, fontSize: 11)),
                  ],
                ]),
              ),
              if (got) Icon(Lu.circleCheck, color: c.greenDeep),
            ]),
          );
        },
      ),
    );
  }
}

// ============================================================================ levels
class LevelsScreen extends ConsumerWidget {
  const LevelsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(revProvider);
    final t = ref.watch(trProvider);
    final lang = ref.watch(langProvider);
    final c = BF.of(context);
    final store = ref.read(storeProvider);
    final best = store.streakInfo()['best'] as int;
    final levels = store.streakLevels();
    final cur = store.streakLevel();
    final next = levels.where((l) => (l['days'] as int) > best).toList();
    final (inLevel, need) = levelInfo(store.xp, store.level, store.levelBase);

    return Scaffold(
      appBar: BFAppBar(title: t('levels')),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 32), children: [
        Surface(
          filled: true,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t('streak_level'), style: TextStyle(color: c.text2, fontSize: 13)),
            const SizedBox(height: 4),
            Text(cur == null ? '-' : loc(cur, 'name', lang), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            if (next.isEmpty)
              Text(t('max_level_reached'), style: TextStyle(color: c.greenDeep, fontWeight: FontWeight.w700))
            else ...[
              Bar(value: best / (next.first['days'] as int), height: 12),
              const SizedBox(height: 8),
              Text('${t('next_milestone')}: ${loc(next.first, 'name', lang)} · $best / ${next.first['days']}', style: TextStyle(color: c.text2, fontSize: 13)),
            ],
          ]),
        ),
        const SizedBox(height: 12),
        Surface(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text('${t('your_level')} ${store.level}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              const Spacer(),
              Text('${fmt(inLevel)} / ${fmt(need)} XP', style: TextStyle(color: c.text2, fontSize: 13)),
            ]),
            const SizedBox(height: 8),
            Bar(value: inLevel / need),
          ]),
        ),
        const SizedBox(height: 8),
        for (final l in levels) ...[
          Builder(builder: (context) {
            final reached = (l['days'] as int) <= best;
            return Surface(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: reached ? c.green : c.soft),
                  child: reached ? const Icon(Lu.check, size: 20, color: Colors.white) : Text('${l['id']}', style: TextStyle(fontWeight: FontWeight.w800, color: c.text2)),
                ),
                const SizedBox(width: 14),
                Expanded(child: Text(loc(l, 'name', lang), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
                Text('${t('day_n')} ${l['days']}', style: TextStyle(color: reached ? c.greenDeep : c.text2, fontWeight: FontWeight.w700)),
                if (!reached) ...[const SizedBox(width: 8), Icon(Lu.lock, size: 16, color: c.text2)],
              ]),
            );
          }),
          const SizedBox(height: 8),
        ],
      ]),
    );
  }
}

// ============================================================================ statistics
class _Bars extends StatelessWidget {
  const _Bars({required this.values, required this.maxValue, required this.labels, this.suffix = ''});
  final List<int> values;
  final int maxValue;
  final List<String> labels;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    final c = BF.of(context);
    return SizedBox(
      height: 130,
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (var i = 0; i < values.length; i++)
          Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
              Text('${values[i]}$suffix', style: TextStyle(fontSize: 10, color: c.text2, fontWeight: FontWeight.w600)),
              const SizedBox(height: 3),
              Container(
                height: maxValue == 0 ? 4 : (4 + 70 * values[i] / maxValue),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(color: i == values.length - 1 ? c.green : c.green.withOpacity(.45), borderRadius: BorderRadius.circular(6)),
              ),
              const SizedBox(height: 4),
              Text(labels[i], maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10, color: c.text2)),
            ]),
          ),
      ]),
    );
  }
}

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(revProvider);
    final t = ref.watch(trProvider);
    final c = BF.of(context);
    final store = ref.read(storeProvider);
    final info = store.streakInfo();
    final month = store.monthStats(DateTime.now());
    final weekly = store.weeklySeries(8);
    final monthly = store.monthlySeries(6);
    final now = DateTime.now();
    final mLabels = <String>[for (var i = 5; i >= 0; i--) monthName(t, DateTime(now.year, now.month - i, 1).month).substring(0, 3)];
    final wLabels = <String>[for (var i = 7; i >= 0; i--) i == 0 ? t('this_week') : '-$i'];

    Widget tile(IconData icon, String value, String label) => Surface(
          filled: true,
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, size: 20, color: c.text2),
            const SizedBox(height: 8),
            Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            Text(label, style: TextStyle(color: c.text2, fontSize: 12)),
          ]),
        );

    return Scaffold(
      appBar: BFAppBar(title: t('statistics')),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 32), children: [
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.55,
          children: [
            tile(Lu.flame, '${info['current']}', t('current_streak')),
            tile(Lu.trophy, '${info['best']}', t('best_streak')),
            tile(Lu.circleCheck, '${info['success']}', t('total_success')),
            tile(Lu.x, '${info['fail']}', t('total_off')),
            tile(Lu.chartNoAxesCombined, month['rate'] == null ? '-' : '${month['rate']}%', t('monthly_rate')),
            tile(Lu.calendar, '${store.weeklyConsistency()}/7', t('weekly_consistency')),
            tile(Lu.target, '${store.completedChallengeCount}', t('total_challenges')),
            tile(Lu.zap, fmt(store.xp), t('total_xp')),
          ],
        ),
        SectionHeader(t('weekly_progress')),
        Surface(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t('last_8_weeks'), style: TextStyle(color: c.text2, fontSize: 12)),
          const SizedBox(height: 12),
          _Bars(values: weekly, maxValue: 7, labels: wLabels),
        ])),
        SectionHeader(t('monthly_progress')),
        Surface(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t('last_6_months'), style: TextStyle(color: c.text2, fontSize: 12)),
          const SizedBox(height: 12),
          _Bars(values: monthly, maxValue: 100, labels: mLabels, suffix: '%'),
        ])),
        const SizedBox(height: 16),
        OutlinedButton.icon(onPressed: () => push(context, const CalendarScreen()), icon: const Icon(Lu.calendarDays, size: 18), label: Text(t('calendar'))),
      ]),
    );
  }
}
