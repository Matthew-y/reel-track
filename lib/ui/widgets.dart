import 'package:flutter/material.dart';

import '../theme/tokens.dart';

extension TokenContext on BuildContext {
  AppTokens get t => AppTokens.of(this);
}

/// 统一的点击 / 悬停 / 按下反馈，替代 Material 涟漪（shadcn 不用水波纹）
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.builder,
    this.onTap,
    this.enabled = true,
    this.onLongPress,
  });

  final Widget Function(BuildContext context, bool hovered, bool pressed) builder;
  final VoidCallback? onTap;
  final bool enabled;
  final VoidCallback? onLongPress;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.enabled && widget.onTap != null;
    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
        onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
        onTap: enabled ? widget.onTap : null,
        onLongPress: enabled ? widget.onLongPress : null,
        child: widget.builder(context, _hovered && enabled, _pressed && enabled),
      ),
    );
  }
}

// ── 卡片 ───────────────────────────────────────────────
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding = EdgeInsets.zero});

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: t.card,
        border: Border.all(color: t.border),
        borderRadius: Radiuses.r3,
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

/// 卡片内列表：子项之间自动加 1px 分割线
class AppList extends StatelessWidget {
  const AppList({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        rows.add(Divider(height: 1, thickness: 1, color: t.border));
      }
      rows.add(children[i]);
    }
    return Column(mainAxisSize: MainAxisSize.min, children: rows);
  }
}

// ── 按钮 ───────────────────────────────────────────────
enum BtnVariant { primary, outline, secondary, ghost, destructive, dangerText, dangerOutline }

class AppButton extends StatelessWidget {
  const AppButton(
    this.label, {
    super.key,
    this.icon,
    this.variant = BtnVariant.primary,
    this.small = false,
    this.block = false,
    this.enabled = true,
    this.onTap,
  });

  final String label;
  final IconData? icon;
  final BtnVariant variant;
  final bool small;
  final bool block;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final (bg, fg, border) = switch (variant) {
      BtnVariant.primary => (t.primary, t.primaryFg, Colors.transparent),
      BtnVariant.outline => (t.card, t.fg, t.border),
      BtnVariant.secondary => (t.muted, t.fg, Colors.transparent),
      BtnVariant.ghost => (Colors.transparent, t.fg, Colors.transparent),
      BtnVariant.destructive => (t.danger, Colors.white, Colors.transparent),
      BtnVariant.dangerText => (Colors.transparent, t.dangerText, Colors.transparent),
      BtnVariant.dangerOutline => (t.card, t.dangerText, t.border),
    };
    final hoverBg = switch (variant) {
      BtnVariant.primary => t.primaryHover,
      BtnVariant.outline => t.muted,
      BtnVariant.secondary => t.mutedHover,
      BtnVariant.ghost => t.muted,
      BtnVariant.destructive => const Color(0xFFB91C1C),
      BtnVariant.dangerText => t.dangerSoft,
      BtnVariant.dangerOutline => t.dangerSoft,
    };

