import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';

import '../core/util.dart';

/// Thrown by store actions. [key] is a translation key shown to the user.
class AppError implements Exception {
  const AppError(this.key);
  final String key;
  @override
  String toString() => 'AppError($key)';
}

const _dataVersion = 2;

const _mapKeys = <String>['profile', 'prefs', 'equipped'];
const _listKeys = <String>[
  'days',
  'custom_challenges',
  'challenge_progress',
  'event_participation',
  'user_achievements',
  'xp_transactions',
  'coin_transactions',
  'inventory',
  'equipped_badges',
  'notifications',
];

/// Period key of a challenge: the date (daily), the Monday of the week (weekly) or YYYY-MM (monthly).
String periodKey(String freq, DateTime d) {
  if (freq == 'weekly') return dateStr(addDays(d, -(d.weekday - 1)));
  if (freq == 'monthly') return '${d.year.toString().padLeft(4, '0')}-${two(d.month)}';
  return dateStr(d);
}

/// All user data lives in ONE JSON file inside the app's private documents folder.
/// Nothing is ever sent over the network.
///
/// Safety measures:
///  * every change is written to `befree_data.json.tmp` first, then renamed over the real file,
///    so a crash in the middle of a write cannot corrupt the data;
///  * the previous version is kept as `befree_data.json.bak`;
///  * an unreadable file is preserved as `befree_data.json.corrupt` instead of being overwritten.
class AppStore {
  AppStore._(this._file, this._catalog, this._d);

  final File _file;
  final Json _catalog;
  Json _d;
  Future<void> _saveChain = Future<void>.value();
  final math.Random _rng = math.Random();
  final List<Json> _unlocked = <Json>[];

  // ------------------------------------------------------------------ open / save
  static Future<AppStore> open() async {
    final catalog = Json.from(jsonDecode(await rootBundle.loadString('assets/catalog.json')) as Map);
    try {
      final chRaw = await rootBundle.loadString('lib/data/Challenges.json');
      final chList = _parseChallengesJson(chRaw);
      if (chList.isNotEmpty) catalog['challenges'] = chList;
    } catch (_) {}
    try {
      final evRaw = await rootBundle.loadString('lib/data/Events.json');
      final evList = _parseEventsJson(evRaw);
      if (evList.isNotEmpty) catalog['events'] = evList;
    } catch (_) {}
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}${Platform.pathSeparator}befree_data.json');

    Json? data;
    for (final f in <File>[file, File('${file.path}.bak')]) {
      if (!await f.exists()) continue;
      try {
        final parsed = jsonDecode(await f.readAsString());
        if (_looksValid(parsed)) {
          data = Json.from(parsed as Map);
          break;
        }
      } catch (_) {}
      if (f.path == file.path) {
        try {
          await f.copy('${file.path}.corrupt');
        } catch (_) {}
      }
    }

