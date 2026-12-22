import 'package:flutter/material.dart';

import '../../core/theme/musika_theme.dart';

/// Admin-scoped palette. The public marketplace keeps the static Musika
/// colours; only the back office can switch between dark and light.
///
/// [light] is flipped by the admin theme controller before the admin subtree
/// rebuilds, so the static getters below stay cheap while still following the
/// selected mode. Widgets outside the admin shell never read this class.
class AdminColors {
  static bool light = false;

  static Color get bg => light ? const Color(0xFFF4F6F2) : MusikaColors.bg;
  static Color get panel => light ? Colors.white : const Color(0xFF111614);
  static Color get card => light ? Colors.white : const Color(0xFF0F1312);
  static Color get border =>
      light ? const Color(0xFFE0E7E1) : MusikaColors.border;
  static Color get borderSoft =>
      light ? const Color(0xFFEDF1EC) : MusikaColors.borderSoft;
  static Color get text => light ? const Color(0xFF101512) : MusikaColors.text;
  static Color get muted => light ? const Color(0xFF64716A) : MusikaColors.muted;
  static Color get muted2 =>
      light ? const Color(0xFF8A958F) : MusikaColors.muted2;
  static Color get accent =>
      light ? const Color(0xFF00A876) : MusikaColors.accent;
  static Color get accentSoft =>
      light ? const Color(0xFFE3F6EC) : MusikaColors.accentSoft;
  static Color get accentInk =>
      light ? const Color(0xFF00281A) : MusikaColors.accentInk;
  static Color get amber => light ? const Color(0xFFB97911) : MusikaColors.amber;
  static Color get red => light ? const Color(0xFFC93A40) : MusikaColors.red;

  /// Ink placed on a solid amber surface. Amber stays bright in both modes, so
  /// this must not follow the page background.
  static Color get amberInk => const Color(0xFF241703);

  static Color get white => Colors.white;

  static Color get topBar => light
      ? const Color(0xFAFFFFFF)
      : const Color(0xF20A0D0C);

  static Color get bottomBar => light
      ? const Color(0xFAFFFFFF)
      : const Color(0xF20F1511);

  static List<Color> get heroGradient => light
      ? const [Color(0xFFE8F7EF), Color(0xFFF7FBF8)]
      : const [Color(0xFF0B3428), Color(0xFF07110D)];
}
