import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'backup.dart';
import 'models.dart';
import 'seed.dart';

enum AppView { home, series, movies, profile, detail, form, search, time }

/// 页面切换方向，用于决定入场动画（前进从右滑入，返回从左滑入，切 Tab 淡入）
enum NavDirection { forward, back, tab }

enum SeriesFilter { all, releasing, finished }

class AppState extends ChangeNotifier {
  AppState(this._prefs, {DateTime Function()? now}) : _now = now ?? DateTime.now {
    _restore();
  }

  /// 可注入的时钟：界面上所有「今天 / 明天」都按它算，测试里可以固定
  final DateTime Function() _now;
  DateTime get now => _now();

  Timer? _midnightTimer;

  static const _storageKey = 'reeltrack.flutter.v1';

  final SharedPreferences _prefs;

  late List<Series> series;
  late List<Movie> movies;

  // 外观与提醒
  bool followSystem = true;
  bool darkMode = false;
  bool reminder = true;

  /// 只承载外观模式：MaterialApp 只在这个值变化时重建，
  /// 不会因为加一集、改开关就重建整棵树（否则分段切换会闪）
  final ValueNotifier<ThemeMode> themeModeNotifier = ValueNotifier(ThemeMode.system);

  // 导航
  AppView view = AppView.home;
  NavDirection direction = NavDirection.tab;
  AppView _detailReturn = AppView.home;
  AppView _searchReturn = AppView.home;
  String? detailId;
  bool detailIsMovie = false;

  // 列表筛选
  MediaKind kind = MediaKind.anime;
  SeriesFilter filter = SeriesFilter.all;
  MovieWatch movieFilter = MovieWatch.planned;
  bool showDone = false;

  // 表单
  Draft? draft;
  String? editingSeriesId;
  String? editingMovieId;

  // 搜索
  String query = '';

  // 更新时间
  int timeWeekday = 5;
  int timeHour = 20;
  int timeMinute = 0;

  // 轻提示
  String? toast;
  Timer? _toastTimer;

  ThemeMode get themeMode => themeModeNotifier.value;

  void _syncThemeMode() {
    themeModeNotifier.value = followSystem
        ? ThemeMode.system
        : (darkMode ? ThemeMode.dark : ThemeMode.light);
  }

  /// 深色开关展示的是「当前实际结果」：跟随系统时由主题决定
  bool effectiveDark(BuildContext context) =>
      followSystem ? Theme.of(context).brightness == Brightness.dark : darkMode;

  bool get isEditing => editingSeriesId != null || editingMovieId != null;

  // ── 统计 ──────────────────────────────────────────────
  List<Series> get watching => series.where((s) => s.watch == SeriesWatch.watching).toList();

  List<Series> get upcoming {
    final at = now;
    final list = series.where((s) => nextUpdateDate(s, at) != null).toList();
    // 按真实的「下次更新时刻」排序，今天的档期会排在明天之前
    list.sort((a, b) => nextUpdateDate(a, at)!.compareTo(nextUpdateDate(b, at)!));
    return list;
  }

  int get plannedCount =>
      series.where((s) => s.watch == SeriesWatch.planned).length +
      movies.where((m) => m.watch == MovieWatch.planned).length;

  int get animeCompleted =>
      series.where((s) => s.kind == MediaKind.anime && s.watch == SeriesWatch.completed).length;

  int get tvCompleted =>
      series.where((s) => s.kind == MediaKind.tv && s.watch == SeriesWatch.completed).length;

  int get movieSeen => movies.where((m) => m.watch == MovieWatch.seen).length;

  // ── 导航 ──────────────────────────────────────────────
  void switchTab(AppView target) {
    direction = NavDirection.tab;
    view = target;
    showDone = false;
    query = '';
    draft = null;
    editingSeriesId = null;
    editingMovieId = null;
    notifyListeners();
  }

  void openSeries(String id) {
    _detailReturn = view == AppView.search ? _searchReturn : view;
    detailId = id;
    detailIsMovie = false;
    direction = NavDirection.forward;
    view = AppView.detail;
    notifyListeners();
  }

  void openMovie(String id) {
    _detailReturn = view == AppView.search ? _searchReturn : view;
    detailId = id;
    detailIsMovie = true;
    direction = NavDirection.forward;
    view = AppView.detail;
    notifyListeners();
  }

  void back() {
    direction = NavDirection.back;
    view = _detailReturn;
    detailId = null;
    notifyListeners();
  }

