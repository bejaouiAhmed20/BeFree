import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/backend.dart';
import '../core/config.dart';
import '../core/lu.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../providers.dart';
import '../widgets/common.dart';
import '../widgets/visuals.dart';
import 'profile.dart';

Widget _group(BuildContext context, List<Widget> children) {
  final c = BF.of(context);
  return Surface(
    padding: EdgeInsets.zero,
    child: Column(children: [
      for (var i = 0; i < children.length; i++)
        Container(
          decoration: BoxDecoration(border: i == children.length - 1 ? null : Border(bottom: BorderSide(color: c.border))),
          child: children[i],
        ),
    ]),
  );
}

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _resetProgress(BuildContext context, WidgetRef ref) async {
    final t = ref.read(trProvider);
    final ok = await confirm(context, ref, title: t('reset_progress'), message: t('reset_progress_confirm'), yes: t('reset_progress'), danger: true);
    if (!ok || !context.mounted) return;
    try {
      await ref.read(storeProvider).resetProgress();
      refreshAll(ref);
      if (context.mounted) snack(context, t('reset_progress_done'));
    } catch (e) {
      if (context.mounted) snack(context, localizedError(t, e));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(revProvider);
    final t = ref.watch(trProvider);
    final lang = ref.watch(langProvider);
    final c = BF.of(context);
    final s = ref.watch(settingsProvider);
    final n = ref.read(settingsProvider.notifier);
    final store = ref.read(storeProvider);
    final rank = store.streakLevel();

    return Scaffold(
      appBar: BFAppBar(title: t('settings')),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 32), children: [
        SectionHeader(t('account')),
        _group(context, [
          ListTile(
            leading: const Icon(Lu.userRound),
            title: Row(children: [
              Flexible(
                child: Text(
                  (store.profile['username'] ?? '').toString(),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (rank != null) ...[
                const SizedBox(width: 8),
                RankBadge(rank: rank, lang: lang, iconSize: 22, fontSize: 12),
              ],
            ]),
            subtitle: Text(t('local_profile_note')),
            isThreeLine: true,
          ),
          ListTile(leading: const Icon(Lu.pencil), title: Text(t('edit_profile')), trailing: Icon(chevron(context)), onTap: () => push(context, const EditProfileScreen())),
          ListTile(
            leading: const Icon(Lu.rotateCcw, color: Color(0xFFD97706)),
            title: Text(t('reset_progress'), style: const TextStyle(color: Color(0xFFD97706), fontWeight: FontWeight.w600)),
            onTap: () => _resetProgress(context, ref),
          ),
        ]),
        SectionHeader(t('appearance')),
        Surface(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SegTabs(labels: [t('light'), t('dark')], index: s.dark ? 1 : 0, onChanged: (i) => n.update(s.copyWith(dark: i == 1))),
            const SizedBox(height: 14),
            Text(t('theme_color'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.text2)),
            const SizedBox(height: 10),
            Wrap(spacing: 12, runSpacing: 10, children: [
              for (final entry in themeAccents.entries)
                GestureDetector(
                  onTap: () => n.update(s.copyWith(themeColor: entry.key)),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: entry.value.swatch,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: s.themeColor == entry.key ? c.text : Colors.transparent,
                        width: 2.5,
                      ),
                    ),
                    child: s.themeColor == entry.key
                        ? const Icon(Lu.check, size: 18, color: Colors.white)
                        : null,
                  ),
                ),
            ]),
            const SizedBox(height: 6),
            SwitchListTile(contentPadding: EdgeInsets.zero, value: s.animations, onChanged: (v) => n.update(s.copyWith(animations: v)), title: Text(t('animations'))),
            SwitchListTile(contentPadding: EdgeInsets.zero, value: s.reducedMotion, onChanged: (v) => n.update(s.copyWith(reducedMotion: v)), title: Text(t('reduced_motion'))),
          ]),
        ),
        SectionHeader(t('language')),
        SegTabs(labels: const ['English', 'العربية'], index: s.lang == 'ar' ? 1 : 0, onChanged: (i) => n.update(s.copyWith(lang: i == 1 ? 'ar' : 'en'))),
        SectionHeader(t('notifications')),
        Surface(
          child: Column(children: [
            SwitchListTile(contentPadding: EdgeInsets.zero, value: s.reminders, onChanged: (v) => n.update(s.copyWith(reminders: v)), title: Text(t('daily_reminder'))),
            ListTile(
              contentPadding: EdgeInsets.zero,
              enabled: s.reminders,
              title: Text(t('reminder_time')),
              trailing: Text(s.reminderTime, style: const TextStyle(fontWeight: FontWeight.w800)),
              onTap: () async {
                final p = s.reminderTime.split(':');
                final picked = await showTimePicker(context: context, initialTime: TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1])));
                if (picked != null) n.update(s.copyWith(reminderTime: '${two(picked.hour)}:${two(picked.minute)}'));
              },
            ),
            SwitchListTile(contentPadding: EdgeInsets.zero, value: s.notifChallenges, onChanged: (v) => n.update(s.copyWith(notifChallenges: v)), title: Text(t('notif_challenges'))),
            SwitchListTile(contentPadding: EdgeInsets.zero, value: s.notifEvents, onChanged: (v) => n.update(s.copyWith(notifEvents: v)), title: Text(t('notif_events'))),
            SwitchListTile(contentPadding: EdgeInsets.zero, value: s.notifAchievements, onChanged: (v) => n.update(s.copyWith(notifAchievements: v)), title: Text(t('notif_achievements'))),
            Align(alignment: AlignmentDirectional.centerStart, child: Text(t('reminders_note'), style: TextStyle(color: c.text2, fontSize: 12))),
          ]),
        ),
        const SizedBox(height: 12),
        _group(context, [
          ListTile(leading: const Icon(Lu.lock), title: Text(t('privacy_security')), trailing: Icon(chevron(context)), onTap: () => push(context, const PrivacyScreen())),
          ListTile(leading: const Icon(Lu.circleHelp), title: Text(t('help_support')), trailing: Icon(chevron(context)), onTap: () => push(context, const HelpScreen())),
          ListTile(leading: const Icon(Lu.info), title: Text(t('about')), trailing: Icon(chevron(context)), onTap: () => push(context, const AboutScreen())),
        ]),
      ]),
    );
  }
}

