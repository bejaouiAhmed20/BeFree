import 'package:flutter/material.dart';
import 'lu.dart';

typedef Json = Map<String, dynamic>;
typedef Tr = String Function(String key);

Color hexColor(String h) {
  var s = h.replaceFirst('#', '');
  if (s.length == 6) s = 'FF$s';
  return Color(int.parse(s, radix: 16));
}

/// Returns `<base>_ar` when the language is Arabic and a translation exists, else `<base>_en`.
String loc(Json m, String base, String lang) {
  if (lang == 'ar') {
    final v = m['${base}_ar'];
    if (v is String && v.trim().isNotEmpty) return v;
  }
  final e = m['${base}_en'];
  if (e is String) return e;
  final plain = m[base];
  return plain is String ? plain : '';
}

String fmt(num n) {
  final s = n.round().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    final left = s.length - i;
    b.write(s[i]);
    if (left > 1 && left % 3 == 1 && s[i] != '-') b.write(',');
  }
  return b.toString();
}

String two(int n) => n.toString().padLeft(2, '0');

String dateStr(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${two(d.month)}-${two(d.day)}';
DateTime parseDate(String s) {
  final p = s.split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);
int daysBetween(DateTime a, DateTime b) =>
    DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

String fmtDate(DateTime d) => '${two(d.day)}/${two(d.month)}/${d.year}';

/// XP inside the current level and XP needed for this level. Level L starts at base*(L-1)^2.
(int, int) levelInfo(int xp, int level, int base) {
  final start = base * (level - 1) * (level - 1);
  final end = base * level * level;
  return (xp - start, end - start);
}

IconData chevron(BuildContext c) => Directionality.of(c) == TextDirection.rtl ? Lu.chevronLeft : Lu.chevronRight;
IconData backIcon(BuildContext c) => Directionality.of(c) == TextDirection.rtl ? Lu.arrowRight : Lu.arrowLeft;

Future<T?> push<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute<T>(builder: (_) => page));

const moods = <String, String>{
  'happy': '😊',
  'calm': '😌',
  'motivated': '💪',
  'stressed': '😰',
  'tired': '😴',
  'sad': '😔',
};

/// Free starter avatars — image asset paths from assets/images/avatars/free/.
const freeAvatars = <String>[
  'assets/images/avatars/free/man.png',
  'assets/images/avatars/free/woman.png',
];

/// Returns true when an avatar string is an asset path (not a legacy emoji).
bool isAvatarAsset(String? a) => a != null && a.startsWith('assets/');

/// Rank image asset path for the given streak level name (e.g. "Starter").
String rankImagePath(String? levelName) {
  if (levelName == null || levelName.isEmpty) return 'assets/images/ranks/Starter.png';
  // Capitalise first letter to match file names.
  final name = levelName[0].toUpperCase() + levelName.substring(1);
  return 'assets/images/ranks/$name.png';
}

const categories = <String>['physical', 'mental', 'soul'];
const frequencies = <String>['daily', 'weekly', 'monthly'];

IconData categoryIcon(String c) => c == 'physical' ? Lu.dumbbell : (c == 'mental' ? Lu.brain : Lu.heart);
