import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:reeltrack_flutter/data/app_state.dart';
import 'package:reeltrack_flutter/data/backup.dart';
import 'package:reeltrack_flutter/data/models.dart';

void main() {
  Future<AppState> makeState() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    return AppState(prefs, now: () => DateTime(2026, 11, 26, 12));
  }

  test('导出结构与 iOS 版一致（airTime / 版本 / 秒级时间戳）', () async {
    final state = await makeState();
    final map = jsonDecode(state.exportBackup()) as Map<String, dynamic>;

    expect(map.keys, containsAll(['app', 'version', 'exportedAt', 'series', 'movies']));
    expect(map['app'], 'ReelTrack');
    expect(map['version'], 1);

    // Swift 的 .iso8601 不接受小数秒
    final exportedAt = map['exportedAt'] as String;
    expect(RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z$').hasMatch(exportedAt), isTrue,
        reason: '时间戳带了毫秒：$exportedAt');

    final series = (map['series'] as List).cast<Map<String, dynamic>>();
    final first = series.first;
    expect(first.keys, containsAll(['id', 'kind', 'title', 'year', 'total', 'current', 'watch', 'release', 'weekday', 'airTime', 'note']));
    expect(first.containsKey('time'), isFalse, reason: '剧集时间字段必须叫 airTime');

    final movies = (map['movies'] as List).cast<Map<String, dynamic>>();
    expect(movies.first.keys, containsAll(['id', 'title', 'year', 'runtime', 'watch', 'rating', 'note']));
  });

  test('能读取 iOS 版导出的备份（同构 JSON）', () async {
    final state = await makeState();
    // 字段顺序、airTime、iso8601 都与 Swift 输出一致
    const raw = '''
{
  "app" : "ReelTrack",
  "exportedAt" : "2026-11-24T11:51:57Z",
  "movies" : [
    { "id" : "dune2", "note" : "", "rating" : 0, "runtime" : 166, "title" : "沙丘：第二部", "watch" : "planned", "year" : 2024 }
  ],
  "series" : [
    { "airTime" : "20:00", "current" : 12, "id" : "frieren", "kind" : "anime", "note" : "",
      "release" : "releasing", "title" : "葬送的芙莉莲", "total" : 28, "watch" : "watching", "weekday" : 5, "year" : 2023 },
    { "airTime" : null, "current" : 2, "id" : "new-1", "kind" : "tv", "note" : "",
      "release" : "releasing", "title" : "测试新剧", "total" : 8, "watch" : "watching", "weekday" : 3, "year" : 2025 }
  ],
  "version" : 1
}
''';
    final before = state.series.firstWhere((s) => s.id == 'frieren').current;
    final summary = state.importBackup(raw);

    expect(summary.addedSeries, 1);
    expect(summary.skippedSeries, 1, reason: '同名作品应跳过');
    expect(summary.addedMovies, 0, reason: '沙丘已在库里，应跳过');
    expect(summary.skippedMovies, 1);
    expect(state.series.firstWhere((s) => s.id == 'frieren').current, before, reason: '不能覆盖已有进度');

    final imported = state.series.firstWhere((s) => s.title == '测试新剧');
    expect(imported.kind, MediaKind.tv);
    expect(imported.time, '20:00', reason: '更新中但缺少时间时补默认值');
    expect(imported.weekday, 3);
  });

  test('导出的文件导回空库后完全一致', () async {
    final source = await makeState();
    final raw = source.exportBackup();

    final target = await makeState();
    for (final s in List.of(target.series)) {
      target.deleteItem(s.id, isMovie: false);
    }
    for (final m in List.of(target.movies)) {
      target.deleteItem(m.id, isMovie: true);
    }
    expect(target.series, isEmpty);

    final summary = target.importBackup(raw);
    expect(summary.added, source.series.length + source.movies.length);
    expect(summary.skipped, 0);
    expect(target.series.map((s) => s.title), source.series.map((s) => s.title));
    expect(target.movies.map((m) => m.title), source.movies.map((m) => m.title));
    expect(target.series.first.time, source.series.first.time);
  });

  test('重复导入同一份备份不再新增', () async {
    final state = await makeState();
    final raw = state.exportBackup();
    final summary = state.importBackup(raw);
    expect(summary.added, 0);
    expect(summary.skipped, state.series.length + state.movies.length);
  });

  test('导入数据会按规则归一化', () async {
    final state = await makeState();
    const raw = '''
{
  "app": "ReelTrack", "version": 1, "exportedAt": "2026-11-24T11:51:57Z",
  "series": [
    { "id": "x", "kind": "movie", "title": "  怪数据  ", "year": 2020, "total": -3,
      "current": 99, "watch": "completed", "release": "releasing", "weekday": 3, "airTime": "21:00", "note": "" }
  ],
  "movies": [
    { "id": "y", "title": "怪电影", "year": 2020, "runtime": -10, "watch": "seen", "rating": 9.7, "note": "" }
  ]
}
''';
    state.importBackup(raw);

    final s = state.series.firstWhere((x) => x.title == '怪数据');
    expect(s.kind, MediaKind.anime, reason: '剧集不允许 movie 类型');
    expect(s.total, greaterThanOrEqualTo(1));
    expect(s.current, lessThanOrEqualTo(s.total));
    expect(s.release, ReleaseState.finished, reason: '已看完 ⇒ 已完结');
    expect(s.weekday, isNull);
    expect(s.time, isNull);

    final m = state.movies.firstWhere((x) => x.title == '怪电影');
    expect(m.rating, 5);
    expect(m.runtime, 0);
  });

  test('异常文件被拒绝', () async {
    final state = await makeState();
    expect(() => state.importBackup('不是 json'), throwsA(isA<BackupException>()));
    expect(() => state.importBackup('{}'), throwsA(isA<BackupException>()));
    expect(
      () => state.importBackup('{"app":"ReelTrack","version":2,"series":[],"movies":[]}'),
      throwsA(isA<BackupException>()),
    );
    expect(
      () => state.importBackup('{"app":"Other","version":1,"series":[{"title":"x"}],"movies":[]}'),
      throwsA(isA<BackupException>()),
    );
    expect(
      () => state.importBackup('{"app":"ReelTrack","version":1,"series":[],"movies":[]}'),
      throwsA(isA<BackupException>()),
    );
  });
}
