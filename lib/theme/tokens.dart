/// The token seam — every painted value resolves from here. No raw colors or
/// invented spacing in components. Port of the Tamagui `ghost-*` theme maps.

import 'package:flutter/material.dart';

abstract final class GhostSpace {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
}

abstract final class GhostRadius {
  static const double sm = 4;
  static const double md = 8;
  static const double lg = 12;
  static const double sheet = 24;
}

abstract final class GhostFont {
  static const double micro = 11;
  static const double caption = 12;
  static const double body = 14;
  static const double title = 20;
  static const double hero = 28;
}

class GhostPalette extends ThemeExtension<GhostPalette> {
  const GhostPalette({
    required this.ink,
    required this.surface,
    required this.surfaceAlt,
    required this.line,
    required this.muted,
    required this.text,
    required this.danger,
    required this.hairline,
    required this.warn,
  });

  final Color ink;
  final Color surface;
  final Color surfaceAlt;
  final Color line;
  final Color muted;
  final Color text;
  final Color danger;
  final Color hairline;
  final Color warn;

  static const dark = GhostPalette(
    ink: Color(0xFF0B0B0F),
    surface: Color(0xFF15151C),
    surfaceAlt: Color(0xFF23232C),
    line: Color(0xFFE8FF59),
    muted: Color(0xFF6B6B78),
    text: Color(0xFFF4F4F6),
    danger: Color(0xFFFF6B6B),
    hairline: Color(0xFF23232C),
    warn: Color(0xFFFFB020),
  );

  static const light = GhostPalette(
    ink: Color(0xFFF4F4F6),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFEDEDF2),
    line: Color(0xFFE8FF59),
    muted: Color(0xFF6B6B78),
    text: Color(0xFF0B0B0F),
    danger: Color(0xFFD12B3A),
    hairline: Color(0xFFE0E0E6),
    warn: Color(0xFFB26A00),
  );

  Color tone(GradeToneLike tone) => switch (tone) {
        GradeToneLike.good => line,
        GradeToneLike.warn => warn,
        GradeToneLike.bad => danger,
        GradeToneLike.neutral => muted,
      };

  @override
  GhostPalette copyWith({
    Color? ink,
    Color? surface,
    Color? surfaceAlt,
    Color? line,
    Color? muted,
    Color? text,
    Color? danger,
    Color? hairline,
    Color? warn,
  }) =>
      GhostPalette(
        ink: ink ?? this.ink,
        surface: surface ?? this.surface,
        surfaceAlt: surfaceAlt ?? this.surfaceAlt,
        line: line ?? this.line,
        muted: muted ?? this.muted,
        text: text ?? this.text,
        danger: danger ?? this.danger,
        hairline: hairline ?? this.hairline,
        warn: warn ?? this.warn,
      );

  @override
  GhostPalette lerp(ThemeExtension<GhostPalette>? other, double t) {
    if (other is! GhostPalette) return this;
    return GhostPalette(
      ink: Color.lerp(ink, other.ink, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      line: Color.lerp(line, other.line, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      text: Color.lerp(text, other.text, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      warn: Color.lerp(warn, other.warn, t)!,
    );
  }
}

/// UI-local mirror of the grade tones, so the theme layer never imports logic.
enum GradeToneLike { good, warn, bad, neutral }

GhostPalette ghostPalette(BuildContext context) =>
    Theme.of(context).extension<GhostPalette>() ?? GhostPalette.dark;
