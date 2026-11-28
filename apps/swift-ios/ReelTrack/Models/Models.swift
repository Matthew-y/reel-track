import Foundation

// MARK: - 枚举

/// 作品类型。剧集只用 .anime / .tv；.movie 仅用于「添加作品」的分段控件。
enum MediaKind: String, Codable, CaseIterable, Hashable, Identifiable, Sendable {
    case anime
    case tv
    case movie

    var id: String { rawValue }

    /// 显示名：动漫 / 美剧 / 电影
    var displayName: String {
        switch self {
        case .anime: return "动漫"
        case .tv: return "美剧"
        case .movie: return "电影"
        }
    }

    /// 是否为剧集类（动漫 / 美剧）
    var isSeries: Bool { self != .movie }

    /// 追剧 Tab 的两个子类
    static var seriesKinds: [MediaKind] { [.anime, .tv] }
}

/// 剧集观看状态。显示名：待看 / 正在追 / 已看完
enum SeriesWatch: String, Codable, CaseIterable, Hashable, Identifiable, Sendable {
    case planned
    case watching
    case completed

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .planned: return "待看"
        case .watching: return "正在追"
        case .completed: return "已看完"
        }
    }
}

/// 电影观看状态。显示名：待看 / 已看
enum MovieWatch: String, Codable, CaseIterable, Hashable, Identifiable, Sendable {
    case planned
    case seen

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .planned: return "待看"
        case .seen: return "已看"
        }
    }
}

/// 作品更新状态。显示名：更新中 / 已完结
enum ReleaseState: String, Codable, CaseIterable, Hashable, Identifiable, Sendable {
    case releasing
    case finished

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .releasing: return "更新中"
        case .finished: return "已完结"
        }
    }
}

/// 外观偏好。显示名：跟随系统 / 浅色 / 深色
/// 外观偏好：两个独立开关（refactor-ui.md §2.3）
///
/// - `followSystem`：开 → 随 iOS 明暗切换；关 → 由 `darkMode` 决定。
/// - `darkMode`：手动深浅，仅在关闭「跟随系统」时生效（但界面上始终显示当前实际结果）。
struct AppearanceSettings: Codable, Hashable, Sendable {
    var followSystem: Bool = true
    var darkMode: Bool = false
}

/// 追剧页筛选 chip
enum SeriesFilter: String, CaseIterable, Hashable, Identifiable, Sendable {
    case all
    case releasing
    case finished

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .all: return "全部"
        case .releasing: return "更新中"
        case .finished: return "已完结"
        }
    }

    func matches(_ series: Series) -> Bool {
        switch self {
        case .all: return true
        case .releasing: return series.release == .releasing
        case .finished: return series.release == .finished
        }
    }
}

/// 电影页分段
enum MovieFilter: String, CaseIterable, Hashable, Identifiable, Sendable {
    case planned
    case seen

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .planned: return "待看"
        case .seen: return "已看"
        }
    }

    func matches(_ movie: Movie) -> Bool {
        watch == movie.watch
    }

    var watch: MovieWatch {
        switch self {
        case .planned: return .planned
        case .seen: return .seen
        }
    }
}

// MARK: - 数据模型

struct Series: Identifiable, Codable, Hashable, Sendable {
    var id: String
    /// 仅 .anime / .tv
    var kind: MediaKind
    var title: String
    var year: Int
    /// 总集数，≥ 1
    var total: Int
    /// 当前集数，0...total
    var current: Int
    var watch: SeriesWatch
    var release: ReleaseState
    /// 1 = 周一 … 7 = 周日；已完结为 nil
    var weekday: Int?
    /// "HH:mm"；已完结为 nil
    var airTime: String?
    /// 备注，可为空串
    var note: String

    init(
        id: String = UUID().uuidString,
        kind: MediaKind = .anime,
        title: String = "",
        year: Int = Calendar.current.component(.year, from: Date()),
        total: Int = 1,
        current: Int = 0,
        watch: SeriesWatch = .planned,
        release: ReleaseState = .releasing,
        weekday: Int? = 5,
        airTime: String? = "20:00",
        note: String = ""
    ) {
        self.id = id
        self.kind = kind
        self.title = title
        self.year = year
        self.total = total
        self.current = current
        self.watch = watch
        self.release = release
        self.weekday = weekday
        self.airTime = airTime
        self.note = note
    }
}

struct Movie: Identifiable, Codable, Hashable, Sendable {
    var id: String
    var title: String
    var year: Int
    /// 片长（分钟），未知为 0
    var runtime: Int
    var watch: MovieWatch
    /// 0...5，0.5 步进，0 表示未评分
    var rating: Double

    init(
        id: String = UUID().uuidString,
        title: String = "",
        year: Int = Calendar.current.component(.year, from: Date()),
        runtime: Int = 0,
        watch: MovieWatch = .planned,
        rating: Double = 0
    ) {
        self.id = id
        self.title = title
        self.year = year
        self.runtime = runtime
        self.watch = watch
        self.rating = rating
    }
}

// MARK: - 派生计算

extension Series {
    /// 0...1
    var progress: Double {
        guard total > 0 else { return 0 }
        return min(1, max(0, Double(current) / Double(total)))
    }

