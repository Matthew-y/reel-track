import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../theme/tokens.dart';
import '../ui/shell.dart';
import '../ui/widgets.dart';

class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = context.t;
    final watching = state.watching;
    final upcoming = state.upcoming;
    final planned = state.series.where((s) => s.watch == SeriesWatch.planned).toList();

    return AppPage(
      topBar: AppTopBar(
        title: '我的影视',
        actions: [
          AppIconButton(LucideIcons.search, tooltip: '搜索', onTap: state.openSearch),
          AppIconButton(LucideIcons.plus, size: 22, tooltip: '添加作品', onTap: () => state.openForm()),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 统计
          AppCard(
            child: IntrinsicHeight(
              child: Row(
                children: [
                  _StatCell(value: '${watching.length}', label: '正在追'),
                  _StatCell(value: '${state.plannedCount}', label: '待看'),
                  _StatCell(
                    value: '${state.series.where((s) => s.watch == SeriesWatch.completed).length}',
                    label: '剧集看完',
                  ),
                  _StatCell(value: '${state.movieSeen}', label: '电影已看', last: true),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 正在观看
          SectionHeader('正在观看', count: watching.length, actionLabel: '全部', onAction: () => state.switchTab(AppView.series)),
          AppCard(
            child: AppList(
              children: [
                for (final s in watching.take(3))
                  Pressable(
                    onTap: () => state.openSeries(s.id),
                    builder: (context, hovered, pressed) => AnimatedContainer(
                      duration: const Duration(milliseconds: 120),
                      color: hovered ? t.muted : Colors.transparent,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        s.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppType.listTitle.copyWith(color: t.fg),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    ReleaseBadge(s.release),
                                  ],
                                ),
                                const SizedBox(height: 7),
                                Row(
                                  children: [
                                    Expanded(child: AppProgress(value: s.percent / 100, thin: true)),
                                    const SizedBox(width: 9),
                                    Text(
                                      '${s.current}/${s.total}',
                                      style: withTabular(AppType.sub).copyWith(
                                        fontWeight: FontWeight.w500,
                                        color: t.fg,
                                        letterSpacing: -0.13,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(LucideIcons.chevronRight, size: 16, color: t.mutedFg),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 即将更新
          const SectionHeader('即将更新'),
          AppCard(
            child: AppList(
              children: [
                for (final s in upcoming.take(3))
                  AppRow(
                    tight: true,
                    title: s.title,
                    subtitle: '${s.kind.label} · 第 ${s.current} 集',
                    value: nextUpdateText(s, state.now),
                    onTap: () => state.openSeries(s.id),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 待看
          SectionHeader('待看', count: state.plannedCount, actionLabel: '全部', onAction: () => state.switchTab(AppView.movies)),
          AppCard(
            child: AppList(
              children: [
                for (final s in planned.take(2))
                  AppRow(
                    tight: true,
                    title: s.title,
                    subtitle: '${s.kind.label} · ${s.total} 集',
                    trailing: const AppBadge('待看', tone: 'planned'),
                    onTap: () => state.openSeries(s.id),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({required this.value, required this.label, this.last = false});

  final String value;
  final String label;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Expanded(
      child: Container(
        decoration: BoxDecoration(
          border: last ? null : Border(right: BorderSide(color: t.border)),
        ),
        padding: const EdgeInsets.fromLTRB(8, 13, 8, 12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(value, style: AppType.statNum.copyWith(color: t.fg)),
            const SizedBox(height: 3),
            Text(label, style: AppType.tab.copyWith(fontSize: 11, color: t.mutedFg)),
          ],
        ),
      ),
    );
  }
}
