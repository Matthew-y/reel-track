import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../theme/tokens.dart';
import '../ui/shell.dart';
import '../ui/widgets.dart';

class DetailView extends StatelessWidget {
  const DetailView({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final series = state.seriesById(state.detailId);
    final movie = state.movieById(state.detailId);

    if (series == null && movie == null) {
      return AppPage(
        topBar: AppTopBar(title: '详情', small: true),
        child: const SizedBox.shrink(),
      );
    }

    final title = series?.title ?? movie!.title;
    return AppPage(
      topBar: AppTopBar(
        title: title,
        small: true,
        leading: AppIconButton(LucideIcons.chevronLeft, tooltip: '返回', onTap: state.back),
        actions: [
          AppIconButton(
            LucideIcons.ellipsis,
            tooltip: '更多操作',
            onTap: () => _showActions(context, state, series, movie),
          ),
        ],
      ),
      child: series != null ? _SeriesBody(series: series) : _MovieBody(movie: movie!),
    );
  }

  Future<void> _showActions(BuildContext context, AppState state, Series? series, Movie? movie) async {
    final isMovie = movie != null;
    final id = series?.id ?? movie!.id;

    await showAppSheet(context, (sheetContext) {
      final t = sheetContext.t;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              isMovie ? movie.title : (series?.title ?? ''),
              textAlign: TextAlign.center,
              style: AppType.btnSm.copyWith(color: t.mutedFg, fontSize: 13),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: t.border),
              borderRadius: Radiuses.r3,
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                SheetActionRow('编辑信息', icon: LucideIcons.pencil, onTap: () {
                  Navigator.pop(sheetContext);
                  state.openForm(seriesId: isMovie ? null : id, movieId: isMovie ? id : null);
                }),
                Divider(height: 1, thickness: 1, color: t.border),
                if (isMovie)
                  SheetActionRow(
                    movie.watch == MovieWatch.planned ? '标记为已看' : '移回待看',
                    icon: LucideIcons.check,
                    onTap: () {
                      Navigator.pop(sheetContext);
                      state.setMovieWatch(id, movie.watch == MovieWatch.planned ? MovieWatch.seen : MovieWatch.planned);
                    },
                  )
                else
                  SheetActionRow(
                    series!.watch == SeriesWatch.completed ? '已看完' : '标记为已看完',
                    icon: LucideIcons.check,
                    onTap: () async {
                      Navigator.pop(sheetContext);
                      if (series.watch == SeriesWatch.completed) return;
                      final ok = await showAppConfirm(
                        context,
                        title: '标记为已看完？',
                        message: '《${series.title}》会移到「已看完」，进度更新为 ${series.total} / ${series.total} 集。',
                        confirmLabel: '确认',
                      );
                      if (ok) state.markCompleted(series.id);
                    },
                  ),
                Divider(height: 1, thickness: 1, color: t.border),
                SheetActionRow(
                  '删除作品',
                  icon: LucideIcons.trash2,
                  danger: true,
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    await _confirmDelete(context, state, id, title: isMovie ? movie.title : series!.title, isMovie: isMovie);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          AppButton('取消', variant: BtnVariant.outline, block: true, onTap: () => Navigator.pop(sheetContext)),
        ],
      );
    });
  }
}

Future<void> _confirmDelete(
  BuildContext context,
  AppState state,
  String id, {
  required String title,
  required bool isMovie,
}) async {
  final ok = await showAppConfirm(
    context,
    title: '删除《$title》？',
    message: '删除后无法恢复，观看进度与更新时间也会一起清除。',
    confirmLabel: '删除',
    destructive: true,
  );
  if (ok) state.deleteItem(id, isMovie: isMovie);
}

class _SeriesBody extends StatelessWidget {
  const _SeriesBody({required this.series});