    /// 四舍五入的整数百分比，20 / 24 = 83
    var percent: Int { Int((progress * 100).rounded()) }

    /// "动漫 · 12 / 28 集"
    var subtitle: String { "\(kind.displayName) · \(current) / \(total) 集" }

    /// 下一集集数（到顶后停在总集数）
    var nextEpisode: Int { min(current + 1, total) }

    /// "第 13 集"
    var episodeText: String { "第 \(nextEpisode) 集" }

    /// 详情进度卡说明："43% · 还剩 16 集" / "0% · 尚未开始" / "100% · 已全部看完"
    var detailProgressText: String {
        if current <= 0 { return "0% · 尚未开始" }
        if current >= total { return "100% · 已全部看完" }
        return "\(percent)% · 还剩 \(total - current) 集"
    }

    /// 进度 sheet 说明："83% · 共 24 集"
    var sheetProgressText: String { "\(percent)% · 共 \(total) 集" }

    /// 已设置更新星期与时间的更新中作品
    var hasSchedule: Bool {
        release == .releasing && weekday != nil && airTime != nil
    }

    /// 下次更新时刻；已完结或未设置星期 / 时间时为 nil
    func nextUpdateDate(now: Date = Date(), calendar: Calendar = .current) -> Date? {
        guard release == .releasing,
              let weekday,
              let airTime,
              let minutes = RTWeekday.minutes(from: airTime)
        else { return nil }

        let todayIndex = (calendar.component(.weekday, from: now) + 5) % 7 // 周一 = 0
        let targetIndex = weekday - 1
        var delta = (targetIndex - todayIndex + 7) % 7
        if delta == 0 {
            let comps = calendar.dateComponents([.hour, .minute], from: now)
            let nowMinutes = (comps.hour ?? 0) * 60 + (comps.minute ?? 0)
            if minutes < nowMinutes { delta = 7 }
        }
        let start = calendar.startOfDay(for: now)
        guard let day = calendar.date(byAdding: .day, value: delta, to: start) else { return nil }
        return calendar.date(byAdding: .minute, value: minutes, to: day)
    }

    /// 下次更新文案："今天 20:00" / "明天 22:00" / "周一 21:00"
    func nextUpdateText(now: Date = Date(), calendar: Calendar = .current) -> String? {
        guard let date = nextUpdateDate(now: now, calendar: calendar),
              let airTime,
              let weekday
        else { return nil }

        let days = calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: now),
            to: calendar.startOfDay(for: date)
        ).day ?? 0

        let label: String
        switch days {
        case 0: label = "今天"
        case 1: label = "明天"
        case 2: label = "后天"
        default: label = RTWeekday.name(weekday)
        }
        return "\(label) \(airTime)"
    }

    /// 追剧列表第四行："今天 20:00 更新"
    func updateBadgeText(now: Date = Date()) -> String? {
        guard let text = nextUpdateText(now: now) else { return nil }
        return "\(text) 更新"
    }
}

extension Movie {
    /// "2024 · 166 分钟"
    var subtitle: String { "\(year) · \(runtime) 分钟" }

    /// "未评分" / "4.5"
    var ratingText: String {
        rating <= 0 ? "未评分" : String(format: "%.1f", rating)
    }

    /// "未评分" / "4.5 分"
    var ratingWithUnit: String {
        rating <= 0 ? "未评分" : String(format: "%.1f 分", rating)
    }
}

// MARK: - 星期工具

enum RTWeekday {
    /// 下标 0 = 周一
    static let names = ["周一", "周二", "周三", "周四", "周五", "周六", "周日"]

    /// 1...7 → 周一…周日
    static func name(_ weekday: Int) -> String {
        guard (1...7).contains(weekday) else { return "" }
        return names[weekday - 1]
    }

    /// "HH:mm" → 从 0 点起的分钟数
    static func minutes(from airTime: String) -> Int? {
        let parts = airTime.split(separator: ":")
        guard parts.count == 2,
              let hour = Int(parts[0]),
              let minute = Int(parts[1]),
              (0...23).contains(hour),
              (0...59).contains(minute)
        else { return nil }
        return hour * 60 + minute
    }

    /// (0, 0) → "00:00"
    static func timeText(hour: Int, minute: Int) -> String {
        String(format: "%02d:%02d", hour, minute)
    }
}

// MARK: - 派生聚合

/// 首页「即将更新」的一行
struct UpcomingUpdate: Identifiable, Hashable, Sendable {
    let series: Series
    let nextDate: Date
    /// "今天 20:00"
    let timeText: String
    /// 即将播出的集数
    let episode: Int

    var id: String { series.id }

    /// "第 13 集"
    var episodeText: String { "第 \(episode) 集" }
}

/// 统计口径（首页统计卡 / 我的页共用）
struct LibraryStats: Hashable, Sendable {
    /// 所有类型「正在追」的剧集数
    var watching: Int
    /// 待看剧集 + 待看电影
    var planned: Int
    /// 已看完剧集 + 已看电影
    var completed: Int
    var animeCompleted: Int
    var tvCompleted: Int
    var movieSeen: Int
}