    final height = block ? 44.0 : (small ? 30.0 : 36.0);

    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Pressable(
        enabled: enabled,
        onTap: onTap,
        builder: (context, hovered, pressed) => AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: height,
          width: block ? double.infinity : null,
          padding: EdgeInsets.symmetric(horizontal: small ? 10 : 14),
          decoration: BoxDecoration(
            color: hovered ? hoverBg : bg,
            border: Border.all(color: border),
            borderRadius: small ? Radiuses.r1 : Radiuses.r2,
          ),
          child: Row(
            mainAxisSize: block ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 15, color: fg),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: (small ? AppType.btnSm : AppType.btn).copyWith(color: fg),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── 徽标 ───────────────────────────────────────────────
class AppBadge extends StatelessWidget {
  const AppBadge(this.label, {super.key, this.tone = 'secondary', this.dot = false});

  final String label;
  /// default / secondary / outline / releasing / finished / watching / planned
  final String tone;
  final bool dot;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    late Color bg;
    late Color fg;
    late Color border;
    switch (tone) {
      case 'default':
        bg = t.primary;
        fg = t.primaryFg;
        border = Colors.transparent;
      case 'outline':
        bg = Colors.transparent;
        fg = t.fg2;
        border = t.border;
      case 'releasing':
      case 'finished':
      case 'watching':
      case 'planned':
        final s = t.status(tone);
        bg = s.bg;
        fg = s.fg;
        border = s.border;
      default:
        bg = t.muted;
        fg = t.fg2;
        border = Colors.transparent;
    }
    return Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 7),
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: border),
        borderRadius: Radiuses.r1,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(width: 5, height: 5, decoration: BoxDecoration(color: fg, shape: BoxShape.circle)),
            const SizedBox(width: 4),
          ],
          Text(label, style: AppType.badge.copyWith(color: fg)),
        ],
      ),
    );
  }
}

/// 更新状态徽标
class ReleaseBadge extends StatelessWidget {
  const ReleaseBadge(this.release, {super.key});

  final dynamic release;

  @override
  Widget build(BuildContext context) {
    final releasing = release.toString().endsWith('releasing');
    return AppBadge(releasing ? '更新中' : '已完结', tone: releasing ? 'releasing' : 'finished', dot: true);
  }
}

// ── 分段控件 ───────────────────────────────────────────
class SegItem<T> {
  const SegItem(this.label, this.value);
  final String label;
  final T value;
}

class AppSegmented<T> extends StatelessWidget {
  const AppSegmented({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
  });

  final List<SegItem<T>> items;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Container(
      height: 34,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: t.muted, borderRadius: Radiuses.r3),
      child: Row(
        children: [
          for (final item in items) ...[
            Expanded(
              child: Pressable(
                onTap: () => onChanged(item.value),
                builder: (context, hovered, pressed) {
                  final on = item.value == value;
                  // 不用 AnimatedContainer：隐式动画会在切换瞬间同时淡出/淡入两个底色，
                  // 看起来像闪一下；分段选中态应当是即时切换的
                  return Container(
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: on ? (t.isDark ? const Color(0xFF2A2A2F) : t.card) : Colors.transparent,
                      borderRadius: const BorderRadius.all(Radius.circular(7)),
                      boxShadow: on ? t.shadowSm : null,
                    ),
                    child: Text(
                      item.label,
                      style: AppType.btnSm.copyWith(color: on ? t.fg : t.mutedFg),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ── 筛选 chip ──────────────────────────────────────────
class AppChip extends StatelessWidget {
  const AppChip(this.label, {super.key, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Pressable(
      onTap: onTap,
      builder: (context, hovered, pressed) => AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 11),
        decoration: BoxDecoration(
          color: selected ? t.primary : (hovered ? t.muted : t.card),
          border: Border.all(color: selected ? t.primary : t.border),
          borderRadius: Radiuses.pill,
        ),
        child: Center(
          widthFactor: 1,
          child: Text(
            label,
            style: AppType.btnSm.copyWith(color: selected ? t.primaryFg : t.fg2),
          ),
        ),
      ),
    );
  }
}

// ── 进度条 ─────────────────────────────────────────────
class AppProgress extends StatelessWidget {
  const AppProgress({super.key, required this.value, this.thin = false});

  /// 0..1
  final double value;
  final bool thin;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return ClipRRect(
      borderRadius: Radiuses.pill,
      child: Container(
        height: thin ? 4 : 6,
        color: t.muted,
        alignment: Alignment.centerLeft,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: value.clamp(0, 1)),
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
          builder: (context, animated, _) => FractionallySizedBox(
            widthFactor: animated,
            child: Container(color: t.primary),
          ),
        ),
      ),
    );
  }
}

// ── 行 ─────────────────────────────────────────────────
class AppRow extends StatelessWidget {
  const AppRow({
    super.key,
    this.title,
    this.subtitle,
    this.value,
    this.leading,
    this.trailing,
    this.onTap,
    this.danger = false,
    this.tight = false,
    this.titleSize,
  });

  final String? title;
  final String? subtitle;
  final String? value;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool danger;
  final bool tight;
  final double? titleSize;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final content = Container(
      padding: EdgeInsets.symmetric(horizontal: Gaps.rowPadH, vertical: tight ? 10 : 12),
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 10)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (title != null)
                  Text(
                    title!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.listTitle.copyWith(
                      fontSize: titleSize ?? 16,
                      color: danger ? t.dangerText : t.fg,
                    ),
                  ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!, style: withTabular(AppType.sub).copyWith(color: t.mutedFg)),
                ],
              ],
            ),
          ),
          if (value != null) ...[
            const SizedBox(width: 10),
            Text(value!, style: withTabular(AppType.body).copyWith(fontSize: 14, color: t.fg)),
          ],
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    );

    if (onTap == null) return content;
    return Pressable(
      onTap: onTap,
      builder: (context, hovered, pressed) => AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        color: hovered ? t.muted : Colors.transparent,
        child: content,
      ),
    );
  }
}

