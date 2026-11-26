import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/lu.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../providers.dart';
import '../widgets/common.dart';

/// Three intro slides, then the one-time profile setup (username, avatar, goal, reminders).
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});
  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingState();
}

class _OnboardingState extends ConsumerState<OnboardingScreen> {
  final _page = PageController();
  int _i = 0;
  bool _setup = false;

  final _name = TextEditingController();
  final _goal = TextEditingController();
  String _avatar = freeAvatars.first;
  String _time = '20:00';
  bool _daily = true;
  bool _nChallenges = true;
  bool _nEvents = true;
  bool _nAch = true;
  bool _saving = false;

  @override
  void dispose() {
    _page.dispose();
    _name.dispose();
    _goal.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_saving) return;
    setState(() => _saving = true);
    final store = ref.read(storeProvider);
    final n = ref.read(settingsProvider.notifier);
    final s = ref.read(settingsProvider);
    await n.update(s.copyWith(
      reminders: _daily,
      reminderTime: _time,
      notifChallenges: _nChallenges,
      notifEvents: _nEvents,
      notifAchievements: _nAch,
    ));
    await store.completeSetup(username: _name.text, avatar: _avatar, goal: _goal.text);
    if (mounted) refreshAll(ref);
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(trProvider);
    final c = BF.of(context);
    if (_setup) return _buildSetup(context, t, c);

    final slides = <(IconData, String, String)>[
      (Lu.target, t('onb1_title'), t('onb1_text')),
      (Lu.flame, t('onb2_title'), t('onb2_text')),
      (Lu.trophy, t('onb3_title'), t('onb3_text')),
    ];
    final last = _i == slides.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(onPressed: () => setState(() => _setup = true), child: Text(t('skip'))),
            ),
            Expanded(
              child: PageView(
                controller: _page,
                onPageChanged: (v) => setState(() => _i = v),
                children: [
                  for (final s in slides)
                    Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Container(
                        width: 160,
                        height: 160,
                        decoration: BoxDecoration(color: c.greenSoft, shape: BoxShape.circle),
                        child: Icon(s.$1, size: 76, color: c.greenDeep),
                      ),
                      const SizedBox(height: 40),
                      Text(s.$2, textAlign: TextAlign.center, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 14),
                      Text(s.$3, textAlign: TextAlign.center, style: TextStyle(fontSize: 16, height: 1.5, color: c.text2)),
                    ]),
                ],
              ),
            ),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var d = 0; d < slides.length; d++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: d == _i ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(color: d == _i ? c.green : c.border, borderRadius: BorderRadius.circular(4)),
                ),
            ]),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () {
                if (last) {
                  setState(() => _setup = true);
                } else {
                  _page.nextPage(duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
                }
              },
              child: Text(last ? t('get_started') : t('continue')),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _buildSetup(BuildContext context, Tr t, BF c) {
    final tzName = DateTime.now().timeZoneName;
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(24, 24, 24, 32), children: [
          Text(t('setup_title'), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(t('setup_sub'), style: TextStyle(color: c.text2, fontSize: 15)),
          const SizedBox(height: 24),
          Text(t('choose_username'), style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          TextField(controller: _name, maxLength: 30, textInputAction: TextInputAction.next, decoration: InputDecoration(hintText: t('username'), counterText: '')),
          const SizedBox(height: 20),
          Text(t('choose_avatar'), style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Wrap(spacing: 12, runSpacing: 12, children: [
            for (final a in freeAvatars)
              GestureDetector(
                onTap: () => setState(() => _avatar = a),
                child: Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: c.soft,
                    shape: BoxShape.circle,
                    border: Border.all(color: a == _avatar ? c.green : Colors.transparent, width: 3),
                  ),
                  child: ClipOval(
                    child: Image.asset(a, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(Icons.person, size: 28)),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 20),
          Text(t('primary_goal'), style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          TextField(controller: _goal, maxLength: 60, decoration: InputDecoration(hintText: t('goal_hint'), counterText: '')),
          const SizedBox(height: 20),
          Surface(
            filled: true,
            child: Column(children: [
              Row(children: [
                Icon(Lu.globe, size: 20, color: c.text2),
                const SizedBox(width: 10),
                Expanded(child: Text(t('timezone'), style: const TextStyle(fontWeight: FontWeight.w600))),
                Text(tzName, style: TextStyle(color: c.text2)),
              ]),
              const SizedBox(height: 4),
              Align(alignment: AlignmentDirectional.centerStart, child: Text(t('timezone_note'), style: TextStyle(color: c.text2, fontSize: 12))),
            ]),
          ),
          const SizedBox(height: 24),
          Text(t('notif_title'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(t('notif_sub'), style: TextStyle(color: c.text2)),
          const SizedBox(height: 8),
          SwitchListTile(contentPadding: EdgeInsets.zero, value: _daily, onChanged: (v) => setState(() => _daily = v), title: Text(t('notif_daily'))),
          ListTile(
            contentPadding: EdgeInsets.zero,
            enabled: _daily,
            title: Text(t('reminder_time')),
            trailing: Text(_time, style: const TextStyle(fontWeight: FontWeight.w700)),
            onTap: () async {
              final p = _time.split(':');
              final picked = await showTimePicker(context: context, initialTime: TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1])));
              if (picked != null) setState(() => _time = '${two(picked.hour)}:${two(picked.minute)}');
            },
          ),
          SwitchListTile(contentPadding: EdgeInsets.zero, value: _nChallenges, onChanged: (v) => setState(() => _nChallenges = v), title: Text(t('notif_challenges'))),
          SwitchListTile(contentPadding: EdgeInsets.zero, value: _nEvents, onChanged: (v) => setState(() => _nEvents = v), title: Text(t('notif_events'))),
          SwitchListTile(contentPadding: EdgeInsets.zero, value: _nAch, onChanged: (v) => setState(() => _nAch = v), title: Text(t('notif_achievements'))),
          const SizedBox(height: 6),
          Text(t('notif_note'), style: TextStyle(color: c.text2, fontSize: 12, height: 1.4)),
          const SizedBox(height: 24),
          FilledButton(onPressed: _saving ? null : _finish, child: Text(t('get_started'))),
        ]),
      ),
    );
  }
}
