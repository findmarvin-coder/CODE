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

  static const dark = StudioColors(
    chassis: Color(0xFF000000),
    surface: Color(0xFF121212),
    surfaceElevated: Color(0xFF1E1E1E),
    border: Color(0x16FFFFFF),
    accent: Color(0xFFF5F5F5),
    telemetryCyan: Color(0xFFBDBDBD),
    hiResGold: Color(0xFFE0E0E0),
    losslessGreen: Color(0xFFA5D6A7),
    clipRed: Color(0xFFEF5350),
    textPrimary: Color(0xFFF5F5F5),
    textSecondary: Color(0xFF9E9E9E),
    textMuted: Color(0xFF666666),
    waveformPlayed: Color(0xFFF5F5F5),
    waveformUnplayed: Color(0x33FFFFFF),
    loopRegion: Color(0x24FFFFFF),
  );

  static const light = StudioColors(
    chassis: Color(0xFFFFFFFF),
    surface: Color(0xFFF5F5F5),
    surfaceElevated: Color(0xFFEAEAEA),
    border: Color(0x14000000),
    accent: Color(0xFF111111),
    telemetryCyan: Color(0xFF555555),
    hiResGold: Color(0xFF333333),
    losslessGreen: Color(0xFF2E7D32),
    clipRed: Color(0xFFD32F2F),
    textPrimary: Color(0xFF111111),
    textSecondary: Color(0xFF666666),
    textMuted: Color(0xFF999999),
    waveformPlayed: Color(0xFF111111),
    waveformUnplayed: Color(0x28000000),
    loopRegion: Color(0x1E000000),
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

class AppTheme {
  static TextStyle mono({
    required Color color,
    double size = 12,
    FontWeight weight = FontWeight.w500,
    double letterSpacing = 0.2,
  }) {
    return GoogleFonts.jetBrainsMono(
      color: color,
      fontSize: size,
      fontWeight: weight,
      letterSpacing: letterSpacing,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static ThemeData darkTheme() => _buildTheme(Brightness.dark, StudioColors.dark);

  static ThemeData lightTheme() =>
      _buildTheme(Brightness.light, StudioColors.light);

  static ThemeData _buildTheme(Brightness brightness, StudioColors c) {
    final isDark = brightness == Brightness.dark;
    final baseText = GoogleFonts.interTextTheme(
      isDark ? ThemeData.dark().textTheme : ThemeData.light().textTheme,
    );

    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.accent,
      onPrimary: isDark ? Colors.black : Colors.white,
      secondary: c.textSecondary,
      onSecondary: isDark ? Colors.black : Colors.white,
      error: c.clipRed,
      onError: Colors.white,
      surface: c.surface,
      onSurface: c.textPrimary,
      outline: c.border,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.chassis,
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
        titleTextStyle: GoogleFonts.inter(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: c.textPrimary,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: c.border,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surfaceElevated,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: c.textMuted, width: 1),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: c.accent,
        inactiveTrackColor: c.waveformUnplayed,
        thumbColor: c.accent,
        overlayColor: c.accent.withOpacity(0.12),
        trackHeight: 2.5,
      ),
      extensions: [c],
    );
  }
}