/// 「标签 / 值」只读行
class AppKeyValueRow extends StatelessWidget {
  const AppKeyValueRow(this.label, this.value, {super.key, this.tight = false, this.emphasized = false});

  final String label;
  final String value;
  final bool tight;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: Gaps.rowPadH, vertical: tight ? 10 : 12),
      child: Row(
        children: [
          Expanded(child: Text(label, style: withTabular(AppType.sub).copyWith(color: t.mutedFg))),
          const SizedBox(width: 10),
          Text(
            value,
            style: withTabular(AppType.body).copyWith(
              fontSize: 14,
              fontWeight: emphasized ? FontWeight.w600 : FontWeight.w500,
              color: t.fg,
            ),
          ),
        ],
      ),
    );
  }
}

// ── 图标按钮 ───────────────────────────────────────────
class AppIconButton extends StatelessWidget {
  const AppIconButton(this.icon, {super.key, this.size = 20, this.onTap, this.tooltip});

  final IconData icon;
  final double size;
  final VoidCallback? onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final btn = Pressable(
      onTap: onTap,
      builder: (context, hovered, pressed) => AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: hovered ? t.muted : Colors.transparent,
          borderRadius: Radiuses.r2,
        ),
        child: Icon(icon, size: size, color: t.fg),
      ),
    );
    return tooltip == null ? btn : Tooltip(message: tooltip!, child: btn);
  }
}

// ── 分区标题 ───────────────────────────────────────────
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.count, this.actionLabel, this.onAction});

  final String title;
  final int? count;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 2, 2, 9),
      child: Row(
        children: [
          Text(title, style: AppType.secTitle.copyWith(color: t.mutedFg)),
          if (count != null) ...[
            const SizedBox(width: 8),
            Text('$count', style: withTabular(AppType.help).copyWith(fontSize: 11, color: t.mutedFg)),
          ],
          const Spacer(),
          if (actionLabel != null)
            Pressable(
              onTap: onAction,
              builder: (context, hovered, pressed) => Text(
                actionLabel!,
                style: AppType.btnSm.copyWith(
                  color: t.fg,
                  decoration: hovered ? TextDecoration.underline : null,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ── 空态 ───────────────────────────────────────────────
class AppEmpty extends StatelessWidget {
  const AppEmpty({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String description;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 52, 20, 52),
      child: Column(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: t.muted, borderRadius: Radiuses.r2),
            child: Icon(icon, size: 18, color: t.mutedFg),
          ),
          const SizedBox(height: 6),
          Text(title, textAlign: TextAlign.center, style: AppType.listTitle.copyWith(fontSize: 15, color: t.fg)),
          const SizedBox(height: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 240),
            child: Text(
              description,
              textAlign: TextAlign.center,
              style: AppType.sub.copyWith(color: t.mutedFg, height: 1.5),
            ),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 18),
            AppButton(actionLabel!, variant: BtnVariant.outline, small: true, onTap: onAction),
          ],
        ],
      ),
    );
  }
}

