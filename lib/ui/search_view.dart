import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../theme/tokens.dart';
import '../ui/widgets.dart';

class SearchView extends StatefulWidget {
  const SearchView({super.key});

  @override
  State<SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<SearchView> {
  late final TextEditingController _controller;
  late final FocusNode _focus;

  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    _controller = TextEditingController(text: AppScope.of(context).query);
    _focus = FocusNode();
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = context.t;
    final q = state.query.trim().toLowerCase();

    final anime = state.series.where((s) => s.kind == MediaKind.anime && s.title.toLowerCase().contains(q)).toList();
    final tv = state.series.where((s) => s.kind == MediaKind.tv && s.title.toLowerCase().contains(q)).toList();
    final movies = state.movies.where((m) => m.title.toLowerCase().contains(q)).toList();
    final hasQuery = q.isNotEmpty;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  height: 38,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: t.bg,
                    border: Border.all(color: _focus.hasFocus ? t.ring : t.border),
                    borderRadius: Radiuses.r2,
                  ),
                  child: Row(
                    children: [
                      Icon(LucideIcons.search, size: 17, color: t.mutedFg),
                      const SizedBox(width: 6),
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          focusNode: _focus,
                          onChanged: state.setQuery,
                          style: AppType.body.copyWith(fontSize: 15, color: t.fg, height: 1.2),
                          cursorColor: t.fg,
                          decoration: InputDecoration(
                            isDense: true,
                            border: InputBorder.none,
                            hintText: '搜索作品名称',
                            hintStyle: AppType.body.copyWith(fontSize: 15, color: t.mutedFg),
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ),
                      if (hasQuery)
                        Pressable(
                          onTap: () {
                            _controller.clear();
                            state.setQuery('');
                            _focus.requestFocus();
                          },
                          builder: (context, hovered, pressed) => Container(
                            width: 22,
                            height: 22,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: hovered ? t.mutedHover : t.muted,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(LucideIcons.x, size: 13, color: hovered ? t.fg : t.mutedFg),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              AppButton('取消', variant: BtnVariant.ghost, small: true, onTap: state.closeSearch),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!hasQuery)
                  AppEmpty(
                    icon: LucideIcons.search,
                    title: '输入作品名称开始搜索',
                    description: '动漫、美剧与电影一起搜，按标题匹配。',
                  )
                else if (anime.isEmpty && tv.isEmpty && movies.isEmpty)
                  AppEmpty(
                    icon: LucideIcons.inbox,
                    title: '没有找到「${state.query.trim()}」',
                    description: '换个关键词，或检查作品名称是否完整。',
                  )
                else ...[
                  if (anime.isNotEmpty) _group(state, '动漫', anime),
                  if (tv.isNotEmpty) _group(state, '美剧', tv),
                  if (movies.isNotEmpty) _movieGroup(state, movies),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _group(AppState state, String label, List<Series> list) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(label, count: list.length),
          AppCard(
            child: AppList(
              children: [
                for (final s in list)
                  AppRow(
                    tight: true,
                    title: s.title,
                    subtitle: '${s.kind.label} · ${s.year} · ${s.total} 集',
                    trailing: Icon(LucideIcons.chevronRight, size: 16, color: context.t.mutedFg),
                    onTap: () => state.openSeries(s.id),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _movieGroup(AppState state, List<Movie> list) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader('电影', count: list.length),
          AppCard(
            child: AppList(
              children: [
                for (final m in list)
                  AppRow(
                    tight: true,
                    title: m.title,
                    subtitle: '电影 · ${m.year} · ${m.runtime} 分钟',
                    trailing: Icon(LucideIcons.chevronRight, size: 16, color: context.t.mutedFg),
                    onTap: () => state.openMovie(m.id),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