  void openSearch() {
    _searchReturn = view;
    query = '';
    direction = NavDirection.forward;
    view = AppView.search;
    notifyListeners();
  }

  void closeSearch() {
    direction = NavDirection.back;
    view = _searchReturn;
    query = '';
    notifyListeners();
  }

  void setQuery(String value) {
    query = value;
    notifyListeners();
  }

  void openForm({String? seriesId, String? movieId}) {
    editingSeriesId = seriesId;
    editingMovieId = movieId;
    if (seriesId != null) {
      draft = Draft.fromSeries(series.firstWhere((s) => s.id == seriesId));
    } else if (movieId != null) {
      draft = Draft.fromMovie(movies.firstWhere((m) => m.id == movieId));
    } else {
      draft = Draft(kind: view == AppView.movies ? MediaKind.movie : MediaKind.anime);
      if (view == AppView.series) draft!.kind = kind;
    }
    direction = NavDirection.forward;
    view = AppView.form;
    notifyListeners();
  }

  void closeForm() {
    direction = NavDirection.back;
    view = _detailReturn;
    draft = null;
    editingSeriesId = null;
    editingMovieId = null;
    notifyListeners();
  }

  void openTime() {
    final d = draft;
    if (d == null) return;
    timeWeekday = d.weekday;
    final parts = (d.time).split(':');
    timeHour = int.tryParse(parts.first) ?? 20;
    timeMinute = int.tryParse(parts.last) ?? 0;
    direction = NavDirection.forward;
    view = AppView.time;
    notifyListeners();
  }

  void cancelTime() => closeTime(apply: false);

  void confirmTime() => closeTime(apply: true);

  void closeTime({required bool apply}) {
    final d = draft;
    if (apply && d != null) {
      d.weekday = timeWeekday;
      d.time = '${timeHour.toString().padLeft(2, '0')}:${timeMinute.toString().padLeft(2, '0')}';
    }
    direction = NavDirection.back;
    view = AppView.form;
    notifyListeners();
  }

  void setTimeDraft({int? weekday, int? hour, int? minute}) {
    if (weekday != null) timeWeekday = weekday;
    if (hour != null) timeHour = hour;
    if (minute != null) timeMinute = minute;
    notifyListeners();
  }

  // ── 列表筛选 ──────────────────────────────────────────
  void setKind(MediaKind value) {
    kind = value;
    notifyListeners();
  }

  void setFilter(SeriesFilter value) {
    filter = value;
    notifyListeners();
  }

  void setMovieFilter(MovieWatch value) {
    movieFilter = value;
    notifyListeners();
  }

  void toggleDone() {
    showDone = !showDone;
    notifyListeners();
  }

  // ── 数据修改 ──────────────────────────────────────────
  Series? seriesById(String? id) {
    if (id == null) return null;
    for (final s in series) {
      if (s.id == id) return s;
    }
    return null;
  }

  Movie? movieById(String? id) {
    if (id == null) return null;
    for (final m in movies) {
      if (m.id == id) return m;
    }
    return null;
  }

  void bump(int delta) {
    final s = seriesById(detailId);
    if (s == null) return;
    final next = (s.current + delta).clamp(0, s.total);
    _replaceSeries(s.copyWith(
      current: next,
      watch: s.watch == SeriesWatch.planned && next > 0 ? SeriesWatch.watching : s.watch,
    ));
  }

  void setWatch(SeriesWatch value) {
    final s = seriesById(detailId);
    if (s == null) return;
    final next = value == SeriesWatch.planned
        ? s.copyWith(watch: value, current: 0)
        : s.copyWith(watch: value);
    _replaceSeries(next);
  }

  void markCompleted(String id) {
    final s = seriesById(id);
    if (s == null) return;
    _replaceSeries(s.copyWith(
      watch: SeriesWatch.completed,
      current: s.total,
      release: ReleaseState.finished,
      weekday: () => null,
      time: () => null,
    ));
  }

  void moveBackToWatching(String id) {
    final s = seriesById(id);
    if (s == null) return;
    _replaceSeries(s.copyWith(watch: SeriesWatch.watching));
  }

  void setMovieWatch(String id, MovieWatch value) {
    final m = movieById(id);
    if (m == null) return;
    _replaceMovie(m.copyWith(watch: value));
  }