// ── 输入框 ─────────────────────────────────────────────
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.controller,
    this.placeholder,
    this.label,
    this.required = false,
    this.error,
    this.help,
    this.keyboardType,
    this.minLines = 1,
    this.maxLines = 1,
    this.autofocus = false,
    this.onChanged,
  });

  final TextEditingController controller;
  final String? placeholder;
  final String? label;
  final bool required;
  final String? error;
  final String? help;
  final TextInputType? keyboardType;
  final int minLines;
  final int maxLines;
  final bool autofocus;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final hasError = error != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Row(
            children: [
              Text(label!, style: AppType.label.copyWith(color: t.fg2, letterSpacing: 0.1)),
              if (required) Text('*', style: AppType.label.copyWith(color: t.dangerText)),
            ],
          ),
          const SizedBox(height: 6),
        ],
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          minLines: minLines,
          maxLines: maxLines,
          autofocus: autofocus,
          onChanged: onChanged,
          cursorColor: t.fg,
          style: AppType.body.copyWith(color: t.fg, height: 1.4),
          decoration: InputDecoration(
            isDense: true,
            filled: false,
            hintText: placeholder,
            hintStyle: AppType.body.copyWith(color: t.mutedFg),
            contentPadding: EdgeInsets.symmetric(horizontal: 11, vertical: maxLines > 1 ? 9 : 11),
            constraints: const BoxConstraints(minHeight: 36),
            enabledBorder: OutlineInputBorder(
              borderRadius: Radiuses.r2,
              borderSide: BorderSide(color: hasError ? t.danger : t.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: Radiuses.r2,
              borderSide: BorderSide(color: hasError ? t.danger : t.ring),
            ),
            border: OutlineInputBorder(
              borderRadius: Radiuses.r2,
              borderSide: BorderSide(color: hasError ? t.danger : t.border),
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 6),
          Text(error!, style: AppType.help.copyWith(color: t.dangerText)),
        ] else if (help != null) ...[
          const SizedBox(height: 6),
          Text(help!, style: AppType.help.copyWith(color: t.mutedFg)),
        ],
      ],
    );
  }
}

// ── 开关（shadcn：开启取 primary，不用系统绿） ─────────────
class AppSwitch extends StatelessWidget {
  const AppSwitch({super.key, required this.value, required this.onChanged, this.enabled = true});

  final bool value;
  final ValueChanged<bool> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: Pressable(
        enabled: enabled,
        onTap: () => onChanged(!value),
        builder: (context, hovered, pressed) => AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 40,
          height: 22,
          decoration: BoxDecoration(
            color: value ? t.primary : t.muted,
            borderRadius: Radiuses.pill,
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 180),
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              margin: const EdgeInsets.all(2),
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: t.card,
                shape: BoxShape.circle,
                boxShadow: const [BoxShadow(color: Color(0x2E000000), blurRadius: 2, offset: Offset(0, 1))],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── 底部弹层 ───────────────────────────────────────────
Future<T?> showAppSheet<T>(BuildContext context, Widget Function(BuildContext) builder) {
  final t = context.t;
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: t.card,
    isScrollControlled: true,
    useSafeArea: true,
    sheetAnimationStyle: const AnimationStyle(
      duration: Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      reverseDuration: Duration(milliseconds: 200),
      reverseCurve: Curves.easeInCubic,
    ),
    shape: const RoundedRectangleBorder(borderRadius: Radiuses.sheet),
    builder: (context) {
      final bottom = MediaQuery.viewPaddingOf(context).bottom;
      return Padding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 8 + bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 34,
                height: 4,
                margin: const EdgeInsets.only(top: 2, bottom: 14),
                decoration: BoxDecoration(color: context.t.border, borderRadius: Radiuses.pill),
              ),
            ),
            builder(context),
          ],
        ),
      );
    },
  );
}

