import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Clean, flat Poweramp-inspired monochrome theme tokens for Light & Dark modes.
@immutable
class StudioColors extends ThemeExtension<StudioColors> {
  const StudioColors({
    required this.chassis,
    required this.surface,
    required this.surfaceElevated,
    required this.border,
    required this.accent,
    required this.telemetryCyan,
    required this.hiResGold,
    required this.losslessGreen,
    required this.clipRed,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.waveformPlayed,
    required this.waveformUnplayed,
    required this.loopRegion,
  });

  final Color chassis;
  final Color surface;
  final Color surfaceElevated;
  final Color border;
  final Color accent;
  final Color telemetryCyan;
  final Color hiResGold;
  final Color losslessGreen;
  final Color clipRed;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color waveformPlayed;
  final Color waveformUnplayed;
  final Color loopRegion;

  /// Nocturne Editorial — ink plum chassis, parchment type, coral controls.
  static const dark = StudioColors(
    chassis: Color(0xFF120C11),
    surface: Color(0xFF1B1219),
    surfaceElevated: Color(0xFF261A22),
    border: Color(0x1CFFE4CD),
    accent: Color(0xFFF18A70),
    telemetryCyan: Color(0xFFE8C8B3),
    hiResGold: Color(0xFFFFB286),
    losslessGreen: Color(0xFFFF9B72),
    clipRed: Color(0xFFE5484D),
    textPrimary: Color(0xFFF5E9DA),
    textSecondary: Color(0xFFB0928B),
    textMuted: Color(0xFF7C6464),
    waveformPlayed: Color(0xFFEF8068),
    waveformUnplayed: Color(0x24E0C7B7),
    loopRegion: Color(0x26E96560),
  );

  /// Daylight Nocturne — warm parchment chassis with plum ink and coral.
  static const light = StudioColors(
    chassis: Color(0xFFF6EEE4),
    surface: Color(0xFFEFE3D6),
    surfaceElevated: Color(0xFFE6D6C6),
    border: Color(0x1F3B2028),
    accent: Color(0xFFC94F55),
    telemetryCyan: Color(0xFF6E4A47),
    hiResGold: Color(0xFFA8473F),
    losslessGreen: Color(0xFFC0563F),
    clipRed: Color(0xFFB3261E),
    textPrimary: Color(0xFF2A1219),
    textSecondary: Color(0xFF6E5450),
    textMuted: Color(0xFF9B807A),
    waveformPlayed: Color(0xFFC94F55),
    waveformUnplayed: Color(0x2A3B2028),
    loopRegion: Color(0x24C94F55),
  );

  @override
  StudioColors copyWith({
    Color? chassis,
    Color? surface,
    Color? surfaceElevated,
    Color? border,
    Color? accent,
    Color? telemetryCyan,
    Color? hiResGold,
    Color? losslessGreen,
    Color? clipRed,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? waveformPlayed,
    Color? waveformUnplayed,
    Color? loopRegion,
  }) {
    return StudioColors(
      chassis: chassis ?? this.chassis,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      border: border ?? this.border,
      accent: accent ?? this.accent,
      telemetryCyan: telemetryCyan ?? this.telemetryCyan,
      hiResGold: hiResGold ?? this.hiResGold,
      losslessGreen: losslessGreen ?? this.losslessGreen,
      clipRed: clipRed ?? this.clipRed,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      waveformPlayed: waveformPlayed ?? this.waveformPlayed,
      waveformUnplayed: waveformUnplayed ?? this.waveformUnplayed,
      loopRegion: loopRegion ?? this.loopRegion,
    );
  }

