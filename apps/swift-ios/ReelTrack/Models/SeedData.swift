import Foundation

/// 设计稿 §5.3 的种子数据。顺序即列表顺序，数值必须与设计稿逐字一致。
enum SeedData {

    static let series: [Series] = [
        Series(
            id: "frieren", kind: .anime, title: "葬送的芙莉莲", year: 2023,
            total: 28, current: 12, watch: .watching, release: .releasing,
            weekday: 5, airTime: "20:00", note: ""
        ),
        Series(
            id: "kusuriya", kind: .anime, title: "药屋少女的呢喃", year: 2023,
            total: 24, current: 20, watch: .watching, release: .releasing,
            weekday: 6, airTime: "22:00", note: ""
        ),
        Series(
            id: "jujutsu", kind: .anime, title: "咒术回战 第二季", year: 2023,
            total: 23, current: 18, watch: .watching, release: .finished,
            weekday: nil, airTime: nil, note: ""
        ),
        Series(
            id: "dungeon", kind: .anime, title: "迷宫饭", year: 2024,
            total: 24, current: 0, watch: .planned, release: .finished,
            weekday: nil, airTime: nil, note: ""
        ),
        Series(
            id: "bocchi", kind: .anime, title: "孤独摇滚！", year: 2022,
            total: 12, current: 12, watch: .completed, release: .finished,
            weekday: nil, airTime: nil, note: ""
        ),
        Series(
            id: "spy", kind: .anime, title: "SPY×FAMILY 第二季", year: 2023,
            total: 12, current: 12, watch: .completed, release: .finished,
            weekday: nil, airTime: nil, note: ""
        ),
        Series(
            id: "tlou", kind: .tv, title: "最后生还者 第二季", year: 2025,
            total: 7, current: 4, watch: .watching, release: .releasing,
            weekday: 1, airTime: "21:00", note: ""
        ),
        Series(
            id: "bear", kind: .tv, title: "熊家餐馆 第三季", year: 2024,
            total: 10, current: 7, watch: .watching, release: .releasing,
            weekday: 4, airTime: "21:30", note: ""
        ),
        Series(
            id: "succession", kind: .tv, title: "继承之战 第四季", year: 2023,
            total: 10, current: 6, watch: .watching, release: .finished,
            weekday: nil, airTime: nil, note: ""
        ),
        Series(
            id: "silo", kind: .tv, title: "羊毛战记", year: 2023,
            total: 10, current: 0, watch: .planned, release: .finished,
            weekday: nil, airTime: nil, note: ""
        ),
        Series(
            id: "shogun", kind: .tv, title: "幕府将军", year: 2024,
            total: 10, current: 10, watch: .completed, release: .finished,
            weekday: nil, airTime: nil, note: ""
        )
    ]

    static let movies: [Movie] = [
        Movie(id: "dune2", title: "沙丘：第二部", year: 2024, runtime: 166, watch: .planned, rating: 0),
        Movie(id: "oppenheimer", title: "奥本海默", year: 2023, runtime: 180, watch: .planned, rating: 0),
        Movie(id: "walle", title: "机器人总动员", year: 2008, runtime: 98, watch: .planned, rating: 0),
        Movie(id: "drive", title: "驾驶我的车", year: 2021, runtime: 179, watch: .planned, rating: 0),
        Movie(id: "interstellar", title: "星际穿越", year: 2014, runtime: 169, watch: .seen, rating: 5.0),
        Movie(id: "spiderverse", title: "蜘蛛侠：纵横宇宙", year: 2023, runtime: 140, watch: .seen, rating: 4.5),
        Movie(id: "triangle", title: "悲情三角", year: 2022, runtime: 149, watch: .seen, rating: 3.5)
    ]
}
