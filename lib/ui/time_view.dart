import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../theme/tokens.dart';
import '../ui/shell.dart';
import '../ui/widgets.dart';

class TimeView extends StatelessWidget {
  const TimeView({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = context.t;

    return Column(
      children: [
        AppTopBar(
          title: '更新时间',
          small: true,
          leading: AppButton('取消', variant: BtnVariant.ghost, small: true, onTap: state.cancelTime),
          actions: [AppButton('完成', variant: BtnVariant.primary, small: true, onTap: state.confirmTime)],
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppCard(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    children: [
                      Text(
                        '${state.timeHour.toString().padLeft(2, '0')}:${state.timeMinute.toString().padLeft(2, '0')}',
                        style: withTabular(AppType.pageTitle).copyWith(fontSize: 32, color: t.fg),
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        height: 176,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            IgnorePointer(
                              child: Container(
                                height: 44,
                                decoration: BoxDecoration(
                                  border: Border.symmetric(
                                    horizontal: BorderSide(color: t.border),
                                  ),
                                ),
                              ),
                            ),
                            Row(
                              children: [
                                Expanded(child: _Wheel(count: 24, value: state.timeHour, onChanged: (v) => state.setTimeDraft(hour: v))),
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 2),
                                  child: Text(':', style: AppType.timeNum.copyWith(fontSize: 20, color: t.mutedFg)),
                                ),
                                Expanded(child: _Wheel(count: 60, value: state.timeMinute, onChanged: (v) => state.setTimeDraft(minute: v))),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const SectionHeader('每周更新日'),
                AppCard(
                  child: AppList(
                    children: [
                      for (var i = 1; i <= 7; i++)
                        AppRow(
                          tight: true,
                          title: weekNames[i - 1],
                          titleSize: 15,
                          trailing: state.timeWeekday == i
                              ? Icon(LucideIcons.check, size: 16, color: t.fg)
                              : const SizedBox(width: 16),
                          onTap: () => state.setTimeDraft(weekday: i),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text('用于「即将更新」排序与首页提醒，不影响观看进度。', style: AppType.help.copyWith(color: t.mutedFg)),
                const SizedBox(height: 4),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Wheel extends StatelessWidget {
  const _Wheel({required this.count, required this.value, required this.onChanged});

  final int count;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return CupertinoPicker(
      itemExtent: 44,
      scrollController: FixedExtentScrollController(initialItem: value),
      backgroundColor: Colors.transparent,
      selectionOverlay: const SizedBox.shrink(),
      onSelectedItemChanged: onChanged,
      children: [
        for (var i = 0; i < count; i++)
          Center(
            child: Text(
              i.toString().padLeft(2, '0'),
              style: AppType.timeNum.copyWith(
                color: i == value ? t.fg : t.mutedFg,
                fontWeight: i == value ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),
      ],
    );
  }
}