  final Series series;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = context.t;
    final done = series.watch == SeriesWatch.completed;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AppBadge(series.kind.label, tone: 'outline'),
                  const SizedBox(width: 6),
                  ReleaseBadge(series.release),
                  const Spacer(),
                  Text('${series.year}', style: withTabular(AppType.sub).copyWith(color: t.mutedFg)),
                ],
              ),
              const SizedBox(height: 10),
              Text(series.title, style: AppType.detailTitle.copyWith(color: t.fg)),
              const SizedBox(height: 6),
              Text('共 ${series.total} 集', style: withTabular(AppType.sub).copyWith(color: t.mutedFg)),
            ],
          ),
        ),
        const SizedBox(height: 14),

        AppCard(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('观看状态', style: AppType.label.copyWith(color: t.mutedFg)),
              const SizedBox(height: 11),
              AppSegmented<SeriesWatch>(
                items: const [
                  SegItem('待看', SeriesWatch.planned),
                  SegItem('正在追', SeriesWatch.watching),
                  SegItem('已看完', SeriesWatch.completed),
                ],
                value: series.watch,
                onChanged: (value) async {
                  if (value == SeriesWatch.completed && series.watch != SeriesWatch.completed) {
                    final ok = await showAppConfirm(
                      context,
                      title: '标记为已看完？',
                      message: '《${series.title}》会移到「已看完」，进度更新为 ${series.total} / ${series.total} 集。',
                      confirmLabel: '确认',
                    );
                    if (ok) state.markCompleted(series.id);
                    return;
                  }
                  if (value == SeriesWatch.watching && series.watch == SeriesWatch.completed) {
                    state.moveBackToWatching(series.id);
                    return;
                  }
                  state.setWatch(value);
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        AppCard(
          padding: const EdgeInsets.all(15),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(child: Text('观看进度', style: AppType.label.copyWith(color: t.mutedFg))),
                  Text('${series.percent}%', style: withTabular(AppType.sub).copyWith(fontWeight: FontWeight.w500, color: t.fg)),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _StepButton(
                    icon: LucideIcons.minus,
                    enabled: series.current > 0,
                    onTap: () => state.bump(-1),
                  ),
                  const SizedBox(width: 18),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      // 集数变化时向上滑入淡出，避免生硬跳变
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        transitionBuilder: (child, animation) => FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween(begin: const Offset(0, 0.18), end: Offset.zero).animate(animation),
                            child: child,
                          ),
                        ),
                        child: Text(
                          '${series.current}',
                          key: ValueKey(series.current),
                          style: AppType.bigNum.copyWith(color: t.fg),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '/ ${series.total}',
                        style: withTabular(AppType.listTitle).copyWith(fontSize: 16, color: t.mutedFg),
                      ),
                    ],
                  ),
                  const SizedBox(width: 18),
                  _StepButton(
                    icon: LucideIcons.plus,
                    enabled: series.current < series.total,
                    onTap: () => state.bump(1),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              AppProgress(value: series.percent / 100),
            ],
          ),
        ),
        const SizedBox(height: 14),

        const Padding(
          padding: EdgeInsets.fromLTRB(2, 2, 2, 0),
          child: SectionHeader('更新信息'),
        ),
        AppCard(
          child: AppList(
            children: [
              AppKeyValueRow('更新状态', series.release.label),
              AppKeyValueRow('总集数', '${series.total} 集'),
              if (series.weekday != null) ...[
                AppKeyValueRow('更新时间', '${weekNames[series.weekday! - 1]} · ${series.time}'),
                AppKeyValueRow('下次更新', nextUpdateText(series, state.now), emphasized: true),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        AppButton(
          done ? '已看完' : '标记为已看完',
          variant: BtnVariant.primary,
          block: true,
          enabled: !done,
          onTap: () async {
            final ok = await showAppConfirm(
              context,
              title: '标记为已看完？',
              message: '《${series.title}》会移到「已看完」，进度更新为 ${series.total} / ${series.total} 集。',
              confirmLabel: '确认',
            );
            if (ok) state.markCompleted(series.id);
          },
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: AppButton('编辑信息', icon: LucideIcons.pencil, variant: BtnVariant.outline, onTap: () => state.openForm(seriesId: series.id)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AppButton(
                '删除',
                icon: LucideIcons.trash2,
                variant: BtnVariant.dangerOutline,
                onTap: () => _confirmDelete(context, state, series.id, title: series.title, isMovie: false),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
      ],
    );
  }
}

class _MovieBody extends StatelessWidget {
  const _MovieBody({required this.movie});

  final Movie movie;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = context.t;
    final seen = movie.watch == MovieWatch.seen;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const AppBadge('电影', tone: 'outline'),
                  const SizedBox(width: 6),
                  Text('${movie.year}', style: withTabular(AppType.sub).copyWith(color: t.mutedFg)),
                ],
              ),
              const SizedBox(height: 10),
              Text(movie.title, style: AppType.detailTitle.copyWith(color: t.fg)),
            ],
          ),
        ),
        const SizedBox(height: 14),

        AppCard(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('观看状态', style: AppType.label.copyWith(color: t.mutedFg)),
              const SizedBox(height: 12),
              AppSegmented<MovieWatch>(
                items: const [SegItem('待看', MovieWatch.planned), SegItem('已看', MovieWatch.seen)],
                value: movie.watch,
                onChanged: (value) => state.setMovieWatch(movie.id, value),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        AppCard(
          child: AppList(
            children: [
              AppKeyValueRow('上映年份', '${movie.year}'),
              AppKeyValueRow('时长', '${movie.runtime} 分钟'),
              AppKeyValueRow('我的评分', movie.rating > 0 ? movie.rating.toStringAsFixed(1) : '未评分'),
            ],
          ),
        ),
        const SizedBox(height: 14),

        AppButton(
          seen ? '移回待看' : '标记为已看',
          variant: seen ? BtnVariant.outline : BtnVariant.primary,
          block: true,
          onTap: () => state.setMovieWatch(movie.id, seen ? MovieWatch.planned : MovieWatch.seen),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: AppButton('编辑信息', icon: LucideIcons.pencil, variant: BtnVariant.outline, onTap: () => state.openForm(movieId: movie.id)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AppButton(
                '删除',
                icon: LucideIcons.trash2,
                variant: BtnVariant.dangerOutline,
                onTap: () => _confirmDelete(context, state, movie.id, title: movie.title, isMovie: true),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.enabled, required this.onTap});

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Opacity(
      opacity: enabled ? 1 : 0.35,
      child: Pressable(
        enabled: enabled,
        onTap: onTap,
        builder: (context, hovered, pressed) => AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 42,
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: hovered ? t.muted : t.card,
            border: Border.all(color: t.border),
            borderRadius: Radiuses.r2,
          ),
          child: Icon(icon, size: 18, color: t.fg),
        ),
      ),
    );
  }
}
