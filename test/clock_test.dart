import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:reeltrack_flutter/data/app_state.dart';
import 'package:reeltrack_flutter/data/models.dart';

/// 「今天 / 明天 / 后天」必须来自真实时间，而不是写死的周四
void main() {
  // 2026-11-26 是周四
  final thursdayNoon = DateTime(2026, 11, 26, 12);

  Series show({int weekday = 4, String time = '21:30'}) => Series(
        id: 'x',
        kind: MediaKind.tv,
        title: '测试剧',
        year: 2026,
        total: 10,
        current: 1,
        watch: SeriesWatch.watching,
        release: ReleaseState.releasing,
        weekday: weekday,
        time: time,
      );

  test('今天时间未到 → 今天', () {
    expect(nextUpdateText(show(), thursdayNoon), '今天 21:30');
  });

  test('今天时间已过 → 顺延到下周', () {
    final lateNight = DateTime(2026, 11, 26, 22);
    expect(nextUpdateText(show(), lateNight), '周四 21:30');
  });

  test('明天 / 后天 / 周内其它天', () {
    expect(nextUpdateText(show(weekday: 5), thursdayNoon), '明天 21:30');
    expect(nextUpdateText(show(weekday: 6), thursdayNoon), '后天 21:30');
    expect(nextUpdateText(show(weekday: 1), thursdayNoon), '周一 21:30');
  });

  test('已完结的作品没有下次更新', () {
    final finished = show().copyWith(release: ReleaseState.finished, weekday: () => null, time: () => null);
    expect(nextUpdateText(finished, thursdayNoon), '');
  });

  test('首页按真实时刻排序，今天的排在明天之前', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final state = AppState(prefs, now: () => thursdayNoon);
    final order = state.upcoming.map((s) => s.title).toList();

    // 周四 21:30（今天）→ 周五 20:00（明天）→ 周六 22:00（后天）→ 周一 21:00
    expect(order.take(4).toList(), ['熊家餐馆 第三季', '葬送的芙莉莲', '药屋少女的呢喃', '最后生还者 第二季']);
  });

  test('换一天（周六）后文案随之改变，证明没有写死周几', () {
    final saturday = DateTime(2026, 11, 28, 12); // 2026-11-28 是周六
    expect(nextUpdateText(show(weekday: 5, time: '20:00'), saturday), '周五 20:00');
    expect(nextUpdateText(show(weekday: 6, time: '22:00'), saturday), '今天 22:00');
    expect(nextUpdateText(show(weekday: 7, time: '21:00'), saturday), '明天 21:00');
    expect(nextUpdateText(show(weekday: 1, time: '21:00'), saturday), '后天 21:00');
  });

  test('跨过零点后文案自动切换', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    var clock = DateTime(2026, 11, 26, 23, 59);
    final state = AppState(prefs, now: () => clock);
    final frieren = state.series.firstWhere((s) => s.id == 'frieren');
    expect(nextUpdateText(frieren, state.now), '明天 20:00');

    clock = DateTime(2026, 11, 27, 0, 1);
    expect(nextUpdateText(frieren, state.now), '今天 20:00');
  });
}
