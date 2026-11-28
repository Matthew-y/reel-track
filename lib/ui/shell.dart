import 'package:animations/animations.dart';
import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../theme/tokens.dart';
import 'widgets.dart';

import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'detail_view.dart';
import 'form_view.dart';
import 'home_view.dart';
import 'movies_view.dart';
import 'profile_view.dart';
import 'search_view.dart';
import 'series_view.dart';
import 'time_view.dart';

/// 顶栏：大标题 / 小标题 + 左右动作
class AppTopBar extends StatelessWidget {
  const AppTopBar({
    super.key,
    required this.title,
    this.small = false,
    this.leading,
    this.actions = const [],
  });

  final String title;
  final bool small;
  final Widget? leading;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 4)],
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: (small ? AppType.listTitle : AppType.pageTitle).copyWith(
                color: t.fg,
              ),
            ),
          ),
          if (actions.isNotEmpty) ...[
            const SizedBox(width: 8),
            Row(mainAxisSize: MainAxisSize.min, children: actions),
          ],
        ],
      ),
    );
  }
}

/// 页面骨架：顶栏 + 可滚动内容（左右 16，下 24）
class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    required this.topBar,
    required this.child,
    this.padded = true,
  });

  final Widget topBar;
  final Widget child;
  final bool padded;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        topBar,
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              padded ? 16 : 0,
              2,
              padded ? 16 : 0,
              24,
            ),
            child: child,
          ),
        ),
      ],
    );
  }
}

/// 手机 / 平板 / 桌面统一：内容最大宽 560 居中，外围用 bg-subtle
class AppShell extends StatelessWidget {
  const AppShell({super.key});

  static const double maxContentWidth = 560;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = context.t;
    final wide = MediaQuery.sizeOf(context).width > maxContentWidth + 120;

    // 安卓系统返回：二级页面回上一级，根级 Tab 才允许退出
    return PopScope(
      canPop: !_canSystemBack(state),
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleSystemBack(state);
      },
      child: Scaffold(
        backgroundColor: wide ? t.bgSubtle : t.bgSubtle,
        body: Stack(
          children: [
            Center(
              child: Container(
                width: wide ? maxContentWidth : double.infinity,
                decoration: wide
                    ? BoxDecoration(
                        color: t.bgSubtle,
                        border: Border.symmetric(
                          vertical: BorderSide(color: t.border),
                        ),
                      )
                    : null,
                // 顶部让出状态栏 / 刘海，底部由 Tab bar 自己处理安全区
                child: SafeArea(
                  bottom: false,
                  child: Column(
                    children: [
                      Expanded(
                        child: PageTransitionSwitcher(
                          duration: const Duration(milliseconds: 260),
                          reverse: state.direction == NavDirection.back,
                          transitionBuilder: (child, primary, secondary) {
                            // 切 Tab 用淡入穿透；进出页面用水平位移，进入从右、返回从左
                            if (state.direction == NavDirection.tab) {
                              return FadeThroughTransition(
                                animation: primary,
                                secondaryAnimation: secondary,
                                fillColor: Colors.transparent,
                                child: child,
                              );
                            }
                            return SharedAxisTransition(
                              animation: primary,
                              secondaryAnimation: secondary,
                              transitionType:
                                  SharedAxisTransitionType.horizontal,
                              fillColor: Colors.transparent,
                              child: child,
                            );
                          },
                          child: KeyedSubtree(
                            key: ValueKey(_viewKey(state)),
                            child: state.view == AppView.time
                                ? _timeHost(context)
                                : _body(context),
                          ),
                        ),
                      ),
                      if (_showsTabBar(state.view)) _TabBar(state: state),
                    ],
                  ),
                ),
              ),
            ),
            _ToastLayer(message: state.toast),
          ],
        ),
      ),
    );
  }

  /// 是否处于「有上一级可以回」的二级页面
  bool _canSystemBack(AppState state) => switch (state.view) {
    AppView.detail || AppView.form || AppView.time || AppView.search => true,
    _ => false,
  };

  void _handleSystemBack(AppState state) {
    switch (state.view) {
      case AppView.detail:
        state.back();
      case AppView.form:
        state.closeForm();
      case AppView.time:
        // 更新时间是表单里的一层，返回只取消这次编辑
        state.cancelTime();
      case AppView.search:
        state.closeSearch();
      default:
        break;
    }
  }

  String _viewKey(AppState state) =>
      '${state.view.name}-${state.detailId ?? ''}-${state.isEditing}';

  bool _showsTabBar(AppView view) =>
      view == AppView.home ||
      view == AppView.series ||
      view == AppView.movies ||
      view == AppView.profile;

  Widget _timeHost(BuildContext context) => _viewFor(context, AppView.time);

  Widget _body(BuildContext context) =>
      _viewFor(context, AppScope.of(context).view);

  Widget _viewFor(BuildContext context, AppView view) {
    switch (view) {
      case AppView.home:
        return const HomeView();
      case AppView.series:
        return const SeriesView();
      case AppView.movies:
        return const MoviesView();
      case AppView.profile:
        return const ProfileView();
      case AppView.detail:
        return const DetailView();
      case AppView.form:
        return const FormView();
      case AppView.search:
        return const SearchView();
      case AppView.time:
        return const TimeView();
    }
  }
}

class _TabBar extends StatelessWidget {
  const _TabBar({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final tabs = [
      (AppView.home, '首页', LucideIcons.house),
      (AppView.series, '追剧', LucideIcons.tv),
      (AppView.movies, '电影', LucideIcons.film),
      (AppView.profile, '我的', LucideIcons.user),
    ];
    final active = state.view;

    return Container(
      decoration: BoxDecoration(
        color: t.card,
        border: Border(top: BorderSide(color: t.border)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (final (view, label, icon) in tabs)
              Expanded(
                child: Pressable(
                  onTap: () => state.switchTab(view),
                  builder: (context, hovered, pressed) {
                    final on = view == active;
                    return TweenAnimationBuilder<double>(
                      tween: Tween(end: on ? 1 : 0),
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOut,
                      builder: (context, k, _) => SizedBox(
                        height: 52,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // 只做颜色过渡，尺寸保持不变（避免选中项图标变大）
                            Icon(
                              icon,
                              size: 20,
                              color: Color.lerp(t.mutedFg, t.fg, k),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              label,
                              style: AppType.tab.copyWith(
                                color: Color.lerp(t.mutedFg, t.fg, k),
                                fontWeight: k > 0.5
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ToastLayer extends StatelessWidget {
  const _ToastLayer({required this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 16,
      right: 16,
      bottom: 62 + MediaQuery.viewPaddingOf(context).bottom + 12,
      child: IgnorePointer(
        ignoring: message == null,
        child: AnimatedSlide(
          offset: message == null ? const Offset(0, 0.14) : Offset.zero,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          child: AnimatedOpacity(
            opacity: message == null ? 0 : 1,
            duration: const Duration(milliseconds: 180),
            child: _Toast(message: message ?? ''),
          ),
        ),
      ),
    );
  }
}

class _Toast extends StatelessWidget {
  const _Toast({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: t.primary,
        borderRadius: Radiuses.r3,
        boxShadow: t.shadowMd,
      ),
      child: Row(
        children: [
          Icon(Icons.check, size: 15, color: t.primaryFg),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: AppType.sub.copyWith(
                color: t.primaryFg,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