  @override
  StudioColors lerp(ThemeExtension<StudioColors>? other, double t) {
    if (other is! StudioColors) return this;
    return StudioColors(
      chassis: Color.lerp(chassis, other.chassis, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      border: Color.lerp(border, other.border, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      telemetryCyan: Color.lerp(telemetryCyan, other.telemetryCyan, t)!,
      hiResGold: Color.lerp(hiResGold, other.hiResGold, t)!,
      losslessGreen: Color.lerp(losslessGreen, other.losslessGreen, t)!,
      clipRed: Color.lerp(clipRed, other.clipRed, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      waveformPlayed: Color.lerp(waveformPlayed, other.waveformPlayed, t)!,
      waveformUnplayed: Color.lerp(waveformUnplayed, other.waveformUnplayed, t)!,
      loopRegion: Color.lerp(loopRegion, other.loopRegion, t)!,
    );
  }
}

extension StudioThemeContext on BuildContext {
  StudioColors get studio =>
      Theme.of(this).extension<StudioColors>() ?? StudioColors.dark;
}

/// Nocturne Editorial tokens shared by custom-drawn widgets.
class Nocturne {
  static const coral = Color(0xFFF18A70);
  static const coralDeep = Color(0xFFE96560);
  static const peach = Color(0xFFFFBEA0);
  static const plum = Color(0xFF703654);
  static const ink = Color(0xFF120C11);
  static const onCoral = Color(0xFF2B1117);

  /// Asymmetric "editorial" corner used by cards and covers.
  static BorderRadius editorial([double big = 26, double small = 4]) =>
      BorderRadius.only(
        topLeft: Radius.circular(small),
        topRight: Radius.circular(big),
        bottomLeft: Radius.circular(big),
        bottomRight: Radius.circular(small),
      );

  static const playGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [peach, coralDeep],
  );

  /// Card gradients matching the web mood cards.
  static const moodGradients = <List<Color>>[
    [Color(0x75832E41), Color(0x99371829)],
    [Color(0x7A583466), Color(0x9E2B1933)],
    [Color(0x75784539), Color(0x9E372121)],
    [Color(0x709D3E4C), Color(0x9E431B2A)],
  ];
}

class AppTheme {
  /// Monospaced serif (Courier New metrics via Cousine) for labels, timers & telemetry.
  static TextStyle mono({
    required Color color,
    double size = 12,
    FontWeight weight = FontWeight.w500,
    double letterSpacing = 0.2,
  }) {
    return GoogleFonts.cousine(
      color: color,
      fontSize: size,
      fontWeight: weight,
      letterSpacing: letterSpacing,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  /// Editorial serif (Times New Roman metrics via Tinos) for headings.
  static TextStyle serif({
    required Color color,
    double size = 16,
    FontWeight weight = FontWeight.w400,
    bool italic = false,
    double letterSpacing = 0,
    double? height,
  }) {
    return GoogleFonts.tinos(
      color: color,
      fontSize: size,
      fontWeight: weight,
      fontStyle: italic ? FontStyle.italic : FontStyle.normal,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  /// Small uppercase mono eyebrow label ("NOW PLAYING", "YOUR COLLECTION").
  static TextStyle eyebrow(Color color, {double size = 10}) =>
      mono(color: color, size: size, weight: FontWeight.w400, letterSpacing: 1.6);

  static ThemeData darkTheme() => _buildTheme(Brightness.dark, StudioColors.dark);

  static ThemeData lightTheme() =>
      _buildTheme(Brightness.light, StudioColors.light);

  static ThemeData _buildTheme(Brightness brightness, StudioColors c) {
    final isDark = brightness == Brightness.dark;
    final baseText = GoogleFonts.tinosTextTheme(
      isDark ? ThemeData.dark().textTheme : ThemeData.light().textTheme,
    );
    final onAccent = isDark ? Nocturne.onCoral : const Color(0xFFFFF3E5);

    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.accent,
      onPrimary: onAccent,
      secondary: c.hiResGold,
      onSecondary: onAccent,
      error: c.clipRed,
      onError: Colors.white,
      surface: c.surface,
      onSurface: c.textPrimary,
      surfaceContainerHighest: c.surfaceElevated,
      outline: c.border,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.chassis,
      canvasColor: c.chassis,
      splashFactory: InkSparkle.splashFactory,
      textTheme: baseText.apply(
        bodyColor: c.textPrimary,
        displayColor: c.textPrimary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.chassis,
        foregroundColor: c.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: serif(
          color: c.textPrimary,
          size: 22,
          italic: true,
          letterSpacing: -0.4,
        ),
      ),
      iconTheme: IconThemeData(color: c.textSecondary),
      dividerTheme: DividerThemeData(
        color: c.border,
        thickness: 1,
        space: 1,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: c.textSecondary,
        textColor: c.textPrimary,
        titleTextStyle: serif(color: c.textPrimary, size: 16),
        subtitleTextStyle: serif(color: c.textSecondary, size: 13),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.accent.withOpacity(isDark ? 0.05 : 0.06),
        hintStyle: serif(color: c.textMuted, size: 15, italic: true),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: c.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: c.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: c.accent.withOpacity(0.55), width: 1.2),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.accent,
          foregroundColor: onAccent,
          textStyle: serif(color: onAccent, size: 15, weight: FontWeight.w700),
          shape: RoundedRectangleBorder(borderRadius: Nocturne.editorial(18, 4)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.accent,
          textStyle: mono(color: c.accent, size: 12, weight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.textPrimary,
          side: BorderSide(color: c.border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.accent.withOpacity(0.04),
        selectedColor: c.accent.withOpacity(0.16),
        side: BorderSide(color: c.border),
        labelStyle: serif(color: c.textSecondary, size: 13),
        secondaryLabelStyle: serif(color: c.accent, size: 13),
        shape: const StadiumBorder(),
        showCheckmark: false,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? onAccent : c.textMuted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? c.accent
              : c.surfaceElevated,
        ),
        trackOutlineColor: WidgetStatePropertyAll(c.border),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.accent,
        linearTrackColor: c.waveformUnplayed,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: c.surface,
        showDragHandle: true,
        dragHandleColor: c.textMuted,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: c.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        textStyle: serif(color: c.textPrimary, size: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.surfaceElevated,
        contentTextStyle: serif(color: c.textPrimary, size: 14),
        shape: RoundedRectangleBorder(borderRadius: Nocturne.editorial(18, 4)),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: c.accent,
        inactiveTrackColor: c.waveformUnplayed,
        thumbColor: isDark ? const Color(0xFFFFE5D3) : c.accent,
        overlayColor: c.accent.withOpacity(0.14),
        trackHeight: 3,
      ),
      extensions: [c],
    );
  }
}
