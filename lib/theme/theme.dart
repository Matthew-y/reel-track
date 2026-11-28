import 'package:flutter/material.dart';

import 'tokens.dart';

ThemeData buildTheme(AppTokens t, {String? fontFamily}) {
  final brightness = t.isDark ? Brightness.dark : Brightness.light;
  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    scaffoldBackgroundColor: t.bgSubtle,
    splashFactory: NoSplash.splashFactory,
    fontFamily: fontFamily,
    highlightColor: Colors.transparent,
  );

  return base.copyWith(
    extensions: [t],
    colorScheme: base.colorScheme.copyWith(
      brightness: brightness,
      primary: t.primary,
      onPrimary: t.primaryFg,
      surface: t.card,
      onSurface: t.fg,
      error: t.danger,
      outline: t.border,
    ),
    textTheme: base.textTheme.apply(bodyColor: t.fg, displayColor: t.fg),
    dividerColor: t.border,
    canvasColor: t.card,
    dialogTheme: DialogThemeData(backgroundColor: t.card, surfaceTintColor: Colors.transparent),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: t.card,
      surfaceTintColor: Colors.transparent,
      modalBarrierColor: Colors.black.withValues(alpha: t.isDark ? 0.66 : 0.42),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: t.card,
      surfaceTintColor: Colors.transparent,
      textStyle: AppType.body.copyWith(color: t.fg),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: t.fg,
      selectionColor: t.ringSoft,
      selectionHandleColor: t.primary,
    ),
    appBarTheme: AppBarTheme(backgroundColor: t.bgSubtle, surfaceTintColor: Colors.transparent),
  );
}
