import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../theme/tokens.dart';
import '../ui/shell.dart';
import '../ui/widgets.dart';

class SeriesView extends StatelessWidget {
  const SeriesView({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = context.t;

    bool pass(Series s) => switch (state.filter) {
          SeriesFilter.all => true,
          SeriesFilter.releasing => s.release == ReleaseState.releasing,
          SeriesFilter.finished => s.release == ReleaseState.finished,
        };

    final list = state.series.where((s) => s.kind == state.kind).toList();
    final watching = list.where((s) => s.watch == SeriesWatch.watching && pass(s)).toList();
    final planned = list.where((s) => s.watch == SeriesWatch.planned && pass(s)).toList();
    final done = list.where((s) => s.watch == SeriesWatch.completed && pass(s)).toList();
    final empty = watching.isEmpty && planned.isEmpty && done.isEmpty;

    return AppPage(
      topBar: AppTopBar(
        title: '追剧',
        actions: [AppIconButton(LucideIcons.plus, size: 22, tooltip: '添加作品', onTap: () => state.openForm())],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSegmented<MediaKind>(
            items: const [SegItem('动漫', MediaKind.anime), SegItem('美剧', MediaKind.tv)],
            value: state.kind,
            onChanged: state.setKind,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            children: [
              AppChip('全部', selected: state.filter == SeriesFilter.all, onTap: () => state.setFilter(SeriesFilter.all)),
              AppChip('更新中', selected: state.filter == SeriesFilter.releasing, onTap: () => state.setFilter(SeriesFilter.releasing)),
              AppChip('已完结', selected: state.filter == SeriesFilter.finished, onTap: () => state.setFilter(SeriesFilter.finished)),
            ],
          ),
          const SizedBox(height: 16),

          if (empty)
            AppCard(
              child: AppEmpty(
                icon: LucideIcons.inbox,
                title: '没有符合条件的作品',
                description: '当前的更新状态筛选下没有内容，换个条件试试。',
                actionLabel: '清除筛选',
                onAction: () => state.setFilter(SeriesFilter.all),
              ),
            ),

          if (watching.isNotEmpty) ...[
            SectionHeader('正在观看', count: watching.length),
            AppCard(
              child: AppList(children: [for (final s in watching) _WatchingRow(series: s)]),
            ),
            const SizedBox(height: 16),
          ],

          if (planned.isNotEmpty) ...[
            SectionHeader('待看', count: planned.length),
            AppCard(
              child: AppList(
                children: [
                  for (final s in planned)
                    AppRow(
                      tight: true,
                      title: s.title,
                      subtitle: '${s.total} 集 · ${s.release.label}',
                      trailing: Icon(LucideIcons.chevronRight, size: 16, color: t.mutedFg),
                      onTap: () => state.openSeries(s.id),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          if (done.isNotEmpty)
            AppCard(
              child: Column(
                children: [
                  AppRow(
                    title: '已看完',
                    titleSize: 16,
                    trailing: Row(
                      children: [
                        AppBadge('${done.length}'),
                        const SizedBox(width: 8),
                        AnimatedRotation(
                          turns: state.showDone ? 0.25 : 0,
                          duration: const Duration(milliseconds: 150),
                          child: Icon(LucideIcons.chevronRight, size: 16, color: t.mutedFg),
                        ),
                      ],
                    ),
                    onTap: state.toggleDone,
                  ),
                  if (state.showDone) ...[
                    Divider(height: 1, thickness: 1, color: t.border),
                    AppList(
                      children: [
                        for (final s in done)
                          AppRow(
                            tight: true,
                            title: s.title,
                            value: '${s.total} 集',
                            onTap: () => state.openSeries(s.id),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

class _WatchingRow extends StatelessWidget {
  const _WatchingRow({required this.series});

  final Series series;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final state = AppScope.of(context);
    return Pressable(
      onTap: () => state.openSeries(series.id),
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
                          series.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppType.listTitle.copyWith(color: t.fg),
                        ),
                      ),
                      const SizedBox(width: 6),
                      ReleaseBadge(series.release),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      Expanded(child: AppProgress(value: series.percent / 100, thin: true)),
                      const SizedBox(width: 9),
                      Text(
                        '${series.current}/${series.total}',
                        style: withTabular(AppType.sub).copyWith(
                          fontWeight: FontWeight.w500,
                          color: t.fg,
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
    );
  }
}
