import 'package:flutter/material.dart';

/// shadcn/ui new-york · zinc 令牌（浅色 / 深色同构，只换值）
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.bg,
    required this.bgSubtle,
    required this.card,
    required this.fg,
    required this.fg2,
    required this.muted,
    required this.mutedHover,
    required this.mutedFg,
    required this.border,
    required this.borderSoft,
    required this.primary,
    required this.primaryHover,
    required this.primaryFg,
    required this.ring,
    required this.ringSoft,
    required this.danger,
    required this.dangerText,
    required this.dangerSoft,
    required this.shadowSm,
    required this.shadowMd,
    required this.isDark,
  });

  final Color bg;
  final Color bgSubtle;
  final Color card;
  final Color fg;
  final Color fg2;
  final Color muted;
  final Color mutedHover;
  final Color mutedFg;
  final Color border;
  final Color borderSoft;
  final Color primary;
  final Color primaryHover;
  final Color primaryFg;
  final Color ring;
  final Color ringSoft;
  final Color danger;
  final Color dangerText;
  final Color dangerSoft;
  final List<BoxShadow> shadowSm;
  final List<BoxShadow> shadowMd;
  final bool isDark;

  static const light = AppTokens(
    bg: Color(0xFFFFFFFF),
    bgSubtle: Color(0xFFF7F7F8),
    card: Color(0xFFFFFFFF),
    fg: Color(0xFF09090B),
    fg2: Color(0xFF3F3F46),
    muted: Color(0xFFF4F4F5),
    mutedHover: Color(0xFFECECEE),
    mutedFg: Color(0xFF71717A),
    border: Color(0xFFE4E4E7),
    borderSoft: Color(0xFFF1F1F3),
    primary: Color(0xFF18181B),
    primaryHover: Color(0xFF2A2A2F),
    primaryFg: Color(0xFFFAFAFA),
    ring: Color(0xFF18181B),
    ringSoft: Color(0x1A18181B),
    danger: Color(0xFFDC2626),
    dangerText: Color(0xFFB91C1C),
    dangerSoft: Color(0xFFFEF2F2),
    shadowSm: [BoxShadow(color: Color(0x12000000), blurRadius: 2, offset: Offset(0, 1))],
    shadowMd: [
      BoxShadow(color: Color(0x29000000), blurRadius: 24, spreadRadius: -6, offset: Offset(0, 8)),
      BoxShadow(color: Color(0x14000000), blurRadius: 6, spreadRadius: -2, offset: Offset(0, 2)),
    ],
    isDark: false,
  );

  static const dark = AppTokens(
    bg: Color(0xFF09090B),
    bgSubtle: Color(0xFF09090B),
    card: Color(0xFF111113),
    fg: Color(0xFFFAFAFA),
    fg2: Color(0xFFD4D4D8),
    muted: Color(0xFF1C1C1F),
    mutedHover: Color(0xFF26262A),
    mutedFg: Color(0xFFA1A1AA),
    border: Color(0xFF27272A),
    borderSoft: Color(0xFF1F1F22),
    primary: Color(0xFFFAFAFA),
    primaryHover: Color(0xFFE4E4E7),
    primaryFg: Color(0xFF18181B),
    ring: Color(0xFFD4D4D8),
    ringSoft: Color(0x24D4D4D8),
    danger: Color(0xFFDC2626),
    dangerText: Color(0xFFF87171),
    dangerSoft: Color(0x1FDC2626),
    shadowSm: [BoxShadow(color: Color(0x80000000), blurRadius: 2, offset: Offset(0, 1))],
    shadowMd: [
      BoxShadow(color: Color(0xB3000000), blurRadius: 32, spreadRadius: -8, offset: Offset(0, 12)),
      BoxShadow(color: Color(0x80000000), blurRadius: 8, spreadRadius: -2, offset: Offset(0, 2)),
    ],
    isDark: true,
  );

  /// 业务状态色（低饱和底 + 同色系文字 + 细边）
  ({Color bg, Color fg, Color border}) status(String name) {
    switch (name) {
      case 'releasing':
        return isDark
            ? (bg: const Color(0x21FBBF24), fg: const Color(0xFFFBBF24), border: const Color(0x3DFBBF24))
            : (bg: const Color(0xFFFFFBEB), fg: const Color(0xFFB45309), border: const Color(0xFFFDE68A));
      case 'finished':
        return isDark
            ? (bg: const Color(0x1F4ADE80), fg: const Color(0xFF4ADE80), border: const Color(0x3D4ADE80))
            : (bg: const Color(0xFFF0FDF4), fg: const Color(0xFF15803D), border: const Color(0xFFBBF7D0));
      case 'watching':
        return isDark
            ? (bg: const Color(0x1F60A5FA), fg: const Color(0xFF60A5FA), border: const Color(0x3D60A5FA))
            : (bg: const Color(0xFFEFF6FF), fg: const Color(0xFF1D4ED8), border: const Color(0xFFBFDBFE));
      default:
        return isDark
            ? (bg: const Color(0x1AA1A1AA), fg: const Color(0xFFA1A1AA), border: const Color(0x33A1A1AA))
            : (bg: const Color(0xFFF4F4F5), fg: const Color(0xFF52525B), border: const Color(0xFFE4E4E7));
    }
  }

  static AppTokens of(BuildContext context) =>
      Theme.of(context).extension<AppTokens>() ?? light;

  @override
  AppTokens copyWith() => this;

  @override
  AppTokens lerp(ThemeExtension<AppTokens>? other, double t) {
    if (other is! AppTokens) return this;
    return t < 0.5 ? this : other;
  }
}

