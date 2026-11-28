import 'models.dart';

/// 与 iOS 18 版共用的同一套业务数据
final List<Series> seedSeries = [
  Series(id: 'frieren', kind: MediaKind.anime, title: '葬送的芙莉莲', year: 2023, total: 28, current: 12, watch: SeriesWatch.watching, release: ReleaseState.releasing, weekday: 5, time: '20:00'),
  Series(id: 'kusuriya', kind: MediaKind.anime, title: '药屋少女的呢喃', year: 2023, total: 24, current: 20, watch: SeriesWatch.watching, release: ReleaseState.releasing, weekday: 6, time: '22:00'),
  Series(id: 'jujutsu', kind: MediaKind.anime, title: '咒术回战 第二季', year: 2023, total: 23, current: 18, watch: SeriesWatch.watching, release: ReleaseState.finished),
  Series(id: 'dungeon', kind: MediaKind.anime, title: '迷宫饭', year: 2024, total: 24, current: 0, watch: SeriesWatch.planned, release: ReleaseState.finished),
  Series(id: 'bocchi', kind: MediaKind.anime, title: '孤独摇滚！', year: 2022, total: 12, current: 12, watch: SeriesWatch.completed, release: ReleaseState.finished),
  Series(id: 'spy', kind: MediaKind.anime, title: 'SPY×FAMILY 第二季', year: 2023, total: 12, current: 12, watch: SeriesWatch.completed, release: ReleaseState.finished),
  Series(id: 'tlou', kind: MediaKind.tv, title: '最后生还者 第二季', year: 2025, total: 7, current: 4, watch: SeriesWatch.watching, release: ReleaseState.releasing, weekday: 1, time: '21:00'),
  Series(id: 'bear', kind: MediaKind.tv, title: '熊家餐馆 第三季', year: 2024, total: 10, current: 7, watch: SeriesWatch.watching, release: ReleaseState.releasing, weekday: 4, time: '21:30'),
  Series(id: 'succession', kind: MediaKind.tv, title: '继承之战 第四季', year: 2023, total: 10, current: 6, watch: SeriesWatch.watching, release: ReleaseState.finished),
  Series(id: 'silo', kind: MediaKind.tv, title: '羊毛战记', year: 2023, total: 10, current: 0, watch: SeriesWatch.planned, release: ReleaseState.finished),
  Series(id: 'shogun', kind: MediaKind.tv, title: '幕府将军', year: 2024, total: 10, current: 10, watch: SeriesWatch.completed, release: ReleaseState.finished),
];

final List<Movie> seedMovies = [
  Movie(id: 'dune2', title: '沙丘：第二部', year: 2024, runtime: 166, watch: MovieWatch.planned),
  Movie(id: 'oppenheimer', title: '奥本海默', year: 2023, runtime: 180, watch: MovieWatch.planned),
  Movie(id: 'walle', title: '机器人总动员', year: 2008, runtime: 98, watch: MovieWatch.planned),
  Movie(id: 'drive', title: '驾驶我的车', year: 2021, runtime: 179, watch: MovieWatch.planned),
  Movie(id: 'interstellar', title: '星际穿越', year: 2014, runtime: 169, watch: MovieWatch.seen, rating: 5),
  Movie(id: 'spiderverse', title: '蜘蛛侠：纵横宇宙', year: 2023, runtime: 140, watch: MovieWatch.seen, rating: 4.5),
  Movie(id: 'triangle', title: '悲情三角', year: 2022, runtime: 149, watch: MovieWatch.seen, rating: 3.5),
];