    final fresh = data == null;
    final store = AppStore._(file, catalog, data ?? _fresh(catalog));
    store._normalize();
    if (fresh) await store.save();
    return store;
  }

  static List<Json> _parseChallengesJson(String raw) {
    final root = jsonDecode(raw);
    if (root is! Map || root['categories'] is! List) return const <Json>[];
    final out = <Json>[];
    for (final cat in root['categories'] as List) {
      if (cat is! Map) continue;
      final catId = (cat['id'] ?? 'physical').toString();
      final byFreq = cat['challenges'];
      if (byFreq is! Map) continue;
      for (final freq in const ['daily', 'weekly', 'monthly']) {
        final list = byFreq[freq];
        if (list is! List) continue;
        for (final item in list) {
          if (item is! Map) continue;
          final title = (item['title_en'] ?? item['title'] ?? '').toString();
          final desc = (item['description_en'] ?? item['description'] ?? '').toString();
          final unit = (item['unit_en'] ?? item['unit'] ?? '').toString();
          out.add(<String, dynamic>{
            'id': item['id'],
            'category': catId,
            'frequency': freq,
            'difficulty': (item['difficulty'] ?? 'easy').toString(),
            'target': (item['target'] is num ? (item['target'] as num).toInt() : 1),
            'unit_en': unit,
            'unit_ar': (item['unit_ar'] ?? unit).toString(),
            'title_en': title,
            'title_ar': (item['title_ar'] ?? title).toString(),
            'description_en': desc,
            'description_ar': (item['description_ar'] ?? desc).toString(),
            'xp_reward': item['xp_reward'] is num
                ? (item['xp_reward'] as num).toInt()
                : (item['xp'] is num ? (item['xp'] as num).toInt() : 10),
            'coin_reward': item['coin_reward'] is num
                ? (item['coin_reward'] as num).toInt()
                : (item['coins'] is num ? (item['coins'] as num).toInt() : 3),
            'is_active': item['is_active'] != false,
          });
        }
      }
    }
    return out;
  }

  static List<Json> _parseEventsJson(String raw) {
    final root = jsonDecode(raw);
    if (root is! Map || root['events'] is! List) return const <Json>[];
    const iconByCat = <String, String>{
      'discipline': 'shield',
      'habits': 'sprout',
      'mindfulness': 'brain',
      'physical': 'dumbbell',
      'community': 'users',
      'soul': 'heart',
    };
    const colorByCat = <String, String>{
      'discipline': '#22C55E',
      'habits': '#16A34A',
      'mindfulness': '#0EA5E9',
      'physical': '#F59E0B',
      'community': '#8B5CF6',
      'soul': '#EC4899',
    };
    final events = root['events'] as List;
    final out = <Json>[];
    for (var i = 0; i < events.length; i++) {
      final item = events[i];
      if (item is! Map) continue;
      final duration = item['duration_days'] is num ? (item['duration_days'] as num).toInt() : 7;
      var requiredDays = duration;
      if (item['required_days'] is num) {
        requiredDays = (item['required_days'] as num).toInt();
      } else if (item['requirements'] is List && (item['requirements'] as List).isNotEmpty) {
        final firstReq = (item['requirements'] as List).first;
        if (firstReq is Map && firstReq['target'] is num) {
          requiredDays = (firstReq['target'] as num).toInt();
        }
      }
      final rewards = item['rewards'] is Map ? item['rewards'] as Map : const <String, dynamic>{};
      final cat = (item['category'] ?? '').toString();
      final title = (item['title_en'] ?? item['title'] ?? '').toString();
      final desc = (item['description_en'] ?? item['description'] ?? '').toString();
      out.add(<String, dynamic>{
        'id': item['id'],
        'title_en': title,
        'title_ar': (item['title_ar'] ?? title).toString(),
        'description_en': desc,
        'description_ar': (item['description_ar'] ?? desc).toString(),
        'duration_days': duration,
        'required_days': requiredDays,
        'start_rule': (item['start_rule'] ?? 'anytime').toString(),
        'featured': item['featured'] ?? (i < 2),
        'xp_reward': item['xp_reward'] is num
            ? (item['xp_reward'] as num).toInt()
            : (rewards['xp'] is num ? (rewards['xp'] as num).toInt() : 0),
        'coin_reward': item['coin_reward'] is num
            ? (item['coin_reward'] as num).toInt()
            : (rewards['coins'] is num ? (rewards['coins'] as num).toInt() : 0),
        'reward_item_id': item['reward_item_id'],
        'icon': (item['icon'] ?? iconByCat[cat] ?? 'calendar-days').toString(),
        'color': (item['color'] ?? colorByCat[cat] ?? '#22C55E').toString(),
      });
    }
    return out;
  }

  /// Writes the current state to disk. Calls are queued so writes never overlap.
  Future<void> save() {
    final text = jsonEncode(_d);
    _saveChain = _saveChain.then((_) async {
      final tmp = File('${_file.path}.tmp');
      await tmp.writeAsString(text, flush: true);
      if (await _file.exists()) {
        await _file.copy('${_file.path}.bak');
      }
      await tmp.rename(_file.path);
    }).catchError((Object _) {});
    return _saveChain;
  }

  String get path => _file.path;

  // ------------------------------------------------------------------ fresh data / validation
  static String _now() => DateTime.now().toUtc().toIso8601String();

  static Json _fresh(Json catalog) {
    final settings = catalog['app_settings'] as Json;
    final startCoins = settings['start_coins'] is num ? (settings['start_coins'] as num).toInt() : 0;
    final Json d = <String, dynamic>{
      'version': _dataVersion,
      'profile': <String, dynamic>{
        'username': '',
        'bio': '',
        'avatar': freeAvatars.first,
        'primary_goal': '',
        'xp': 0,
        'level': 1,
        'coins': startCoins,
        'onboarded': false,
        'created_at': _now(),
      },
      'prefs': <String, dynamic>{
        'dark': false,
        'language': 'en',
        'animations': true,
        'reduced_motion': false,
        'reminders_enabled': false,
        'reminder_time': '20:00',
        'notif_challenges': true,
        'notif_events': true,
        'notif_achievements': true,
      },
      'equipped': <String, dynamic>{},
      'days': <Json>[],
      'custom_challenges': <Json>[],
      'challenge_progress': <Json>[],
      'event_participation': <Json>[],
      'user_achievements': <Json>[],
      'xp_transactions': <Json>[],
      'coin_transactions': <Json>[],
      'inventory': <Json>[],
      'equipped_badges': <dynamic>[],
      'notifications': <Json>[],
    };
    return d;
  }

  /// Rejects files that would crash the app (wrong shapes), e.g. a broken or foreign backup.
  static bool _looksValid(Object? p) {
    if (p is! Map || p['profile'] is! Map) return false;
    final profile = p['profile'] as Map;
    for (final k in const ['xp', 'level', 'coins']) {
      if (profile[k] is! num) return false;
    }
    for (final k in _mapKeys) {
      if (p.containsKey(k) && p[k] is! Map) return false;
    }
    for (final k in _listKeys) {
      if (!p.containsKey(k)) continue;
      final v = p[k];
      if (v is! List) return false;
      if (k == 'equipped_badges') {
        if (v.any((e) => e is! num)) return false;
      } else if (v.any((e) => e is! Map)) {
        return false;
      }
    }
    return true;
  }

  /// Fills in anything missing (older files / partial backups), converts the older
  /// check-in list into day records and coerces number types.
  void _normalize() {
    final f = _fresh(_catalog);
    for (final e in f.entries) {
      _d.putIfAbsent(e.key, () => e.value);
    }
    for (final k in _mapKeys) {
      final cur = Json.from(_d[k] as Map);
      for (final e in (f[k] as Json).entries) {
        cur.putIfAbsent(e.key, () => e.value);
      }
      _d[k] = cur;
    }
    final p = _d['profile'] as Json;
    for (final k in const ['xp', 'level', 'coins']) {
      p[k] = (p[k] as num).toInt();
    }
    if ((p['level'] as int) < 1) p['level'] = 1;
    if ((p['xp'] as int) < 0) p['xp'] = 0;
    if ((p['coins'] as int) < 0) p['coins'] = 0;

    // migrate the older plain list of check-in dates
    final old = _d['checkins'];
    if (old is List) {
      final have = _rows('days').map((e) => e['date']).toSet();
      for (final x in old) {
        if (x is String && !have.contains(x)) {
          _rows('days').add(<String, dynamic>{'date': x, 'status': 'success', 'note': '', 'mood': null, 'at': _now()});
        }
      }
      _d.remove('checkins');
    }
    _d['version'] = _dataVersion;
  }

  // ------------------------------------------------------------------ small helpers
  List<Json> _rows(String key) => (_d[key] as List).cast<Json>();
  List<Json> _cat(String key) => (_catalog[key] as List).cast<Json>();
  Json get _profile => _d['profile'] as Json;

  Json? _first(Iterable<Json> rows, bool Function(Json) test) {
    for (final r in rows) {
      if (test(r)) return r;
    }
    return null;
  }

  int _setting(String key, int def) {
    final v = (_catalog['app_settings'] as Json)[key];
    return v is num ? v.toInt() : def;
  }

  String _id() => '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-${_rng.nextInt(1 << 30).toRadixString(36)}';

  static String _localDay(String iso) => dateStr(DateTime.parse(iso).toLocal());

  /// Local calendar date, e.g. 2026-11-23. Daily things reset at local midnight.
  String today() => dateStr(DateTime.now());
  DateTime get _today {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  // ------------------------------------------------------------------ read: profile / prefs
  Json get profile => Json.from(_profile);
  int get level => _profile['level'] as int;
  int get xp => _profile['xp'] as int;
  int get coins => _profile['coins'] as int;
  int get levelBase => math.max(_setting('level_base', 100), 1);
  Json get prefs => Json.from(_d['prefs'] as Json);
  bool get onboarded => _profile['onboarded'] == true;
  Json get appSettings => Json.from(_catalog['app_settings'] as Json);

  // ------------------------------------------------------------------ read: days / streak / stats
  Json? day(String date) {
    final r = _first(_rows('days'), (e) => e['date'] == date);
    return r == null ? null : Json.from(r);
  }

  Json? get todayRecord => day(today());
  bool get checkedInToday => todayRecord != null;

  Map<String, Json> daysMap() => <String, Json>{for (final e in _rows('days')) e['date'] as String: e};

  /// Streak numbers computed from the real day records.
  Json streakInfo() {
    final m = daysMap();
    final success = m.entries.where((e) => e.value['status'] == 'success').map((e) => e.key).toList()..sort();
    final failCount = m.values.where((e) => e['status'] == 'fail').length;

    // runs of consecutive successful days
    final runs = <Json>[];
    String? runStart;
    String? prev;
    for (final s in success) {
      if (prev != null && daysBetween(parseDate(prev), parseDate(s)) == 1) {
        prev = s;
      } else {
        if (runStart != null) {
          runs.add(<String, dynamic>{'start': runStart, 'end': prev, 'length': daysBetween(parseDate(runStart), parseDate(prev!)) + 1});
        }
        runStart = s;
        prev = s;
      }
    }
    if (runStart != null) {
      runs.add(<String, dynamic>{'start': runStart, 'end': prev, 'length': daysBetween(parseDate(runStart), parseDate(prev!)) + 1});
    }
    var best = 0;
    for (final r in runs) {
      best = math.max(best, r['length'] as int);
    }

    // current streak: ends today (if logged) or yesterday (if today is not logged yet)
    var current = 0;
    final t = _today;
    final todayStatus = m[dateStr(t)]?['status'];
    if (todayStatus != 'fail') {
      var cursor = todayStatus == 'success' ? t : addDays(t, -1);
      while (m[dateStr(cursor)]?['status'] == 'success') {
        current++;
        cursor = addDays(cursor, -1);
      }
    }
    return <String, dynamic>{
      'current': current,
      'best': math.max(best, current),
      'success': success.length,
      'fail': failCount,
      'runs': runs.reversed.toList(),
    };
  }

  /// success / fail counts and completion rate (percent, or null) for a month.
  Json monthStats(DateTime month) {
    var s = 0;
    var f = 0;
    for (final e in _rows('days')) {
      final d = parseDate(e['date'] as String);
      if (d.year == month.year && d.month == month.month) {
        if (e['status'] == 'success') s++;
        if (e['status'] == 'fail') f++;
      }
    }
    return <String, dynamic>{'success': s, 'fail': f, 'rate': (s + f) == 0 ? null : (s * 100 / (s + f)).round()};
  }

  /// Successful days among the last 7 days (today included).
  int weeklyConsistency() {
    final m = daysMap();
    var n = 0;
    for (var i = 0; i < 7; i++) {
      if (m[dateStr(addDays(_today, -i))]?['status'] == 'success') n++;
    }
    return n;
  }

  /// Successful days per week for the last [weeks] weeks (oldest first, Monday based).
  List<int> weeklySeries([int weeks = 8]) {
    final m = daysMap();
    final monday = addDays(_today, -(_today.weekday - 1));
    final out = <int>[];
    for (var w = weeks - 1; w >= 0; w--) {
      final start = addDays(monday, -7 * w);
      var n = 0;
      for (var i = 0; i < 7; i++) {
        if (m[dateStr(addDays(start, i))]?['status'] == 'success') n++;
      }
      out.add(n);
    }
    return out;
  }

  /// Completion rate (0-100, or 0 when nothing logged) per month for the last [months] months.
  List<int> monthlySeries([int months = 6]) {
    final out = <int>[];
    for (var i = months - 1; i >= 0; i--) {
      final d = DateTime(_today.year, _today.month - i, 1);
      out.add((monthStats(d)['rate'] as int?) ?? 0);
    }
    return out;
  }

  // ------------------------------------------------------------------ read: streak levels
  List<Json> streakLevels() => _cat('streak_levels').map((e) => Json.from(e)).toList();

  /// Level reached with the best streak (null before the first successful day).
  Json? streakLevel() {
    final best = streakInfo()['best'] as int;
    Json? out;
    for (final l in _cat('streak_levels')) {
      if ((l['days'] as int) <= best) out = Json.from(l);
    }
    return out;
  }

  /// First level milestone that is further away than the current streak.
  Json? nextMilestone() {
    final cur = streakInfo()['current'] as int;
    for (final l in _cat('streak_levels')) {
      if ((l['days'] as int) > cur) return Json.from(l);
    }
    return null;
  }

  // ------------------------------------------------------------------ read: challenges
  Json _normalizeCustom(Json c) => <String, dynamic>{
        'id': c['id'],
        'custom': true,
        'category': c['category'],
        'frequency': c['frequency'],
        'difficulty': 'easy',
        'target': c['target'],
        'unit_en': '',
        'unit_ar': '',
        'title_en': c['title'],
        'title_ar': c['title'],
        'description_en': c['description'] ?? '',
        'description_ar': c['description'] ?? '',
        'xp_reward': c['frequency'] == 'monthly' ? 100 : (c['frequency'] == 'weekly' ? 40 : 8),
        'coin_reward': c['frequency'] == 'monthly' ? 40 : (c['frequency'] == 'weekly' ? 15 : 3),
        'start': c['start'],
        'end': c['end'],
        'reminder': c['reminder'],
      };

  List<Json> _allChallenges() {
    final out = <Json>[];
    for (final c in _cat('challenges')) {
      if (c['is_active'] == true) out.add(Json.from(c));
    }
    for (final c in _rows('custom_challenges')) {
      out.add(_normalizeCustom(c));
    }
    return out;
  }

  Json? challenge(Object id) {
    for (final c in _allChallenges()) {
      if (c['id'] == id) return c;
    }
    return null;
  }

  bool _inWindow(Json c) {
    if (c['custom'] != true) return true;
    final t = today();
    final s = c['start'];
    final e = c['end'];
    if (s is String && s.isNotEmpty && t.compareTo(s) < 0) return false;
    if (e is String && e.isNotEmpty && t.compareTo(e) > 0) return false;
    return true;
  }

  /// Today's daily quests: one catalog challenge per category (rotating each day) plus custom ones.
  List<Json> dailyQuests() {
    final all = _allChallenges().where((c) => c['frequency'] == 'daily' && c['custom'] != true).toList();
    final doy = daysBetween(DateTime(_today.year, 1, 1), _today);
    final out = <Json>[];
    for (final cat in categories) {
      final pool = all.where((c) => c['category'] == cat).toList();
      if (pool.isEmpty) continue;
      out.add(pool[doy % pool.length]);
    }
    for (final c in _allChallenges()) {
      if (c['custom'] == true && c['frequency'] == 'daily' && _inWindow(c)) out.add(c);
    }
    return out;
  }

  List<Json> challengesFor(String freq) {
    if (freq == 'daily') return dailyQuests();
    return _allChallenges().where((c) => c['frequency'] == freq && _inWindow(c)).toList();
  }

  Json? _record(Object cid, String period) =>
      _first(_rows('challenge_progress'), (r) => r['cid'] == cid && r['period'] == period);

  /// Progress of a challenge in its current period.
  Json challengeState(Json ch) {
    final period = periodKey(ch['frequency'] as String, _today);
    final r = _record(ch['id'] as Object, period);
    final target = (ch['target'] as num).toInt();
    final progress = r == null ? 0 : (r['progress'] as num).toInt();
    return <String, dynamic>{
      'period': period,
      'progress': math.min(progress, target),
      'target': target,
      'done': r != null && r['done'] == true,
      'logged_today': r != null && r['last_day'] == today(),
    };
  }

  /// Share of today's daily quests that are done (for the Home screen).
  Json dailyOverview() {
    final q = dailyQuests();
    var done = 0;
    final byCat = <String, bool>{};
    for (final c in q) {
      final d = challengeState(c)['done'] == true;
      if (d) done++;
      byCat[c['category'] as String] = (byCat[c['category'] as String] ?? true) && d;
    }
    return <String, dynamic>{'done': done, 'total': q.length, 'byCategory': byCat};
  }

  /// All challenge records with their challenge: 'completed', 'active' or 'expired'.
  List<Json> challengeHistory() {
    final out = <Json>[];
    final recs = _rows('challenge_progress').toList()
      ..sort((a, b) => ((b['updated_at'] ?? '') as String).compareTo((a['updated_at'] ?? '') as String));
    for (final r in recs) {
      final ch = challenge(r['cid'] as Object);
      if (ch == null) continue;
      final cur = periodKey(ch['frequency'] as String, _today);
      final status = r['done'] == true ? 'completed' : (r['period'] == cur ? 'active' : 'expired');
      out.add(<String, dynamic>{
        'challenge': ch,
        'status': status,
        'progress': math.min((r['progress'] as num).toInt(), (ch['target'] as num).toInt()),
        'target': ch['target'],
        'completed_on': r['completed_on'],
        'period': r['period'],
      });
    }
    return out;
  }

  List<Json> customChallenges() => _rows('custom_challenges').map(_normalizeCustom).toList();

  int get completedChallengeCount => _rows('challenge_progress').where((r) => r['done'] == true).length;

  /// Challenges completed on a given date.
  List<Json> challengesCompletedOn(String date) {
    final out = <Json>[];
    for (final r in _rows('challenge_progress')) {
      if (r['done'] == true && r['completed_on'] == date) {
        final c = challenge(r['cid'] as Object);
        if (c != null) out.add(c);
      }
    }
    return out;
  }

  // ------------------------------------------------------------------ read: events
  List<Json> events() => _cat('events').map((e) => Json.from(e)).toList();

  Json? event(Object id) {
    final e = _first(_cat('events'), (e) => e['id'] == id);
    return e == null ? null : Json.from(e);
  }

  DateTime eventStartFor(Json ev) {
    final t = _today;
    switch (ev['start_rule']) {
      case 'next_monday':
        return t.weekday == DateTime.monday ? t : addDays(t, 8 - t.weekday);
      case 'next_month':
        return t.day == 1 ? t : DateTime(t.year, t.month + 1, 1);
      default:
        return t;
    }
  }

  Json? _latestPart(Object eventId) {
    Json? out;
    for (final p in _rows('event_participation')) {
      if (p['event_id'] == eventId) out = p;
    }
    return out;
  }

  /// Participation of the user in an event with live progress and status
  /// (upcoming / active / completed / ended), or null when never joined.
  Json? participation(Object eventId) {
    final p = _latestPart(eventId);
    final ev = event(eventId);
    if (p == null || ev == null) return null;
    final start = parseDate(p['start'] as String);
    final end = parseDate(p['end'] as String);
    final m = daysMap();
    var progress = 0;
    for (var d = start; !d.isAfter(end) && !d.isAfter(_today); d = addDays(d, 1)) {
      if (m[dateStr(d)]?['status'] == 'success') progress++;
    }
    final required = (ev['required_days'] as num).toInt();
    String status;
    if (progress >= required) {
      status = 'completed';
    } else if (_today.isBefore(start)) {
      status = 'upcoming';
    } else if (_today.isAfter(end)) {
      status = 'ended';
    } else {
      status = 'active';
    }
    return <String, dynamic>{
      'event': ev,
      'start': p['start'],
      'end': p['end'],
      'progress': math.min(progress, required),
      'required': required,
      'status': status,
      'claimed': p['claimed'] == true,
      'days_left': math.max(daysBetween(_today, end) + 1, 0),
      'starts_in': math.max(daysBetween(_today, start), 0),
    };
  }

  /// Events the user is currently in (upcoming, active, or completed but not claimed yet).
  List<Json> activeParticipations() {
    final out = <Json>[];
    for (final ev in _cat('events')) {
      final p = participation(ev['id'] as Object);
      if (p == null) continue;
      final s = p['status'];
      if (s == 'upcoming' || s == 'active' || (s == 'completed' && p['claimed'] != true)) out.add(p);
    }
    return out;
  }

  /// Finished events: claimed, or ended without completing.
  List<Json> eventHistory() {
    final out = <Json>[];
    for (final row in _rows('event_participation').reversed) {
      final id = row['event_id'] as Object;
      final ev = event(id);
      if (ev == null) continue;
      final start = parseDate(row['start'] as String);
      final end = parseDate(row['end'] as String);
      final m = daysMap();
      var progress = 0;
      for (var d = start; !d.isAfter(end) && !d.isAfter(_today); d = addDays(d, 1)) {
        if (m[dateStr(d)]?['status'] == 'success') progress++;
      }
      final required = (ev['required_days'] as num).toInt();
      final claimed = row['claimed'] == true;
      final ended = _today.isAfter(end);
      if (claimed || ended) {
        out.add(<String, dynamic>{
          'event': ev,
          'start': row['start'],
          'end': row['end'],
          'progress': math.min(progress, required),
          'required': required,
          'completed': progress >= required,
          'claimed': claimed,
        });
      }
    }
    return out;
  }

  int get completedEventCount => _rows('event_participation').where((p) => p['claimed'] == true).length;

  // ------------------------------------------------------------------ read: store / inventory
  List<Json> shopItems() {
    final list = _cat('cosmetic_items').where((i) => i['is_available'] == true).map((e) => Json.from(e)).toList();
    list.sort((a, b) {
      final c = (a['price'] as int).compareTo(b['price'] as int);
      return c != 0 ? c : (a['id'] as int).compareTo(b['id'] as int);
    });
    return list;
  }

  Json? item(int id) {
    final i = _first(_cat('cosmetic_items'), (i) => i['id'] == id);
    return i == null ? null : Json.from(i);
  }

  Set<int> ownedIds() => _rows('inventory').map((i) => i['item_id'] as int).toSet();

  List<Json> inventory() {
    final owned = ownedIds();
    return _cat('cosmetic_items').where((i) => owned.contains(i['id'])).map((e) => Json.from(e)).toList();
  }

  /// Equipped single-slot items by category (avatar, banner, decoration, animation).
  Map<String, Json> equipped() {
    final out = <String, Json>{};
    final eq = _d['equipped'] as Json;
    for (final e in eq.entries) {
      final it = item((e.value as num).toInt());
      if (it != null) out[e.key] = it;
    }
    return out;
  }

  List<Json> equippedBadges() {
    final out = <Json>[];
    for (final id in (_d['equipped_badges'] as List)) {
      final it = item((id as num).toInt());
      if (it != null) out.add(it);
    }
    return out;
  }

  // ------------------------------------------------------------------ read: achievements, history, notifications
  List<Json> achievements() => _cat('achievements').map((e) => Json.from(e)).toList();
  List<Json> userAchievements() => _rows('user_achievements').map((e) => Json.from(e)).toList();

  List<Json> achievementsOn(String date) {
    final out = <Json>[];
    for (final u in _rows('user_achievements')) {
      if (_localDay(u['earned_at'] as String) == date) {
        final a = _first(_cat('achievements'), (a) => a['id'] == u['achievement_id']);
        if (a != null) out.add(Json.from(a));
      }
    }
    return out;
  }

  /// Progress value for an achievement type (used for "x / y" on locked achievements).
  int achievementValue(String type) {
    switch (type) {
      case 'success_days':
        return streakInfo()['success'] as int;
      case 'streak':
        return streakInfo()['best'] as int;
      case 'level':
        return level;
      case 'challenges':
        return completedChallengeCount;
      case 'events':
        return completedEventCount;
      case 'items':
        return _rows('inventory').length;
    }
    return 0;
  }

  List<Json> coinTransactions({int limit = 200}) =>
      _rows('coin_transactions').reversed.take(limit).map((e) => Json.from(e)).toList();
  List<Json> xpTransactions({int limit = 200}) =>
      _rows('xp_transactions').reversed.take(limit).map((e) => Json.from(e)).toList();

  List<Json> notifications() => _rows('notifications').reversed.take(100).map((e) => Json.from(e)).toList();
  int get unreadCount => _rows('notifications').where((n) => n['read'] != true).length;

  /// Achievements that were unlocked since the last call (to show a celebration).
  List<Json> takeUnlocked() {
    final out = List<Json>.from(_unlocked);
    _unlocked.clear();
    return out;
  }

  // ------------------------------------------------------------------ reward engine
  void _notify(String type, Object? ref) {
    _rows('notifications').add(<String, dynamic>{'type': type, 'ref': ref, 'at': _now(), 'read': false});
  }

  void _coinTx(String type, int amount, String reason, Object? ref) {
    _rows('coin_transactions').add(<String, dynamic>{
      'type': type,
      'amount': type == 'spend' ? -amount.abs() : amount,
      'reason': reason,
      'ref': ref,
      'created_at': _now(),
    });
  }

  /// Adds XP / coins, then applies level-ups.
  void _award(int xp, int coins, String reason, [Object? ref]) {
    final p = _profile;
    if (xp > 0) {
      _rows('xp_transactions').add(<String, dynamic>{'amount': xp, 'reason': reason, 'ref': ref, 'created_at': _now()});
    }
    if (coins > 0) _coinTx('earn', coins, reason, ref);
    p['xp'] = (p['xp'] as int) + math.max(xp, 0);
    p['coins'] = (p['coins'] as int) + math.max(coins, 0);

    final oldLevel = p['level'] as int;
    final newLevel = 1 + math.sqrt((p['xp'] as int) / levelBase).floor();
    if (newLevel > oldLevel) {
      p['level'] = newLevel;
      final lvlCoins = _setting('levelup_coins', 0) * (newLevel - oldLevel);
      if (lvlCoins > 0) {
        p['coins'] = (p['coins'] as int) + lvlCoins;
        _coinTx('earn', lvlCoins, 'level_up', newLevel);
      }
      _notify('level', newLevel);
    }
  }

  void _checkAchievements() {
    var changed = true;
    var guard = 0;
    while (changed && guard++ < 10) {
      changed = false;
      final earned = _rows('user_achievements').map((e) => e['achievement_id']).toSet();
      for (final a in _cat('achievements')) {
        if (earned.contains(a['id'])) continue;
        if (achievementValue(a['condition_type'] as String) >= (a['condition_value'] as int)) {
          _rows('user_achievements').add(<String, dynamic>{'achievement_id': a['id'], 'earned_at': _now()});
          _award(a['xp_reward'] as int, a['coin_reward'] as int, 'achievement', a['id']);
          _notify('achievement', a['id']);
          _unlocked.add(Json.from(a));
          changed = true;
        }
      }
    }
  }

  // ------------------------------------------------------------------ actions: profile / prefs
  Future<void> setPrefs(Json prefs) async {
    _d['prefs'] = Json.from(prefs);
    await save();
  }

  /// First-run setup.
  Future<void> completeSetup({required String username, required String avatar, required String goal}) async {
    final n = username.trim();
    _profile['username'] = n.isEmpty ? 'Friend' : (n.length > 30 ? n.substring(0, 30) : n);
    _profile['avatar'] = avatar;
    final g = goal.trim();
    _profile['primary_goal'] = g.length > 60 ? g.substring(0, 60) : g;
    _profile['onboarded'] = true;
    await save();
  }

  Future<void> updateProfile({String? username, String? bio, String? avatar, String? goal}) async {
    if (username != null && username.trim().isNotEmpty) {
      final n = username.trim();
      _profile['username'] = n.length > 30 ? n.substring(0, 30) : n;
    }
    if (bio != null) {
      final b = bio.trim();
      _profile['bio'] = b.length > 120 ? b.substring(0, 120) : b;
    }
    if (avatar != null) _profile['avatar'] = avatar;
    if (goal != null) {
      final g = goal.trim();
      _profile['primary_goal'] = g.length > 60 ? g.substring(0, 60) : g;
    }
    await save();
  }

  // ------------------------------------------------------------------ actions: daily check-in
  /// One check-in per day. A "no" never costs XP or coins; it only ends the current streak.
  Future<Json> doCheckin({required bool success, String note = '', String? mood}) async {
    final t = today();
    if (_rows('days').any((e) => e['date'] == t)) throw const AppError('err_checked_in');
    final n = note.trim();
    _rows('days').add(<String, dynamic>{
      'date': t,
      'status': success ? 'success' : 'fail',
      'note': n.length > 500 ? n.substring(0, 500) : n,
      'mood': mood,
      'at': _now(),
    });
    var xp = 0;
    var coins = 0;
    if (success) {
      xp = _setting('checkin_xp', 20);
      coins = _setting('checkin_coins', 5);
      _award(xp, coins, 'daily_checkin', t);
    }
    _checkAchievements();
    await save();
    final info = streakInfo();
    return <String, dynamic>{'success': success, 'streak': info['current'], 'xp': xp, 'coins': coins};
  }

  Future<void> updateDay(String date, {required String note, String? mood}) async {
    final r = _first(_rows('days'), (e) => e['date'] == date);
    if (r == null) throw const AppError('err_not_found');
    final n = note.trim();
    r['note'] = n.length > 500 ? n.substring(0, 500) : n;
    r['mood'] = mood;
    await save();
  }

  /// Changes a recorded day's status between 'success' and 'fail'.
  Future<void> setDayStatus(String date, String status) async {
    if (status != 'success' && status != 'fail') throw const AppError('err_not_found');
    final r = _first(_rows('days'), (e) => e['date'] == date);
    if (r == null) throw const AppError('err_not_found');
    r['status'] = status;
    await save();
  }

  // ------------------------------------------------------------------ actions: challenges
  /// Logs progress. Daily challenges take an [amount]; weekly and monthly ones count one step per day.
  Future<Json> logChallenge(Object id, {int amount = 1}) async {
    final ch = challenge(id);
    if (ch == null) throw const AppError('err_not_found');
    final freq = ch['frequency'] as String;
    final target = (ch['target'] as num).toInt();
    final period = periodKey(freq, _today);
    final existing = _record(id, period);
    if (existing != null && existing['done'] == true) throw const AppError('err_already_done');
    final Json rec = existing ??
        <String, dynamic>{'cid': id, 'period': period, 'progress': 0, 'done': false, 'last_day': null, 'completed_on': null};
    if (existing == null) _rows('challenge_progress').add(rec);
    var p = (rec['progress'] as num).toInt();
    if (freq == 'daily') {
      p = target <= 1 ? target : math.min(p + math.max(amount, 1), target);
    } else {
      if (rec['last_day'] == today()) throw const AppError('err_logged_today');
      p = math.min(p + 1, target);
    }
    rec['progress'] = p;
    rec['last_day'] = today();
    rec['updated_at'] = _now();
    var xp = 0;
    var coins = 0;
    if (p >= target) {
      rec['done'] = true;
      rec['completed_on'] = today();
      xp = (ch['xp_reward'] as num).toInt();
      coins = (ch['coin_reward'] as num).toInt();
      _award(xp, coins, 'challenge', id);
      _notify('challenge', id);
      _checkAchievements();
    }
    await save();
    return <String, dynamic>{'done': p >= target, 'progress': p, 'xp': xp, 'coins': coins};
  }

  Future<void> createChallenge({
    required String title,
    String description = '',
    required String category,
    required String frequency,
    required int target,
    String? start,
    String? end,
    bool reminder = false,
  }) async {
    final t = title.trim();
    if (t.isEmpty) throw const AppError('err_title_required');
    if (!categories.contains(category) || !frequencies.contains(frequency)) throw const AppError('err_not_found');
    if (_rows('custom_challenges').length >= 50) throw const AppError('err_max_challenges');
    if (start != null && end != null && start.compareTo(end) > 0) throw const AppError('err_bad_dates');
    _rows('custom_challenges').add(<String, dynamic>{
      'id': 'c-${_id()}',
      'title': t.length > 60 ? t.substring(0, 60) : t,
      'description': description.trim().length > 200 ? description.trim().substring(0, 200) : description.trim(),
      'category': category,
      'frequency': frequency,
      'target': math.max(1, math.min(target, 100000)),
      'start': start ?? '',
      'end': end ?? '',
      'reminder': reminder,
      'created_at': _now(),
    });
    await save();
  }

  Future<void> deleteChallenge(Object id) async {
    _rows('custom_challenges').removeWhere((c) => c['id'] == id);
    await save();
  }

  // ------------------------------------------------------------------ actions: events
  Future<void> joinEvent(Object id) async {
    final ev = event(id);
    if (ev == null) throw const AppError('err_not_found');
    final cur = participation(id);
    if (cur != null) {
      final s = cur['status'];
      if (s == 'upcoming' || s == 'active' || (s == 'completed' && cur['claimed'] != true)) {
        throw const AppError('err_already_joined');
      }
    }
    final start = eventStartFor(ev);
    final end = addDays(start, (ev['duration_days'] as int) - 1);
    _rows('event_participation').add(<String, dynamic>{
      'event_id': id,
      'start': dateStr(start),
      'end': dateStr(end),
      'joined_on': today(),
      'claimed': false,
    });
    _notify('event_joined', id);
    await save();
  }

  Future<Json> claimEvent(Object id) async {
    final p = participation(id);
    if (p == null || p['status'] != 'completed') throw const AppError('err_not_reached');
    if (p['claimed'] == true) throw const AppError('err_claimed');
    final ev = p['event'] as Json;
    final row = _latestPart(id)!;
    row['claimed'] = true;
    final xp = (ev['xp_reward'] as num).toInt();
    final coins = (ev['coin_reward'] as num).toInt();
    _award(xp, coins, 'event', id);
    final itemId = ev['reward_item_id'];
    if (itemId is int && !ownedIds().contains(itemId)) {
      _rows('inventory').add(<String, dynamic>{'item_id': itemId, 'acquired_at': _now()});
    }
    _notify('event_done', id);
    _checkAchievements();
    await save();
    return <String, dynamic>{'xp': xp, 'coins': coins, 'item': itemId is int ? item(itemId) : null};
  }

  // ------------------------------------------------------------------ actions: store
  Future<Json> purchaseItem(int itemId) async {
    final it = _first(_cat('cosmetic_items'), (i) => i['id'] == itemId && i['is_available'] == true);
    if (it == null) throw const AppError('err_unavailable');
    if (_rows('inventory').any((i) => i['item_id'] == itemId)) throw const AppError('err_already_own');
    final price = it['price'] as int;
    if (coins < price) throw const AppError('err_not_enough_coins');
    _profile['coins'] = coins - price;
    _coinTx('spend', price, 'shop_purchase', itemId);
    _rows('inventory').add(<String, dynamic>{'item_id': itemId, 'acquired_at': _now()});
    _checkAchievements();
    await save();
    return <String, dynamic>{'coins_left': _profile['coins']};
  }

  Future<void> equipItem(int itemId) async {
    final owned = _rows('inventory').any((i) => i['item_id'] == itemId);
    final it = _first(_cat('cosmetic_items'), (i) => i['id'] == itemId);
    if (!owned || it == null) throw const AppError('err_not_owned');
    if (it['category'] == 'badge') {
      final list = _d['equipped_badges'] as List;
      if (list.contains(itemId)) return;
      if (list.length >= 3) throw const AppError('err_max_badges');
      list.add(itemId);
    } else {
      (_d['equipped'] as Json)[it['category'] as String] = itemId;
    }
    await save();
  }

  Future<void> unequipItem(int itemId) async {
    final it = item(itemId);
    if (it == null) return;
    if (it['category'] == 'badge') {
      (_d['equipped_badges'] as List).remove(itemId);
    } else {
      final eq = _d['equipped'] as Json;
      if (eq[it['category']] == itemId) eq.remove(it['category']);
    }
    await save();
  }

  bool isEquipped(int itemId) {
    final it = item(itemId);
    if (it == null) return false;
    if (it['category'] == 'badge') return (_d['equipped_badges'] as List).contains(itemId);
    return (_d['equipped'] as Json)[it['category']] == itemId;
  }

  // ------------------------------------------------------------------ actions: notifications
  Future<void> markNotificationsRead() async {
    for (final n in _rows('notifications')) {
      n['read'] = true;
    }
    await save();
  }

  // ------------------------------------------------------------------ backup / restore / wipe
  /// Full backup as text. Keep it somewhere safe (notes, email to yourself, cloud drive).
  String exportJson() {
    final Json out = <String, dynamic>{..._d, 'app': 'BeFree', 'exported_at': _now()};
    return const JsonEncoder.withIndent('  ').convert(out);
  }

  /// Replaces ALL current data with a backup made by [exportJson].
  Future<void> importJson(String text) async {
    Object? parsed;
    try {
      parsed = jsonDecode(text.trim());
    } catch (_) {
      throw const AppError('err_bad_backup');
    }
    if (!_looksValid(parsed)) throw const AppError('err_bad_backup');
    final data = Json.from(parsed as Map)
      ..remove('app')
      ..remove('exported_at');
    final previous = _d;
    _d = data;
    try {
      _normalize();
    } catch (_) {
      _d = previous;
      throw const AppError('err_bad_backup');
    }
    await save();
  }

  /// Resets progress (streak, XP, level, challenges, events, achievements) while keeping coins, inventory, and profile.
  Future<void> resetProgress() async {
    final prof = _d['profile'] as Json;
    prof['xp'] = 0;
    prof['level'] = 1;
    for (final k in const [
      'days',
      'challenge_progress',
      'event_participation',
      'user_achievements',
      'xp_transactions',
      'notifications',
    ]) {
      _d[k] = <Json>[];
    }
    _unlocked.clear();
    await save();
  }

  /// Erases everything and starts over (the app returns to the first-run screen).
  Future<void> resetEverything() async {
    _d = _fresh(_catalog);
    await save();
  }
}