/// 弹层里的操作行（描边分组）
class SheetActionRow extends StatelessWidget {
  const SheetActionRow(this.label, {super.key, this.icon, this.danger = false, this.onTap});

  final String label;
  final IconData? icon;
  final bool danger;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Pressable(
      onTap: onTap,
      builder: (context, hovered, pressed) => Container(
        color: hovered ? t.muted : Colors.transparent,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 17, color: danger ? t.dangerText : t.fg),
              const SizedBox(width: 12),
            ],
            Text(
              label,
              style: AppType.body.copyWith(fontSize: 15, color: danger ? t.dangerText : t.fg),
            ),
          ],
        ),
      ),
    );
  }
}

/// 确认对话框
Future<bool> showAppConfirm(
  BuildContext context, {
  required String title,
  required String message,
  String cancelLabel = '取消',
  required String confirmLabel,
  bool destructive = false,
}) async {
  final t = context.t;
  final result = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: title,
    barrierColor: Colors.black.withValues(alpha: t.isDark ? 0.66 : 0.42),
    transitionDuration: const Duration(milliseconds: 200),
    transitionBuilder: appDialogTransition,
    pageBuilder: (context, _, _) => Dialog(
      backgroundColor: context.t.card,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      shape: const RoundedRectangleBorder(
        borderRadius: Radiuses.r4,
        side: BorderSide(color: Colors.transparent),
      ),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 280),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          border: Border.all(color: context.t.border),
          borderRadius: Radiuses.r4,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppType.listTitle.copyWith(fontSize: 16, color: context.t.fg)),
            const SizedBox(height: 8),
            Text(message, style: AppType.sub.copyWith(color: context.t.mutedFg, height: 1.55)),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                AppButton(cancelLabel, variant: BtnVariant.outline, small: true, onTap: () => Navigator.pop(context, false)),
                const SizedBox(width: 8),
                AppButton(
                  confirmLabel,
                  variant: destructive ? BtnVariant.destructive : BtnVariant.primary,
                  small: true,
                  onTap: () => Navigator.pop(context, true),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  return result ?? false;
}

/// 单按钮提示框（导入/导出结果）
Future<void> showAppMessage(
  BuildContext context, {
  required String title,
  required String message,
}) async {
  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: title,
    barrierColor: Colors.black.withValues(alpha: context.t.isDark ? 0.66 : 0.42),
    transitionDuration: const Duration(milliseconds: 200),
    transitionBuilder: appDialogTransition,
    pageBuilder: (context, _, _) => Dialog(
      backgroundColor: context.t.card,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      shape: const RoundedRectangleBorder(borderRadius: Radiuses.r4),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 280),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          border: Border.all(color: context.t.border),
          borderRadius: Radiuses.r4,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppType.listTitle.copyWith(fontSize: 16, color: context.t.fg)),
            const SizedBox(height: 8),
            Text(message, style: AppType.sub.copyWith(color: context.t.mutedFg, height: 1.55)),
            const SizedBox(height: 18),
            Align(
              alignment: Alignment.centerRight,
              child: AppButton('好', small: true, onTap: () => Navigator.pop(context)),
            ),
          ],
        ),
      ),
    ),
  );
}

/// 对话框统一入场：0.96 → 1 缩放 + 淡入 + 6pt 上移
Widget appDialogTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondary,
  Widget child,
) {
  final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
  return FadeTransition(
    opacity: curved,
    child: SlideTransition(
      position: Tween(begin: const Offset(0, 0.03), end: Offset.zero).animate(curved),
      child: ScaleTransition(
        scale: Tween(begin: 0.96, end: 1.0).animate(curved),
        child: child,
      ),
    ),
  );
}