// ============================================================================ privacy & security (data)
class PrivacyScreen extends ConsumerWidget {
  const PrivacyScreen({super.key});

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    final t = ref.read(trProvider);
    final text = ref.read(storeProvider).exportJson();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('export_data')),
        content: SizedBox(
          width: double.maxFinite,
          height: 340,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t('backup_hint'), style: Theme.of(ctx).textTheme.bodySmall),
            const SizedBox(height: 8),
            Expanded(child: SingleChildScrollView(child: SelectableText(text, style: const TextStyle(fontSize: 11, fontFamily: 'monospace')))),
          ]),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: text));
              if (ctx.mounted) snack(ctx, t('copied'));
            },
            child: Text(t('copy')),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('close'))),
        ],
      ),
    );
  }

  Future<void> _import(BuildContext context, WidgetRef ref) async {
    final t = ref.read(trProvider);
    final ctrl = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('import_backup')),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t('paste_backup'), style: Theme.of(ctx).textTheme.bodySmall),
            const SizedBox(height: 8),
            TextField(controller: ctrl, minLines: 4, maxLines: 8),
            TextButton.icon(
              icon: const Icon(Lu.copy, size: 18),
              label: Text(t('paste')),
              onPressed: () async {
                final d = await Clipboard.getData(Clipboard.kTextPlain);
                if (d?.text != null) ctrl.text = d!.text!;
              },
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('cancel'))),
          FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(100, 44)), onPressed: () => Navigator.pop(ctx, ctrl.text), child: Text(t('restore'))),
        ],
      ),
    );
    if (text == null || text.trim().isEmpty || !context.mounted) return;
    final ok = await confirm(context, ref, title: t('import_backup'), message: t('import_confirm'), yes: t('restore'), danger: true);
    if (!ok) return;
    try {
      await ref.read(storeProvider).importJson(text);
      ref.read(settingsProvider.notifier).reload();
      ref.read(tabProvider.notifier).state = 0;
      refreshAll(ref);
      if (context.mounted) snack(context, t('import_done'));
    } catch (e) {
      if (context.mounted) snack(context, localizedError(t, e));
    }
  }

  Future<void> _resetProgress(BuildContext context, WidgetRef ref) async {
    final t = ref.read(trProvider);
    final ok = await confirm(context, ref, title: t('reset_progress'), message: t('reset_progress_confirm'), yes: t('reset_progress'), danger: true);
    if (!ok || !context.mounted) return;
    try {
      await ref.read(storeProvider).resetProgress();
      refreshAll(ref);
      if (context.mounted) snack(context, t('reset_progress_done'));
    } catch (e) {
      if (context.mounted) snack(context, localizedError(t, e));
    }
  }

  Future<void> _wipe(BuildContext context, WidgetRef ref) async {
    final t = ref.read(trProvider);
    final ok = await confirm(context, ref, title: t('delete_all_data'), message: t('delete_all_confirm'), yes: t('delete'), danger: true);
    if (!ok || !context.mounted) return;
    final nav = Navigator.of(context);
    try {
      await ref.read(storeProvider).resetEverything();
      ref.read(settingsProvider.notifier).reload();
      ref.read(tabProvider.notifier).state = 0;
      refreshAll(ref);
      nav.popUntil((r) => r.isFirst); // the gate now shows the first-run screen
    } catch (e) {
      if (context.mounted) snack(context, localizedError(t, e));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(trProvider);
    final c = BF.of(context);
    final store = ref.read(storeProvider);
    return Scaffold(
      appBar: BFAppBar(title: t('privacy_security')),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 32), children: [
        Surface(
          filled: true,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Lu.shieldCheck),
              const SizedBox(width: 10),
              Expanded(child: Text(t('local_storage_note'))),
            ]),
            const SizedBox(height: 10),
            Text('${t('data_file')}:', style: TextStyle(color: c.text2, fontSize: 12)),
            SelectableText(store.path, style: const TextStyle(fontSize: 11)),
          ]),
        ),
        SectionHeader(t('data_export')),
        _group(context, [
          ListTile(leading: const Icon(Lu.upload), title: Text(t('export_data')), onTap: () => _export(context, ref)),
          ListTile(leading: const Icon(Lu.download), title: Text(t('import_backup')), onTap: () => _import(context, ref)),
          ListTile(
            leading: const Icon(Lu.rotateCcw, color: Color(0xFFD97706)),
            title: Text(t('reset_progress'), style: const TextStyle(color: Color(0xFFD97706), fontWeight: FontWeight.w600)),
            onTap: () => _resetProgress(context, ref),
          ),
          ListTile(
            leading: Icon(Lu.trash2, color: c.red),
            title: Text(t('delete_all_data'), style: TextStyle(color: c.red, fontWeight: FontWeight.w600)),
            onTap: () => _wipe(context, ref),
          ),
        ]),
        SectionHeader(t('privacy')),
        _group(context, [
          ListTile(leading: const Icon(Lu.fileText), title: Text(t('privacy_policy')), trailing: Icon(chevron(context)), onTap: () => push(context, _TextPage(title: t('privacy_policy'), body: t('privacy_text')))),
          ListTile(leading: const Icon(Lu.fileText), title: Text(t('terms')), trailing: Icon(chevron(context)), onTap: () => push(context, _TextPage(title: t('terms'), body: t('terms_text')))),
        ]),
      ]),
    );
  }
}

