package com.chao.reeltrack.android.data

/** 与 Flutter / Swift 两端逐条一致的种子数据。 */
object SeedData {
    val series: List<Series> = listOf(
        Series("frieren", MediaKind.Anime, "葬送的芙莉莲", 2023, 28, 12, SeriesWatch.Watching, ReleaseState.Releasing, 5, "20:00"),
        Series("kusuriya", MediaKind.Anime, "药屋少女的呢喃", 2023, 24, 20, SeriesWatch.Watching, ReleaseState.Releasing, 6, "22:00"),
        Series("jujutsu", MediaKind.Anime, "咒术回战 第二季", 2023, 23, 18, SeriesWatch.Watching, ReleaseState.Finished),
        Series("dungeon", MediaKind.Anime, "迷宫饭", 2024, 24, 0, SeriesWatch.Planned, ReleaseState.Finished),
        Series("bocchi", MediaKind.Anime, "孤独摇滚！", 2022, 12, 12, SeriesWatch.Completed, ReleaseState.Finished),
        Series("spy", MediaKind.Anime, "SPY×FAMILY 第二季", 2023, 12, 12, SeriesWatch.Completed, ReleaseState.Finished),
        Series("tlou", MediaKind.Tv, "最后生还者 第二季", 2025, 7, 4, SeriesWatch.Watching, ReleaseState.Releasing, 1, "21:00"),
        Series("bear", MediaKind.Tv, "熊家餐馆 第三季", 2024, 10, 7, SeriesWatch.Watching, ReleaseState.Releasing, 4, "21:30"),
        Series("succession", MediaKind.Tv, "继承之战 第四季", 2023, 10, 6, SeriesWatch.Watching, ReleaseState.Finished),
        Series("silo", MediaKind.Tv, "羊毛战记", 2023, 10, 0, SeriesWatch.Planned, ReleaseState.Finished),
        Series("shogun", MediaKind.Tv, "幕府将军", 2024, 10, 10, SeriesWatch.Completed, ReleaseState.Finished),
    )

    val movies: List<Movie> = listOf(
        Movie("dune2", "沙丘：第二部", 2024, 166, MovieWatch.Planned),
        Movie("oppenheimer", "奥本海默", 2023, 180, MovieWatch.Planned),
        Movie("walle", "机器人总动员", 2008, 98, MovieWatch.Planned),
        Movie("drive", "驾驶我的车", 2021, 179, MovieWatch.Planned),
        Movie("interstellar", "星际穿越", 2014, 169, MovieWatch.Seen, 5.0),
        Movie("spiderverse", "蜘蛛侠：纵横宇宙", 2023, 140, MovieWatch.Seen, 4.5),
        Movie("triangle", "悲情三角", 2022, 149, MovieWatch.Seen, 3.5),
    )
}
