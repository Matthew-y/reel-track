import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:reeltrack_flutter/data/app_state.dart';
import 'package:reeltrack_flutter/data/models.dart';

import 'support/paths.dart';

/// 跨端互读：文件由 Swift 版 `makeBackupData()` 真实导出
/// （iOS 的 Movie 没有 note 字段，这里也要能读）
///
/// fixture 在仓库根的 shared/fixtures/backup-v1.json，
/// 由 scripts/gen-backup-fixture.sh 重新生成。
void main() {
  Future<AppState> emptyStore() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final state = AppState(prefs, now: () => DateTime(2026, 11, 26, 12));
    for (final s in List.of(state.series)) {
      state.deleteItem(s.id, isMovie: false);
    }
    for (final m in List.of(state.movies)) {
      state.deleteItem(m.id, isMovie: true);
    }
    return state;
  }

  test('读入 iOS 版真实导出的备份', () async {
    final raw = sharedFixture('backup-v1.json').readAsStringSync();
    final state = await emptyStore();
    final summary = state.importBackup(raw);

    expect(summary.addedSeries, 11);
    expect(summary.addedMovies, 7);
    expect(summary.skipped, 0);

    final frieren = state.series.firstWhere((s) => s.title == '葬送的芙莉莲');
    expect(frieren.kind, MediaKind.anime);
    expect(frieren.current, 12);
    expect(frieren.total, 28);
    expect(frieren.watch, SeriesWatch.watching);
    expect(frieren.release, ReleaseState.releasing);
    expect(frieren.weekday, 5);
    expect(frieren.time, '20:00', reason: 'iOS 的 airTime 要落到本地 time');

    final jujutsu = state.series.firstWhere((s) => s.title == '咒术回战 第二季');
    expect(jujutsu.release, ReleaseState.finished);
    expect(jujutsu.weekday, isNull);

    final dune = state.movies.firstWhere((m) => m.title == '沙丘：第二部');
    expect(dune.runtime, 166);
    expect(dune.watch, MovieWatch.planned);
    expect(dune.note, isEmpty, reason: 'iOS 没有 note 字段，缺省为空串');

    final spiderverse = state.movies.firstWhere((m) => m.title == '蜘蛛侠：纵横宇宙');
    expect(spiderverse.rating, 4.5);
  });

  test('再次导入同一份 iOS 备份全部跳过', () async {
    final raw = sharedFixture('backup-v1.json').readAsStringSync();
    final state = await emptyStore();
    state.importBackup(raw);
    final again = state.importBackup(raw);

    expect(again.added, 0);
    expect(again.skipped, 18);
    expect(state.series.length, 11);
  });

  test('导出文件写到临时目录，交给 iOS 端读取', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final state = AppState(prefs, now: () => DateTime(2026, 11, 26, 12));
    final raw = state.exportBackup();

    final dir = Directory('/tmp/cross')..createSync(recursive: true);
    File('${dir.path}/flutter-export.json').writeAsStringSync(raw);

    expect(state.series.length, 11);
    expect(state.movies.length, 7);
  });
}
