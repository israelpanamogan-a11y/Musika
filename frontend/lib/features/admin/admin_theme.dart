import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/musika_theme.dart';
import 'admin_colors.dart';

const _prefKey = 'admin.theme.dark';

/// Dark/light preference for the admin back office. The marketplace always
/// stays dark; this controller only drives the admin shell.
class AdminThemeController extends StateNotifier<bool> {
  AdminThemeController() : super(true) {
    _restore();
  }

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getBool(_prefKey);
      if (saved != null && mounted) state = saved;
    } catch (_) {
      // Keep the dark default when storage is unavailable.
    }
  }

  Future<void> toggle() async {
    state = !state;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefKey, state);
    } catch (_) {
      // The in-memory choice still applies for this session.
    }
  }
}

final adminDarkProvider =
    StateNotifierProvider<AdminThemeController, bool>((ref) {
  return AdminThemeController();
});

/// Admin theme derived from the shared Musika tokens, with the light variant
/// of every surface the back office can paint.
ThemeData adminTheme(bool dark) {
  AdminColors.light = !dark;
  final base = musikaTheme();

  final secondary =
      AdminColors.light ? const Color(0xFF009468) : MusikaColors.accentHover;
  final scheme = dark
      ? ColorScheme.dark(
          primary: AdminColors.accent,
          secondary: secondary,
          surface: AdminColors.card,
          error: AdminColors.red,
          onPrimary: AdminColors.accentInk,
          onSurface: AdminColors.text,
        )
      : ColorScheme.light(
          primary: AdminColors.accent,
          secondary: secondary,
          surface: AdminColors.card,
          error: AdminColors.red,
          onPrimary: AdminColors.accentInk,
          onSurface: AdminColors.text,
          onError: Colors.white,
        );

  final textTheme = base.textTheme
      .apply(
        bodyColor: AdminColors.text,
        displayColor: AdminColors.text,
      )
      .copyWith(
        bodyMedium: base.textTheme.bodyMedium?.copyWith(
          color: AdminColors.muted,
        ),
        bodySmall: base.textTheme.bodySmall?.copyWith(color: AdminColors.muted),
        labelMedium: base.textTheme.labelMedium?.copyWith(
          color: AdminColors.muted,
        ),
        labelSmall: base.textTheme.labelSmall?.copyWith(
          color: AdminColors.muted,
        ),
      );

  const inputRadius = BorderRadius.all(Radius.circular(12));

  return base.copyWith(
    brightness: dark ? Brightness.dark : Brightness.light,
    colorScheme: scheme,
    scaffoldBackgroundColor: AdminColors.bg,
    canvasColor: AdminColors.panel,
    dividerColor: AdminColors.borderSoft,
    textTheme: textTheme,
    iconTheme: IconThemeData(color: AdminColors.muted),
    dividerTheme: DividerThemeData(
      color: AdminColors.borderSoft,
      thickness: 1,
      space: 1,
    ),
    cardTheme: CardThemeData(
      color: AdminColors.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(Radius.circular(18)),
        side: BorderSide(color: AdminColors.border),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AdminColors.bg,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: inputRadius,
        borderSide: BorderSide(color: AdminColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: inputRadius,
        borderSide: BorderSide(color: AdminColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: inputRadius,
        borderSide: BorderSide(color: AdminColors.accent),
      ),
      labelStyle: TextStyle(color: AdminColors.muted),
      hintStyle: TextStyle(color: AdminColors.muted2),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AdminColors.text,
        backgroundColor: AdminColors.panel,
        side: BorderSide(color: AdminColors.border),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: AdminColors.accent),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: AdminColors.panel,
      selectedColor: AdminColors.accent,
      side: BorderSide(color: AdminColors.border),
      labelStyle: base.chipTheme.labelStyle?.copyWith(
        color: AdminColors.text,
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AdminColors.panel,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(Radius.circular(16)),
        side: BorderSide(color: AdminColors.border),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: AdminColors.panel,
      modalBackgroundColor: AdminColors.panel,
      surfaceTintColor: Colors.transparent,
      dragHandleColor: AdminColors.border,
    ),
    snackBarTheme: base.snackBarTheme.copyWith(
      backgroundColor: AdminColors.panel,
      contentTextStyle: TextStyle(fontFamily: 'Inter', color: AdminColors.text),
    ),
  );
}