  void deleteItem(String id, {required bool isMovie}) {
    if (isMovie) {
      movies.removeWhere((m) => m.id == id);
    } else {
      series.removeWhere((s) => s.id == id);
    }
    if (view == AppView.detail) view = _detailReturn;
    detailId = null;
    _persist();
    notifyListeners();
  }

  // ── 表单保存 ──────────────────────────────────────────
  void updateDraft(void Function(Draft d) change) {
    final d = draft;
    if (d == null) return;
    change(d);
    notifyListeners();
  }

  bool get canSave => (draft?.title.trim().isNotEmpty ?? false);

  void save() {
    final d = draft;
    if (d == null || !canSave) {
      d?.touched = true;
      notifyListeners();
      return;
    }
    final title = d.title.trim();
    final year = int.tryParse(d.year.trim()) ?? DateTime.now().year;
    if (d.kind == MediaKind.movie) {
      final movie = Movie(
        id: editingMovieId ?? 'm-${DateTime.now().microsecondsSinceEpoch}',
        title: title,
        year: year,
        runtime: int.tryParse(d.runtime.trim()) ?? 0,
        watch: d.watch == SeriesWatch.completed ? MovieWatch.seen : MovieWatch.planned,
        rating: (double.tryParse(d.rating.trim()) ?? 0).clamp(0, 5).toDouble(),
        note: d.note.trim(),
      );
      if (editingMovieId != null) {
        final i = movies.indexWhere((m) => m.id == editingMovieId);
        if (i >= 0) movies[i] = movie;
      } else {
        movies.insert(0, movie);
      }
      _persist();
      detailId = movie.id;
      detailIsMovie = true;
      _detailReturn = AppView.movies;
    } else {
      final total = (int.tryParse(d.total.trim()) ?? 1).clamp(1, 9999);
      final current = (int.tryParse(d.current.trim()) ?? 0).clamp(0, total);
      final releasing = d.release == ReleaseState.releasing;
      final s = Series(
        id: editingSeriesId ?? 's-${DateTime.now().microsecondsSinceEpoch}',
        kind: d.kind,
        title: title,
        year: year,
        total: total,
        current: current,
        watch: current == total ? SeriesWatch.completed : d.watch,
        release: current == total ? ReleaseState.finished : d.release,
        weekday: releasing ? d.weekday : null,
        time: releasing ? d.time : null,
        note: d.note.trim(),
      );
      if (editingSeriesId != null) {
        final i = series.indexWhere((x) => x.id == editingSeriesId);
        if (i >= 0) series[i] = s;
      } else {
        series.insert(0, s);
      }
      _persist();
      detailId = s.id;
      detailIsMovie = false;
      _detailReturn = AppView.home;
    }
    // 保留 draft：页面退场动画期间表单还要继续渲染，下次 openForm 会覆盖
    direction = NavDirection.forward;
    view = AppView.detail;
    notifyListeners();
  }

  // ── 数据导入与导出 ────────────────────────────────────

  /// 导出为与 iOS 版同构的备份 JSON
  String exportBackup() => BackupFile(
        exportedAt: DateTime.now(),
        series: series,
        movies: movies,
      ).encode();

  /// 按作品名称合并导入：同名条目整条跳过，不覆盖已有进度
  ImportSummary importBackup(String raw) {
    final backup = BackupFile.decode(raw);
    var addedSeries = 0, skippedSeries = 0, addedMovies = 0, skippedMovies = 0;
    final stamp = DateTime.now().microsecondsSinceEpoch;

    // 同名（忽略大小写与空白）视为同一部作品；剧集再区分动漫 / 美剧
    final seriesKeys = series.map(_seriesKey).toSet();
    for (final item in backup.series) {
      final key = _seriesKey(item);
      if (seriesKeys.contains(key)) {
        skippedSeries++;
        continue;
      }
      seriesKeys.add(key);
      series.add(_sanitizeImported(item).copyWith(id: 's-$stamp-$addedSeries'));
      addedSeries++;
    }

    final movieKeys = movies.map(_movieKey).toSet();
    for (final item in backup.movies) {
      final key = _movieKey(item);
      if (movieKeys.contains(key)) {
        skippedMovies++;
        continue;
      }
      movieKeys.add(key);
      movies.add(item.copyWith(
        id: 'm-$stamp-$addedMovies',
        title: item.title.trim(),
        rating: item.rating.clamp(0, 5).toDouble(),
        runtime: item.runtime < 0 ? 0 : item.runtime,
      ));
      addedMovies++;
    }

    if (addedSeries + addedMovies > 0) _persist();
    notifyListeners();
    return ImportSummary(
      addedSeries: addedSeries,
      skippedSeries: skippedSeries,
      addedMovies: addedMovies,
      skippedMovies: skippedMovies,
    );
  }

