import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/store.dart';

class Settings {
  const Settings({
    this.dark = false,
    this.themeColor = 'green',
    this.lang = 'en',
    this.animations = true,
    this.reducedMotion = false,
    this.reminders = false,
    this.reminderTime = '20:00',
    this.notifChallenges = true,
    this.notifEvents = true,
    this.notifAchievements = true,
  });

  final bool dark;
  final String themeColor;
  final String lang;
  final bool animations;
  final bool reducedMotion;
  final bool reminders;
  final String reminderTime;
  final bool notifChallenges;
  final bool notifEvents;
  final bool notifAchievements;

  Settings copyWith({
    bool? dark,
    String? themeColor,
    String? lang,
    bool? animations,
    bool? reducedMotion,
    bool? reminders,
    String? reminderTime,
    bool? notifChallenges,
    bool? notifEvents,
    bool? notifAchievements,
  }) =>
      Settings(
        dark: dark ?? this.dark,
        themeColor: themeColor ?? this.themeColor,
        lang: lang ?? this.lang,
        animations: animations ?? this.animations,
        reducedMotion: reducedMotion ?? this.reducedMotion,
        reminders: reminders ?? this.reminders,
        reminderTime: reminderTime ?? this.reminderTime,
        notifChallenges: notifChallenges ?? this.notifChallenges,
        notifEvents: notifEvents ?? this.notifEvents,
        notifAchievements: notifAchievements ?? this.notifAchievements,
      );

  bool get animate => animations && !reducedMotion;

  Map<String, dynamic> toRow() => <String, dynamic>{
        'dark': dark,
        'theme_color': themeColor,
        'language': lang,
        'animations': animations,
        'reduced_motion': reducedMotion,
        'reminders_enabled': reminders,
        'reminder_time': reminderTime,
        'notif_challenges': notifChallenges,
        'notif_events': notifEvents,
        'notif_achievements': notifAchievements,
      };

  static bool _b(Object? v, bool d) => v is bool ? v : d;

  static Settings fromRow(Map<String, dynamic> r) {
    const d = Settings();
    final lang = r['language'];
    final color = r['theme_color'];
    return Settings(
      dark: _b(r['dark'], d.dark),
      themeColor: color is String && color.isNotEmpty ? color : d.themeColor,
      lang: (lang == 'ar' || lang == 'en') ? lang as String : d.lang,
      animations: _b(r['animations'], d.animations),
      reducedMotion: _b(r['reduced_motion'], d.reducedMotion),
      reminders: _b(r['reminders_enabled'], d.reminders),
      reminderTime: r['reminder_time'] is String ? r['reminder_time'] as String : d.reminderTime,
      notifChallenges: _b(r['notif_challenges'], d.notifChallenges),
      notifEvents: _b(r['notif_events'], d.notifEvents),
      notifAchievements: _b(r['notif_achievements'], d.notifAchievements),
    );
  }
}

/// Preferences live in the same local JSON file as the rest of the user's data.
class SettingsNotifier extends StateNotifier<Settings> {
  SettingsNotifier(this._store) : super(Settings.fromRow(_store.prefs));
  final AppStore _store;

  Future<void> update(Settings s) async {
    state = s;
    await _store.setPrefs(s.toRow());
  }

  /// Call after a backup was restored or all data was erased.
  void reload() => state = Settings.fromRow(_store.prefs);
}
