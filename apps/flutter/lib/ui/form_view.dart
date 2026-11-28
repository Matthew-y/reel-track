import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../theme/tokens.dart';
import '../ui/shell.dart';
import '../ui/widgets.dart';

class FormView extends StatefulWidget {
  const FormView({super.key});

  @override
  State<FormView> createState() => _FormViewState();
}

class _FormViewState extends State<FormView> {
  late final TextEditingController _title;
  late final TextEditingController _year;
  late final TextEditingController _total;
  late final TextEditingController _current;
  late final TextEditingController _runtime;
  late final TextEditingController _rating;
  late final TextEditingController _note;

  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    final d = AppScope.of(context).draft!;
    _title = TextEditingController(text: d.title);
    _year = TextEditingController(text: d.year);
    _total = TextEditingController(text: d.total);
    _current = TextEditingController(text: d.current);
    _runtime = TextEditingController(text: d.runtime);
    _rating = TextEditingController(text: d.rating);
    _note = TextEditingController(text: d.note);
  }

  @override
  void dispose() {
    for (final c in [_title, _year, _total, _current, _runtime, _rating, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final d = state.draft;
    if (d == null) return const SizedBox.shrink();
    final t = context.t;

    return Column(
      children: [
        AppTopBar(
          title: state.isEditing ? '编辑作品' : '添加作品',
          small: true,
          leading: AppButton('取消', variant: BtnVariant.ghost, small: true, onTap: state.closeForm),
          actions: [
            AppButton(
              '保存',
              variant: BtnVariant.primary,
              small: true,
              enabled: state.canSave,
              onTap: state.save,
            ),
          ],
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  controller: _title,
                  label: '作品名称',
                  required: true,
                  placeholder: '输入名称',
                  error: d.touched && d.title.trim().isEmpty ? '请填写作品名称后保存' : null,
                  onChanged: (v) => state.updateDraft((draft) => draft.title = v),
                ),
                const SizedBox(height: 15),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('类型', style: AppType.label.copyWith(color: t.fg2, letterSpacing: 0.1)),
                    const SizedBox(height: 6),
                    AppSegmented<MediaKind>(
                      items: const [
                        SegItem('动漫', MediaKind.anime),
                        SegItem('美剧', MediaKind.tv),
                        SegItem('电影', MediaKind.movie),
                      ],
                      value: d.kind,
                      onChanged: (v) => state.updateDraft((draft) => draft.kind = v),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                AppTextField(
                  controller: _year,
                  label: '上映年份',
                  placeholder: '例如 2024',
                  keyboardType: TextInputType.number,
                  onChanged: (v) => state.updateDraft((draft) => draft.year = v),
                ),
                const SizedBox(height: 15),

                if (d.kind == MediaKind.movie) ...[
                  _SectionLabel('电影信息', top: 0),
                  const SizedBox(height: 15),
                  AppTextField(
                    controller: _runtime,
                    label: '时长（分钟）',
                    placeholder: '例如 166',
                    keyboardType: TextInputType.number,
                    onChanged: (v) => state.updateDraft((draft) => draft.runtime = v),
                  ),
                  const SizedBox(height: 15),
                  AppTextField(
                    controller: _rating,
                    label: '个人评分（可选）',
                    placeholder: '0 – 5',
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (v) => state.updateDraft((draft) => draft.rating = v),
                  ),
                  const SizedBox(height: 15),
                ] else ...[
                  _SectionLabel('剧集信息', top: 0),
                  const SizedBox(height: 15),
                  AppTextField(
                    controller: _total,
                    label: '总集数',
                    placeholder: '例如 24',
                    keyboardType: TextInputType.number,
                    onChanged: (v) => state.updateDraft((draft) => draft.total = v),
                  ),
                  const SizedBox(height: 15),
                  AppTextField(
                    controller: _current,
                    label: '已观看',
                    placeholder: '0',
                    keyboardType: TextInputType.number,
                    onChanged: (v) => state.updateDraft((draft) => draft.current = v),
                  ),
                  const SizedBox(height: 15),
                  _WatchSelect(
                    value: d.watch,
                    onChanged: (v) => state.updateDraft((draft) => draft.watch = v),
                  ),
                  const SizedBox(height: 15),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('作品更新状态', style: AppType.label.copyWith(color: t.fg2, letterSpacing: 0.1)),
                      const SizedBox(height: 6),
                      AppSegmented<ReleaseState>(
                        items: const [
                          SegItem('更新中', ReleaseState.releasing),
                          SegItem('已完结', ReleaseState.finished),
                        ],
                        value: d.release,
                        onChanged: (v) => state.updateDraft((draft) => draft.release = v),
                      ),
                    ],
                  ),
                  const SizedBox(height: 15),
                  if (d.release == ReleaseState.releasing)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('更新时间', style: AppType.label.copyWith(color: t.fg2, letterSpacing: 0.1)),
                        const SizedBox(height: 6),
                        Pressable(
                          onTap: state.openTime,
                          builder: (context, hovered, pressed) => Container(
                            height: 36,
                            padding: const EdgeInsets.symmetric(horizontal: 11),
                            decoration: BoxDecoration(
                              color: hovered ? t.muted : t.bg,
                              border: Border.all(color: t.border),
                              borderRadius: Radiuses.r2,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${weekNames[d.weekday - 1]} · ${d.time}',
                                    style: withTabular(AppType.body).copyWith(color: t.fg, fontWeight: FontWeight.w500),
                                  ),
                                ),
                                Icon(LucideIcons.chevronRight, size: 16, color: t.mutedFg),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text('每周更新，用于「即将更新」排序', style: AppType.help.copyWith(color: t.mutedFg)),
                      ],
                    )
                  else
                    Text('已完结的作品不需要设置更新时间。', style: AppType.help.copyWith(color: t.mutedFg)),
                  const SizedBox(height: 15),
                ],

                AppTextField(
                  controller: _note,
                  label: '备注',
                  placeholder: '可选',
                  minLines: 3,
                  maxLines: 5,
                  onChanged: (v) => state.updateDraft((draft) => draft.note = v),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text, {this.top = 0});

  final String text;
  final double top;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Padding(
      padding: EdgeInsets.only(top: top, bottom: 0),
      child: Row(
        children: [
          Text(
            text,
            style: AppType.help.copyWith(
              color: t.mutedFg,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.7,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

/// 个人观看状态：自绘下拉，宽度与输入框一致
class _WatchSelect extends StatelessWidget {
  const _WatchSelect({required this.value, required this.onChanged});

  final SeriesWatch value;
  final ValueChanged<SeriesWatch> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('个人观看状态', style: AppType.label.copyWith(color: t.fg2, letterSpacing: 0.1)),
        const SizedBox(height: 6),
        PopupMenuButton<SeriesWatch>(
          tooltip: '',
          color: t.card,
          shape: RoundedRectangleBorder(borderRadius: Radiuses.r2, side: BorderSide(color: t.border)),
          onSelected: onChanged,
          itemBuilder: (context) => [
            for (final w in SeriesWatch.values)
              PopupMenuItem<SeriesWatch>(
                value: w,
                height: 40,
                child: Text(w.label, style: AppType.body.copyWith(color: t.fg)),
              ),
          ],
          child: Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 11),
            decoration: BoxDecoration(
              border: Border.all(color: t.border),
              borderRadius: Radiuses.r2,
            ),
            child: Row(
              children: [
                Expanded(child: Text(value.label, style: AppType.body.copyWith(color: t.fg))),
                Icon(LucideIcons.chevronDown, size: 15, color: t.mutedFg),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
