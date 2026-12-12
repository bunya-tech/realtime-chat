import 'package:flutter/material.dart';

/// هوية بِنية: كحلي + ورقي + أزرق، خط Cairo، مسافات ٨/١٦/٢٤.
class B {
  // ألوان
  static const navy = Color(0xFF0E1B26);
  static const paper = Color(0xFFF2EDE4);
  static const blue = Color(0xFF2A5BD7);
  static const card = Color(0xFFFFFFFF);
  static const muted = Color(0xFF5B6672);
  static const faint = Color(0xFF8A949F);
  static const line = Color(0xFFE4DED2);
  static const success = Color(0xFF1F7A5C);
  static const danger = Color(0xFFB3261E);

  // مسافات
  static const s8 = 8.0;
  static const s16 = 16.0;
  static const s24 = 24.0;
  static const s32 = 32.0;

  // حواف
  static const r12 = 12.0;
  static const r16 = 16.0;
  static const r24 = 24.0;

  static const shadow = [
    BoxShadow(
      color: Color(0x140E1B26),
      blurRadius: 18,
      offset: Offset(0, 6),
    ),
  ];

  static const softShadow = [
    BoxShadow(
      color: Color(0x0D0E1B26),
      blurRadius: 10,
      offset: Offset(0, 3),
    ),
  ];
}

TextTheme _text() {
  const family = 'Cairo';
  return const TextTheme(
    displaySmall: TextStyle(
        fontFamily: family,
        fontSize: 28,
        height: 1.3,
        fontWeight: FontWeight.w700,
        color: B.navy),
    headlineSmall: TextStyle(
        fontFamily: family,
        fontSize: 20,
        height: 1.35,
        fontWeight: FontWeight.w700,
        color: B.navy),
    titleMedium: TextStyle(
        fontFamily: family,
        fontSize: 16,
        height: 1.4,
        fontWeight: FontWeight.w600,
        color: B.navy),
    bodyLarge: TextStyle(
        fontFamily: family,
        fontSize: 15,
        height: 1.55,
        fontWeight: FontWeight.w400,
        color: B.navy),
    bodyMedium: TextStyle(
        fontFamily: family,
        fontSize: 14,
        height: 1.55,
        fontWeight: FontWeight.w400,
        color: B.navy),
    bodySmall: TextStyle(
        fontFamily: family,
        fontSize: 12.5,
        height: 1.5,
        fontWeight: FontWeight.w400,
        color: B.muted),
    labelLarge: TextStyle(
        fontFamily: family,
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: Colors.white),
    labelSmall: TextStyle(
        fontFamily: family,
        fontSize: 11,
        fontWeight: FontWeight.w500,
        color: B.faint),
  );
}

ThemeData bunyaTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: B.blue,
    primary: B.blue,
    secondary: B.navy,
    surface: B.card,
    onSurface: B.navy,
  );
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Cairo',
    colorScheme: scheme,
    scaffoldBackgroundColor: B.paper,
    textTheme: _text(),
    splashFactory: InkSparkle.splashFactory,
    appBarTheme: const AppBarTheme(
      backgroundColor: B.paper,
      surfaceTintColor: Colors.transparent,
      foregroundColor: B.navy,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'Cairo',
        fontSize: 19,
        fontWeight: FontWeight.w700,
        color: B.navy,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: B.card,
      hintStyle: const TextStyle(
          fontFamily: 'Cairo', fontSize: 14, color: B.faint),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(B.r16),
        borderSide: const BorderSide(color: B.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(B.r16),
        borderSide: const BorderSide(color: B.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(B.r16),
        borderSide: const BorderSide(color: B.blue, width: 1.4),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: B.blue,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(54),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(B.r16),
        ),
        textStyle: const TextStyle(
          fontFamily: 'Cairo',
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: B.blue,
        textStyle: const TextStyle(
            fontFamily: 'Cairo', fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: B.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(B.r24),
      ),
      titleTextStyle: const TextStyle(
        fontFamily: 'Cairo',
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: B.navy,
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: B.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(B.r24)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: B.navy,
      contentTextStyle: const TextStyle(
          fontFamily: 'Cairo', fontSize: 13.5, color: Colors.white),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(B.r12),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: B.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(B.r16),
      ),
      textStyle: const TextStyle(
          fontFamily: 'Cairo', fontSize: 14, color: B.navy),
    ),
    progressIndicatorTheme:
        const ProgressIndicatorThemeData(color: B.blue),
    dividerTheme: const DividerThemeData(color: B.line, thickness: 1),
  );
}