class _TextPage extends StatelessWidget {
  const _TextPage({required this.title, required this.body});
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: BFAppBar(title: title),
        body: ListView(padding: const EdgeInsets.all(20), children: [Text(body, style: const TextStyle(height: 1.6, fontSize: 15))]),
      );
}

// ============================================================================ help
class HelpScreen extends ConsumerWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(trProvider);
    final c = BF.of(context);
    return Scaffold(
      appBar: BFAppBar(title: t('help_support')),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 32), children: [
        SectionHeader(t('faq')),
        for (var i = 1; i <= 4; i++) ...[
          Surface(
            padding: EdgeInsets.zero,
            child: Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                title: Text(t('faq${i}_q'), style: const TextStyle(fontWeight: FontWeight.w700)),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [Text(t('faq${i}_a'), style: TextStyle(color: c.text2, height: 1.5))],
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (AppConfig.supportEmail.isNotEmpty) ...[
          SectionHeader(t('contact_support')),
          Surface(child: Row(children: [const Icon(Lu.bell), const SizedBox(width: 12), Expanded(child: SelectableText(AppConfig.supportEmail))])),
        ],
      ]),
    );
  }
}

// ============================================================================ about
class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(trProvider);
    final c = BF.of(context);
    return Scaffold(
      appBar: BFAppBar(title: t('about')),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 24, 20, 32), children: [
        Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Image.asset(
              'assets/logo/BeFree_icon.png',
              width: 84,
              height: 84,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(color: c.greenSoft, shape: BoxShape.circle),
                child: Icon(Lu.leaf, size: 42, color: c.greenDeep),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        const Center(child: Text('BeFree', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800))),
        Center(child: Text('${t('version')} 2.0.0', style: TextStyle(color: c.text2))),
        const SizedBox(height: 18),
        Text(t('about_text'), textAlign: TextAlign.center, style: const TextStyle(height: 1.6, fontSize: 15)),
        const SizedBox(height: 20),
        _group(context, [
          ListTile(leading: const Icon(Lu.fileText), title: Text(t('terms')), trailing: Icon(chevron(context)), onTap: () => push(context, _TextPage(title: t('terms'), body: t('terms_text')))),
          ListTile(leading: const Icon(Lu.shieldCheck), title: Text(t('privacy_policy')), trailing: Icon(chevron(context)), onTap: () => push(context, _TextPage(title: t('privacy_policy'), body: t('privacy_text')))),
        ]),
      ]),
    );
  }
}
