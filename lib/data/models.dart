enum MediaKind {
  anime('动漫'),
  tv('美剧'),
  movie('电影');

  const MediaKind(this.label);
  final String label;

  bool get isSeries => this != MediaKind.movie;
  static const seriesKinds = [MediaKind.anime, MediaKind.tv];

  static MediaKind parse(Object? v) =>
      MediaKind.values.firstWhere((e) => e.name == v, orElse: () => MediaKind.anime);
}

enum SeriesWatch {
  planned('待看'),
  watching('正在追'),
  completed('已看完');

  const SeriesWatch(this.label);
  final String label;

  static SeriesWatch parse(Object? v) =>
      SeriesWatch.values.firstWhere((e) => e.name == v, orElse: () => SeriesWatch.planned);
}

enum MovieWatch {
  planned('待看'),
  seen('已看');

  const MovieWatch(this.label);
  final String label;

  static MovieWatch parse(Object? v) =>
      MovieWatch.values.firstWhere((e) => e.name == v, orElse: () => MovieWatch.planned);
}

enum ReleaseState {
  releasing('更新中'),
  finished('已完结');

  const ReleaseState(this.label);
  final String label;

  static ReleaseState parse(Object? v) =>
      ReleaseState.values.firstWhere((e) => e.name == v, orElse: () => ReleaseState.releasing);
}

const weekNames = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];

class Series {
  Series({
    required this.id,
    required this.kind,
    required this.title,
    required this.year,
    required this.total,
    required this.current,
    required this.watch,
    required this.release,
    this.weekday,
    this.time,
    this.note = '',
  });

  final String id;
  final MediaKind kind;
  final String title;
  final int year;
  final int total;
  final int current;
  final SeriesWatch watch;
  final ReleaseState release;
  final int? weekday; // 1..7
  final String? time; // HH:mm
  final String note;

  int get percent => total > 0 ? ((current / total) * 100).round() : 0;

  Series copyWith({
    String? id,
    MediaKind? kind,
    String? title,
    int? year,
    int? total,
    int? current,
    SeriesWatch? watch,
    ReleaseState? release,
    int? Function()? weekday,
    String? Function()? time,
    String? note,
  }) {
    return Series(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      title: title ?? this.title,
      year: year ?? this.year,
      total: total ?? this.total,
      current: current ?? this.current,
      watch: watch ?? this.watch,
      release: release ?? this.release,
      weekday: weekday != null ? weekday() : this.weekday,
      time: time != null ? time() : this.time,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind.name,
        'title': title,
        'year': year,
        'total': total,
        'current': current,
        'watch': watch.name,
        'release': release.name,
        'weekday': weekday,
        'time': time,
        'note': note,
      };

  static Series fromJson(Map<String, dynamic> m) => Series(
        id: m['id'] as String,
        kind: MediaKind.parse(m['kind']),
        title: m['title'] as String? ?? '',
        year: (m['year'] as num?)?.toInt() ?? 0,
        total: (m['total'] as num?)?.toInt() ?? 1,
        current: (m['current'] as num?)?.toInt() ?? 0,
        watch: SeriesWatch.parse(m['watch']),
        release: ReleaseState.parse(m['release']),
        weekday: (m['weekday'] as num?)?.toInt(),
        time: m['time'] as String?,
        note: m['note'] as String? ?? '',
      );
}

class Movie {
  Movie({
    required this.id,
    required this.title,
    required this.year,
    required this.runtime,
    required this.watch,
    this.rating = 0,
    this.note = '',
  });

  final String id;
  final String title;
  final int year;
  final int runtime;
  final MovieWatch watch;
  final double rating;
  final String note;

  Movie copyWith({
    String? id,
    String? title,
    int? year,
    int? runtime,
    MovieWatch? watch,
    double? rating,
    String? note,
  }) {
    return Movie(
      id: id ?? this.id,
      title: title ?? this.title,
      year: year ?? this.year,
      runtime: runtime ?? this.runtime,
      watch: watch ?? this.watch,
      rating: rating ?? this.rating,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'year': year,
        'runtime': runtime,
        'watch': watch.name,
        'rating': rating,
        'note': note,
      };

  static Movie fromJson(Map<String, dynamic> m) => Movie(
        id: m['id'] as String,
        title: m['title'] as String? ?? '',
        year: (m['year'] as num?)?.toInt() ?? 0,
        runtime: (m['runtime'] as num?)?.toInt() ?? 0,
        watch: MovieWatch.parse(m['watch']),
        rating: (m['rating'] as num?)?.toDouble() ?? 0,
        note: m['note'] as String? ?? '',
      );
}

/// 表单草稿（添加 / 编辑共用）
class Draft {
  Draft({
    this.kind = MediaKind.anime,
    this.title = '',
    this.year = '',
    this.total = '',
    this.current = '0',
    this.watch = SeriesWatch.planned,
    this.release = ReleaseState.releasing,
    this.weekday = 5,
    this.time = '20:00',
    this.runtime = '',
    this.rating = '0',
    this.note = '',
  });

  MediaKind kind;
  String title;
  String year;
  String total;
  String current;
  SeriesWatch watch;
  ReleaseState release;
  int weekday;
  String time;
  String runtime;
  String rating;
  String note;

  bool touched = false;

  /// 从剧集 / 电影预填
  factory Draft.fromSeries(Series s) => Draft(
        kind: s.kind,
        title: s.title,
        year: s.year == 0 ? '' : '${s.year}',
        total: '${s.total}',
        current: '${s.current}',
        watch: s.watch,
        release: s.release,
        weekday: s.weekday ?? 5,
        time: s.time ?? '20:00',
        note: s.note,
      );

  factory Draft.fromMovie(Movie m) => Draft(
        kind: MediaKind.movie,
        title: m.title,
        year: m.year == 0 ? '' : '${m.year}',
        runtime: m.runtime == 0 ? '' : '${m.runtime}',
        watch: m.watch == MovieWatch.seen ? SeriesWatch.completed : SeriesWatch.planned,
        rating: '${m.rating}',
        note: m.note,
      );
}

/// 下次更新的具体时刻；今天的时间已过就顺延到下周（与 iOS 版一致）
DateTime? nextUpdateDate(Series s, DateTime now) {
  if (s.release != ReleaseState.releasing || s.weekday == null || s.time == null) {
    return null;
  }
  final parts = s.time!.split(':');
  if (parts.length != 2) return null;
  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);
  if (hour == null || minute == null) return null;
  final airMinutes = hour * 60 + minute;

  final today = now.weekday; // 1 = 周一 … 7 = 周日
  var delta = (s.weekday! - today + 7) % 7;
  if (delta == 0 && airMinutes < now.hour * 60 + now.minute) delta = 7;

  final start = DateTime(now.year, now.month, now.day);
  return start.add(Duration(days: delta, minutes: airMinutes));
}

/// 「下次更新」文案：今天 20:00 / 明天 22:00 / 周五 21:00
String nextUpdateText(Series s, DateTime now) {
  final date = nextUpdateDate(s, now);
  if (date == null) return '';
  final days = DateTime(date.year, date.month, date.day)
      .difference(DateTime(now.year, now.month, now.day))
      .inDays;
  final label = switch (days) {
    0 => '今天',
    1 => '明天',
    2 => '后天',
    _ => weekNames[s.weekday! - 1],
  };
  return '$label ${s.time}';
}
