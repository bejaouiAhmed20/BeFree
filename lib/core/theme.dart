import 'package:flutter/material.dart';

/// Design tokens from the BeFree V2 spec.
class BF extends ThemeExtension<BF> {
  const BF({
    required this.bg,
    required this.soft,
    required this.text,
    required this.text2,
    required this.border,
    required this.green,
    required this.greenDeep,
    required this.greenSoft,
    required this.red,
    required this.redSoft,
  });

  final Color bg; // primary background
  final Color soft; // secondary (light grey) background
  final Color text;
  final Color text2;
  final Color border;
  final Color green; // status: successful day
  final Color greenDeep; // buttons / active text (readable with white)
  final Color greenSoft; // soft green background (active tab, chips)
  final Color red; // status: unsuccessful day
  final Color redSoft;

  static const light = BF(
    bg: Color(0xFFFFFFFF),
    soft: Color(0xFFF3F4F6),
    text: Color(0xFF17191F),
    text2: Color(0xFF777D87),
    border: Color(0xFFE5E7EB),
    green: Color(0xFF22C55E),
    greenDeep: Color(0xFF15803D),
    greenSoft: Color(0xFFDCFCE7),
    red: Color(0xFFEF4444),
    redSoft: Color(0xFFFEE2E2),
  );

  static const dark = BF(
    bg: Color(0xFF0F1115),
    soft: Color(0xFF1B1E25),
    text: Color(0xFFF3F4F6),
    text2: Color(0xFF9AA0AB),
    border: Color(0xFF2A2E37),
    green: Color(0xFF22C55E),
    greenDeep: Color(0xFF16A34A),
    greenSoft: Color(0xFF123222),
    red: Color(0xFFEF4444),
    redSoft: Color(0xFF3A1717),
  );

  static BF of(BuildContext context) => Theme.of(context).extension<BF>() ?? light;

  @override
  BF copyWith({
    Color? green,
    Color? greenDeep,
    Color? greenSoft,
  }) =>
      BF(
        bg: bg,
        soft: soft,
        text: text,
        text2: text2,
        border: border,
        green: green ?? this.green,
        greenDeep: greenDeep ?? this.greenDeep,
        greenSoft: greenSoft ?? this.greenSoft,
        red: red,
        redSoft: redSoft,
      );

  @override
  BF lerp(ThemeExtension<BF>? other, double t) => this;
}

class ThemeAccent {
  const ThemeAccent({
    required this.swatch,
    required this.light,
    required this.lightDeep,
    required this.lightSoft,
    required this.dark,
    required this.darkDeep,
    required this.darkSoft,
  });
  final Color swatch;
  final Color light;
  final Color lightDeep;
  final Color lightSoft;
  final Color dark;
  final Color darkDeep;
  final Color darkSoft;
}

const themeAccents = <String, ThemeAccent>{
  'green': ThemeAccent(
    swatch: Color(0xFF22C55E),
    light: Color(0xFF22C55E),
    lightDeep: Color(0xFF15803D),
    lightSoft: Color(0xFFDCFCE7),
    dark: Color(0xFF22C55E),
    darkDeep: Color(0xFF16A34A),
    darkSoft: Color(0xFF123222),
  ),
  'blue': ThemeAccent(
    swatch: Color(0xFF3B82F6),
    light: Color(0xFF3B82F6),
    lightDeep: Color(0xFF1D4ED8),
    lightSoft: Color(0xFFDBEAFE),
    dark: Color(0xFF3B82F6),
    darkDeep: Color(0xFF2563EB),
    darkSoft: Color(0xFF172554),
  ),
  'red': ThemeAccent(
    swatch: Color(0xFFEF4444),
    light: Color(0xFFEF4444),
    lightDeep: Color(0xFFB91C1C),
    lightSoft: Color(0xFFFEE2E2),
    dark: Color(0xFFEF4444),
    darkDeep: Color(0xFFDC2626),
    darkSoft: Color(0xFF450A0A),
  ),
  'purple': ThemeAccent(
    swatch: Color(0xFFA855F7),
    light: Color(0xFFA855F7),
    lightDeep: Color(0xFF7E22CE),
    lightSoft: Color(0xFFF3E8FF),
    dark: Color(0xFFA855F7),
    darkDeep: Color(0xFF9333EA),
    darkSoft: Color(0xFF2E1065),
  ),
  'yellow': ThemeAccent(
    swatch: Color(0xFFF59E0B),
    light: Color(0xFFF59E0B),
    lightDeep: Color(0xFFB45309),
    lightSoft: Color(0xFFFEF3C7),
    dark: Color(0xFFF59E0B),
    darkDeep: Color(0xFFD97706),
    darkSoft: Color(0xFF451A03),
  ),
};

/// Corner radius used by cards and buttons (spec: 18-24).
const double kRadius = 20;

ThemeData buildTheme({required bool dark, required String lang, String colorKey = 'green'}) {
  final accent = themeAccents[colorKey] ?? themeAccents['green']!;
  final baseTokens = dark ? BF.dark : BF.light;
  final c = baseTokens.copyWith(
    green: dark ? accent.dark : accent.light,
    greenDeep: dark ? accent.darkDeep : accent.lightDeep,
    greenSoft: dark ? accent.darkSoft : accent.lightSoft,
  );
  final scheme = ColorScheme.fromSeed(
    seedColor: c.green,
    brightness: dark ? Brightness.dark : Brightness.light,
  ).copyWith(
    primary: c.greenDeep,
    onPrimary: Colors.white,
    surface: c.bg,
    onSurface: c.text,
    error: c.red,
    outline: c.border,
    outlineVariant: c.border,
    surfaceContainerHighest: c.soft,
  );
  final family = lang == 'ar' ? 'Cairo' : 'Inter';
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: family,
    fontFamilyFallback: [lang == 'ar' ? 'Inter' : 'Cairo'],
    brightness: dark ? Brightness.dark : Brightness.light,
  );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadius));
  return base.copyWith(
    extensions: <ThemeExtension<dynamic>>[c],
    scaffoldBackgroundColor: c.bg,
    canvasColor: c.bg,
    dividerColor: c.border,
    textTheme: base.textTheme.apply(bodyColor: c.text, displayColor: c.text),
    appBarTheme: AppBarTheme(
      backgroundColor: c.bg,
      foregroundColor: c.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(fontFamily: family, fontSize: 20, fontWeight: FontWeight.w700, color: c.text),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: c.greenDeep,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(54),
        shape: shape,
        textStyle: TextStyle(fontFamily: family, fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: c.text,
        minimumSize: const Size.fromHeight(50),
        side: BorderSide(color: c.border),
        shape: shape,
        textStyle: TextStyle(fontFamily: family, fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: c.greenDeep)),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.soft,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: c.greenDeep, width: 1.5)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.text,
      contentTextStyle: TextStyle(fontFamily: family, color: c.bg),
      shape: shape,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.all(Colors.white),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.greenDeep : c.border),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    listTileTheme: ListTileThemeData(iconColor: c.text2, textColor: c.text),
  );
}
