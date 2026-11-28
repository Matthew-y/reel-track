import 'dart:convert';

import 'models.dart';

/// 与 iOS（SwiftUI）版完全一致的备份格式。
///
/// ```json
/// { "app": "ReelTrack", "version": 1, "exportedAt": "2026-11-28T10:20:30Z",
///   "series": [ ... ], "movies": [ ... ] }
/// ```
///
/// 注意两个跨端细节：
/// - 剧集的更新时间字段在 Swift 里叫 `airTime`，这里必须同名（读取时兼容旧的 `time`）
/// - Swift 的 `.iso8601` 解析器不接受毫秒，所以导出的时间戳必须精确到秒
class BackupFile {
  const BackupFile({
    required this.exportedAt,
    required this.series,
    required this.movies,
    this.app = 'ReelTrack',
    this.version = currentVersion,
  });

  static const currentVersion = 1;

  final String app;
  final int version;
  final DateTime exportedAt;
  final List<Series> series;
  final List<Movie> movies;

  Map<String, dynamic> toJson() => {
        'app': app,
        'version': version,
        'exportedAt': isoSeconds(exportedAt),
        'series': series.map(seriesToJson).toList(),
        'movies': movies.map(movieToJson).toList(),
      };

  String encode() => const JsonEncoder.withIndent('  ').convert(toJson());

  static Map<String, dynamic> seriesToJson(Series s) => {
        'id': s.id,
        'kind': s.kind.name,
        'title': s.title,
        'year': s.year,
        'total': s.total,
        'current': s.current,
        'watch': s.watch.name,
        'release': s.release.name,
        'weekday': s.weekday,
        'airTime': s.time,
        'note': s.note,
      };

  static Map<String, dynamic> movieToJson(Movie m) => {
        'id': m.id,
        'title': m.title,
        'year': m.year,
        'runtime': m.runtime,
        'watch': m.watch.name,
        'rating': m.rating,
        'note': m.note,
      };

  static BackupFile decode(String raw) {
    final Object? parsed;
    try {
      parsed = jsonDecode(raw);
    } catch (_) {
      throw const BackupException('这不是 ReelTrack 的备份文件，或文件版本过新。');
    }
    if (parsed is! Map<String, dynamic>) {
      throw const BackupException('这不是 ReelTrack 的备份文件，或文件版本过新。');
    }

    final app = parsed['app'];
    final version = (parsed['version'] as num?)?.toInt() ?? 0;
    if (app != 'ReelTrack' || version > currentVersion) {
      throw const BackupException('这不是 ReelTrack 的备份文件，或文件版本过新。');
    }

    final seriesRaw = parsed['series'];
    final moviesRaw = parsed['movies'];
    final series = <Series>[];
    final movies = <Movie>[];

    if (seriesRaw is List) {
      for (final item in seriesRaw) {
        if (item is Map<String, dynamic>) series.add(_seriesFrom(item));
      }
    }
    if (moviesRaw is List) {
      for (final item in moviesRaw) {
        if (item is Map<String, dynamic>) movies.add(_movieFrom(item));
      }
    }
    if (series.isEmpty && movies.isEmpty) {
      throw const BackupException('备份文件里没有作品数据。');
    }

    return BackupFile(
      exportedAt: DateTime.tryParse(parsed['exportedAt'] as String? ?? '') ?? DateTime.now(),
      series: series,
      movies: movies,
    );
  }

  static Series _seriesFrom(Map<String, dynamic> m) {
    final watch = SeriesWatch.parse(m['watch']);
    return Series(
      id: m['id'] as String? ?? 'imported',
      kind: MediaKind.parse(m['kind']),
      title: m['title'] as String? ?? '',
      year: (m['year'] as num?)?.toInt() ?? 0,
      total: (m['total'] as num?)?.toInt() ?? 1,
      current: (m['current'] as num?)?.toInt() ?? 0,
      watch: watch,
      release: ReleaseState.parse(m['release']),
      weekday: (m['weekday'] as num?)?.toInt(),
      // 兼容 Swift 的 airTime 与早期本地的 time
      time: (m['airTime'] ?? m['time']) as String?,
      note: m['note'] as String? ?? '',
    );
  }

  static Movie _movieFrom(Map<String, dynamic> m) => Movie(
        id: m['id'] as String? ?? 'imported',
        title: m['title'] as String? ?? '',
        year: (m['year'] as num?)?.toInt() ?? 0,
        runtime: (m['runtime'] as num?)?.toInt() ?? 0,
        watch: MovieWatch.parse(m['watch']),
        rating: ((m['rating'] as num?)?.toDouble() ?? 0).clamp(0, 5).toDouble(),
        note: m['note'] as String? ?? '',
      );

  /// ISO8601，精确到秒（Swift `.iso8601` 不接受小数秒）
  static String isoSeconds(DateTime time) =>
      time.toUtc().toIso8601String().replaceFirst(RegExp(r'\.\d+'), '');
}

/// 合并结果：同名作品保留本地记录，不覆盖进度
class ImportSummary {
  const ImportSummary({
    this.addedSeries = 0,
    this.skippedSeries = 0,
    this.addedMovies = 0,
    this.skippedMovies = 0,
  });

  final int addedSeries;
  final int skippedSeries;
  final int addedMovies;
  final int skippedMovies;

  int get added => addedSeries + addedMovies;
  int get skipped => skippedSeries + skippedMovies;

  String get message {
    if (added == 0) {
      return skipped > 0 ? '没有新增作品，$skipped 部作品已存在。' : '备份文件里没有作品。';
    }
    final extra = skipped > 0 ? '，跳过 $skipped 部已存在的作品' : '';
    return '新增 $added 部作品$extra。';
  }
}

class BackupException implements Exception {
  const BackupException(this.message);
  final String message;

  @override
  String toString() => message;
}
