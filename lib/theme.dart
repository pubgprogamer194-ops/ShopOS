import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// ShopOS design tokens.
/// A cool graphite shop floor, lit by brass. Money and stock are always set in
/// a mono face, the way they would be on a till roll.
class Tok {
  static const bg = Color(0xFF0A0D11);
  static const bgRaised = Color(0xFF10141A);
  static const surface = Color(0xFF141A21);
  static const surfaceHigh = Color(0xFF1B222C);
  static const surfaceHighest = Color(0xFF232C38);
  static const line = Color(0x14FFFFFF);
  static const lineStrong = Color(0x26FFFFFF);

  static const paper = Color(0xFFF6F1E6);
  static const paperInk = Color(0xFF1D1B16);
  static const paperLine = Color(0x1F1D1B16);

  static const brass = Color(0xFFD8A24B);
  static const brassBright = Color(0xFFF3C983);
  static const brassDeep = Color(0xFFA9762B);

  static const mint = Color(0xFF4ECFB0);
  static const coral = Color(0xFFEE7A62);
  static const sky = Color(0xFF7FB3F5);
  static const lilac = Color(0xFFB49BF0);

  static const text = Color(0xFFE9EDF3);
  static const textDim = Color(0xFFA6B1C2);
  static const textFaint = Color(0xFF6E7B8D);

  static const radiusSm = 10.0;
  static const radius = 16.0;
  static const radiusLg = 24.0;

  static const shadow = BoxShadow(
    color: Color(0x66000000),
    blurRadius: 40,
    offset: Offset(0, 18),
  );

  static LinearGradient get brassGradient => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [brassBright, brass, brassDeep],
  );

  static LinearGradient get surfaceGradient => const LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF161C25), Color(0xFF11161D)],
  );
}

/// Typography. Archivo carries the display voice; IBM Plex handles reading and
/// numbers; Noto Naskh carries Urdu at a taller line height.
class Ty {
  static final String _display = GoogleFonts.archivo().fontFamily!;
  static final String _body = GoogleFonts.ibmPlexSans().fontFamily!;
  static final String _mono = GoogleFonts.ibmPlexMono().fontFamily!;
  static final String _urdu = GoogleFonts.notoNaskhArabic().fontFamily!;

  static TextStyle display(
    double size, {
    FontWeight weight = FontWeight.w800,
    Color color = Tok.text,
    double spacing = -0.9,
    double height = 1.05,
    bool urdu = false,
  }) {
    if (urdu) {
      return TextStyle(
        fontFamily: _urdu,
        fontSize: size * 0.94,
        fontWeight: FontWeight.w700,
        color: color,
        height: 1.75,
      );
    }
    return TextStyle(
      fontFamily: _display,
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: spacing,
      height: height,
    );
  }

  static TextStyle body(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color color = Tok.textDim,
    double height = 1.45,
    double spacing = 0,
    bool urdu = false,
  }) {
    if (urdu) {
      return TextStyle(
        fontFamily: _urdu,
        fontSize: size * 1.02,
        fontWeight: weight == FontWeight.w600 ? FontWeight.w600 : FontWeight.w400,
        color: color,
        height: 1.85,
      );
    }
    return TextStyle(
      fontFamily: _body,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: spacing,
    );
  }

  static TextStyle mono(
    double size, {
    FontWeight weight = FontWeight.w500,
    Color color = Tok.text,
    double spacing = -0.2,
  }) {
    return TextStyle(
      fontFamily: _mono,
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: spacing,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }
}

ThemeData buildTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: Tok.bg,
    canvasColor: Tok.bg,
    splashFactory: InkSparkle.splashFactory,
    colorScheme: const ColorScheme.dark(
      primary: Tok.brass,
      onPrimary: Color(0xFF1A1206),
      secondary: Tok.mint,
      surface: Tok.surface,
      onSurface: Tok.text,
      error: Tok.coral,
    ),
    dividerColor: Tok.line,
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: Tok.surfaceHighest,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Tok.lineStrong),
      ),
      textStyle: Ty.body(12, color: Tok.text),
      waitDuration: const Duration(milliseconds: 450),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Tok.bgRaised,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      hintStyle: Ty.body(13.5, color: Tok.textFaint),
      labelStyle: Ty.body(13, color: Tok.textDim),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Tok.radiusSm),
        borderSide: const BorderSide(color: Tok.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Tok.radiusSm),
        borderSide: const BorderSide(color: Tok.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Tok.radiusSm),
        borderSide: const BorderSide(color: Tok.brass, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Tok.radiusSm),
        borderSide: const BorderSide(color: Tok.coral),
      ),
      errorStyle: Ty.body(11.5, color: Tok.coral),
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: Tok.brass,
      selectionColor: Color(0x44D8A24B),
      selectionHandleColor: Tok.brass,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Tok.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Tok.radiusLg),
        side: const BorderSide(color: Tok.line),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: Colors.transparent,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: Tok.surfaceHighest,
      contentTextStyle: Ty.body(13, color: Tok.text),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Tok.lineStrong),
      ),
    ),
    scrollbarTheme: ScrollbarThemeData(
      thickness: WidgetStateProperty.all(6),
      radius: const Radius.circular(99),
      thumbColor: WidgetStateProperty.all(const Color(0x33FFFFFF)),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
      },
    ),
  );
}