  static String _seriesKey(Series s) =>
      '${s.title.trim().toLowerCase()}#${s.kind.name}';

  static String _movieKey(Movie m) => m.title.trim().toLowerCase();

  /// 与 iOS 的 sanitize 规则一致：集数/状态/排期都会被归一化
  static Series _sanitizeImported(Series item) {
    var s = item;
    if (s.kind == MediaKind.movie) s = s.copyWith(kind: MediaKind.anime);
    final total = s.total < 1 ? 1 : s.total;
    s = s.copyWith(total: total, current: s.current.clamp(0, total));
    if (s.watch == SeriesWatch.completed) {
      s = s.copyWith(release: ReleaseState.finished);
    }
    if (s.release == ReleaseState.finished) {
      s = s.copyWith(weekday: () => null, time: () => null);
    } else {
      if (s.weekday == null) s = s.copyWith(weekday: () => 5);
      if (s.time == null) s = s.copyWith(time: () => '20:00');
    }
    return s.copyWith(title: s.title.trim());
  }

  // ── 外观 ──────────────────────────────────────────────
  void setFollowSystem(bool value) {
    followSystem = value;
    _syncThemeMode();
    _persist();
    notifyListeners();
  }

  void setDark(bool value) {
    if (followSystem) return;
    darkMode = value;
    _syncThemeMode();
    _persist();
    notifyListeners();
  }

  void setReminder(bool value) {
    reminder = value;
    _persist();
    notifyListeners();
  }

  /// 时间校准：所有相对文案都是即时算的，这里只需要触发一次重建
  void refreshClock() => notifyListeners();

  /// 应用启动后调用：跨过零点时自动刷新一次，避免「今天 / 明天」停在昨天
  void startClock() {
    _scheduleMidnightRefresh();
  }

  void _scheduleMidnightRefresh() {
    _midnightTimer?.cancel();
    final at = now;
    final midnight = DateTime(at.year, at.month, at.day + 1);
    _midnightTimer = Timer(midnight.difference(at) + const Duration(seconds: 1), () {
      refreshClock();
      _scheduleMidnightRefresh();
    });
  }

  @override
  void dispose() {
    _midnightTimer?.cancel();
    themeModeNotifier.dispose();
    super.dispose();
  }

  void showToast(String message) {
    toast = message;
    _toastTimer?.cancel();
    _toastTimer = Timer(const Duration(milliseconds: 1900), () {
      toast = null;
      notifyListeners();
    });
    notifyListeners();
  }

  // ── 内部 ──────────────────────────────────────────────
  void _replaceSeries(Series next) {
    final i = series.indexWhere((s) => s.id == next.id);
    if (i < 0) return;
    series[i] = next;
    _persist();
    notifyListeners();
  }

  void _replaceMovie(Movie next) {
    final i = movies.indexWhere((m) => m.id == next.id);
    if (i < 0) return;
    movies[i] = next;
    _persist();
    notifyListeners();
  }

  void _persist() {
    _prefs.setString(
      _storageKey,
      jsonEncode({
        'series': series.map((s) => s.toJson()).toList(),
        'movies': movies.map((m) => m.toJson()).toList(),
        'followSystem': followSystem,
        'darkMode': darkMode,
        'reminder': reminder,
      }),
    );
  }

  void _restore() {
    final raw = _prefs.getString(_storageKey);
    if (raw != null) {
      try {
        final m = jsonDecode(raw) as Map<String, dynamic>;
        series = (m['series'] as List).map((e) => Series.fromJson(e as Map<String, dynamic>)).toList();
        movies = (m['movies'] as List).map((e) => Movie.fromJson(e as Map<String, dynamic>)).toList();
        followSystem = m['followSystem'] as bool? ?? true;
        darkMode = m['darkMode'] as bool? ?? false;
        reminder = m['reminder'] as bool? ?? true;
        _syncThemeMode();
        return;
      } catch (_) {
        // 数据损坏时回到种子
      }
    }
    series = seedSeries.map((s) => s.copyWith()).toList();
    movies = seedMovies.map((m) => m.copyWith()).toList();
  }
}

/// 通过 InheritedNotifier 向下传递，避免引入状态管理依赖
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope 未挂载');
    return scope!.notifier!;
  }
}
