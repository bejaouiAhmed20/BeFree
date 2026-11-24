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
  BF copyWith() => this;

  @override
  BF lerp(ThemeExtension<BF>? other, double t) => this;
}

/// Corner radius used by cards and buttons (spec: 18-24).
const double kRadius = 20;

ThemeData buildTheme({required bool dark, required String lang}) {
  final c = dark ? BF.dark : BF.light;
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