/// 圆角：r1 6 / r2 8 / r3 10 / r4 14
class Radiuses {
  static const r1 = BorderRadius.all(Radius.circular(6));
  static const r2 = BorderRadius.all(Radius.circular(8));
  static const r3 = BorderRadius.all(Radius.circular(10));
  static const r4 = BorderRadius.all(Radius.circular(14));
  static const sheet = BorderRadius.vertical(top: Radius.circular(14));
  static const pill = BorderRadius.all(Radius.circular(999));
}

/// 字阶（spec §01）
class AppType {
  static const pageTitle = TextStyle(fontSize: 24, fontWeight: FontWeight.w600, letterSpacing: -0.6, height: 1.2);
  static const detailTitle = TextStyle(fontSize: 22, fontWeight: FontWeight.w600, letterSpacing: -0.55, height: 1.28);
  static const listTitle = TextStyle(fontSize: 16, fontWeight: FontWeight.w500, letterSpacing: -0.16, height: 1.35);
  static const body = TextStyle(fontSize: 14, fontWeight: FontWeight.w500, height: 1.3);
  static const sub = TextStyle(fontSize: 13, height: 1.4);
  static const label = TextStyle(fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.02);
  static const btn = TextStyle(fontSize: 14, fontWeight: FontWeight.w500, height: 1);
  static const btnSm = TextStyle(fontSize: 12, fontWeight: FontWeight.w500, height: 1);
  static const badge = TextStyle(fontSize: 12, fontWeight: FontWeight.w500, height: 1);
  static const bigNum = TextStyle(
    fontSize: 42,
    fontWeight: FontWeight.w600,
    letterSpacing: -1.9,
    height: 1,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const statNum = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.66,
    height: 1.1,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const tab = TextStyle(fontSize: 10, fontWeight: FontWeight.w500, letterSpacing: 0.1);
  static const secTitle = TextStyle(fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: 0.26);
  static const help = TextStyle(fontSize: 11.5, height: 1.5);
  static const timeNum = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w500,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}

/// 间距
class Gaps {
  static const gutter = 16.0;
  static const section = 16.0;
  static const rowH = 12.0;
  static const rowPadH = 14.0;
}

TextStyle withTabular(TextStyle style) => style.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
