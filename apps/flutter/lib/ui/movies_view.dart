import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../theme/tokens.dart';
import '../ui/shell.dart';
import '../ui/widgets.dart';

class MoviesView extends StatelessWidget {
  const MoviesView({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = context.t;
    final planned = state.movieFilter == MovieWatch.planned;
    final list = state.movies.where((m) => m.watch == state.movieFilter).toList();

    return AppPage(
      topBar: AppTopBar(
        title: '电影',
        actions: [AppIconButton(LucideIcons.plus, size: 22, tooltip: '添加作品', onTap: () => state.openForm())],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSegmented<MovieWatch>(
            items: const [SegItem('待看', MovieWatch.planned), SegItem('已看', MovieWatch.seen)],
            value: state.movieFilter,
            onChanged: state.setMovieFilter,
          ),
          const SizedBox(height: 16),
          if (list.isEmpty)
            AppCard(
              child: AppEmpty(
                icon: LucideIcons.film,
                title: planned ? '待看列表是空的' : '还没有看过的电影',
                description: planned ? '添加一部想看的电影，它会出现在这里。' : '标记为已看后，电影会归档到这里。',
                actionLabel: '添加电影',
                onAction: () => state.openForm(),
              ),
            )
          else
            AppCard(
              child: AppList(
                children: [
                  for (final m in list)
                    Pressable(
                      onTap: () => state.openMovie(m.id),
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
                                  Text(
                                    m.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppType.listTitle.copyWith(color: t.fg),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${m.year} · ${m.runtime} 分钟',
                                    style: withTabular(AppType.sub).copyWith(color: t.mutedFg),
                                  ),
                                ],
                              ),
                            ),
                            if (m.rating > 0) ...[
                              Icon(LucideIcons.star, size: 13, color: t.fg),
                              const SizedBox(width: 3),
                              Text(
                                m.rating.toStringAsFixed(1),
                                style: withTabular(AppType.sub).copyWith(
                                  fontWeight: FontWeight.w500,
                                  color: t.fg,
                                ),
                              ),
                            ],
                            const SizedBox(width: 10),
                            Icon(LucideIcons.chevronRight, size: 16, color: t.mutedFg),
                          ],
                        ),
                      ),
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
