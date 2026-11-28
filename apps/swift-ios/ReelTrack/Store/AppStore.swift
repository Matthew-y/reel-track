import Foundation
import Observation

/// 全局数据与导航状态。所有数据修改都必须走本类的方法（方法内部会立即持久化）。
@MainActor
@Observable
final class AppStore {

    // MARK: - 数据

    private(set) var series: [Series]
    private(set) var movies: [Movie]
    private(set) var appearance: AppearanceSettings
    /// 更新提醒开关（refactor-ui.md §3），仅作偏好保存，暂无系统通知
    private(set) var reminderEnabled: Bool

    // MARK: - 导航状态（RootTabView 绑定）

    var selectedTab: RTTab = .home
    var homePath: [Route] = []
    var seriesPath: [Route] = []
    var moviePath: [Route] = []
    var profilePath: [Route] = []

    // MARK: - 一次性提示

    /// 需要弹「标记为已看完？」的剧集 id（由 setSeriesProgress 等写入，详情页消费后清空）。
    var pendingCompletionPrompt: String?

    /// 时钟校准计数：跨天 / 回到前台时自增，触发依赖「今天」的视图重算。
    /// 文案本身都是按 Date() 即时算的，这里只负责让界面重新读一次。
    private(set) var clockTick = 0

    // MARK: - 持久化

    private let defaults: UserDefaults
    private static let storageKey = "reeltrack.state.v1"

    private struct PersistedState: Codable {
        var series: [Series]
        var movies: [Movie]
        var appearance: AppearanceSettings
        var reminderEnabled: Bool

        enum CodingKeys: String, CodingKey {
            case series, movies, appearance, reminderEnabled
        }

        init(series: [Series], movies: [Movie], appearance: AppearanceSettings, reminderEnabled: Bool) {
            self.series = series
            self.movies = movies
            self.appearance = appearance
            self.reminderEnabled = reminderEnabled
        }

        /// 兼容旧数据：早期版本 `appearance` 是 "system"/"light"/"dark" 字符串，且没有 `reminderEnabled`。
        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            series = try container.decode([Series].self, forKey: .series)
            movies = try container.decode([Movie].self, forKey: .movies)
            reminderEnabled = (try? container.decodeIfPresent(Bool.self, forKey: .reminderEnabled)) ?? true
            if let settings = try? container.decode(AppearanceSettings.self, forKey: .appearance) {
                appearance = settings
            } else if let legacy = try? container.decode(String.self, forKey: .appearance) {
                appearance = AppearanceSettings(followSystem: legacy == "system", darkMode: legacy == "dark")
            } else {
                appearance = AppearanceSettings()
            }
        }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.storageKey),
           let state = try? JSONDecoder().decode(PersistedState.self, from: data) {
            self.series = state.series.map(Self.repair)
            self.movies = state.movies
            self.appearance = state.appearance
            self.reminderEnabled = state.reminderEnabled
        } else {
            self.series = SeedData.series
            self.movies = SeedData.movies
            self.appearance = AppearanceSettings()
            self.reminderEnabled = true
        }

        // 截图 / 调试用：`simctl launch <device> <bundleID> -rtTab 2` 直接打开指定 Tab
        if let raw = UserDefaults.standard.string(forKey: "rtTab"),
           let value = Int(raw),
           let tab = RTTab(rawValue: value) {
            selectedTab = tab
        }
    }

    /// 修复历史数据里「已看完」却仍是「更新中」的旧记录（早期版本遗留）。
    private static func repair(_ item: Series) -> Series {
        guard item.watch == .completed, item.release == .releasing else { return item }
        var fixed = item
        fixed.release = .finished
        fixed.weekday = nil
        fixed.airTime = nil
        return fixed
    }

    /// 重新校准当前时间（启动、回到前台、跨天时调用）
    func refreshClock() {
        clockTick &+= 1
    }

    /// 立即写入 UserDefaults（所有修改方法内部已调用，一般无需手动调）
    func persist() {
        let state = PersistedState(
            series: series,
            movies: movies,
            appearance: appearance,
            reminderEnabled: reminderEnabled
        )
        guard let data = try? JSONEncoder().encode(state) else { return }
        defaults.set(data, forKey: Self.storageKey)
    }

    /// 清空本地数据并恢复设计稿种子数据（调试用）
    func resetToSeed() {
        series = SeedData.series
        movies = SeedData.movies
        appearance = AppearanceSettings()
        reminderEnabled = true
        persist()
    }

    // MARK: - 查询

    func series(id: String) -> Series? {
        series.first { $0.id == id }
    }

    func movie(id: String) -> Movie? {
        movies.first { $0.id == id }
    }

    var watchingSeries: [Series] { series.filter { $0.watch == .watching } }
    var plannedSeries: [Series] { series.filter { $0.watch == .planned } }
    var completedSeries: [Series] { series.filter { $0.watch == .completed } }

    var plannedMovies: [Movie] { movies.filter { $0.watch == .planned } }
    var seenMovies: [Movie] { movies.filter { $0.watch == .seen } }

    /// 追剧页：按子类 + 更新状态筛选，保持种子顺序
    func series(in kind: MediaKind, filter: SeriesFilter = .all) -> [Series] {
        series.filter { $0.kind == kind && filter.matches($0) }
    }

    /// 追剧页：按子类 + 观看状态分组
    func series(in kind: MediaKind, watch: SeriesWatch) -> [Series] {
        series.filter { $0.kind == kind && $0.watch == watch }
    }

    /// 电影页
    func movies(in filter: MovieFilter) -> [Movie] {
        movies.filter { filter.matches($0) }
    }

    /// 首页「即将更新」：更新中的已排期作品，按下次更新升序，最多 4 条
    var upcomingUpdates: [UpcomingUpdate] {
        let now = Date()
        let all = series.compactMap { item -> UpcomingUpdate? in
            guard item.watch == .watching,
                  let date = item.nextUpdateDate(now: now),
                  let text = item.nextUpdateText(now: now)
            else { return nil }
            return UpcomingUpdate(series: item, nextDate: date, timeText: text, episode: item.nextEpisode)
        }
        return Array(all.sorted { $0.nextDate < $1.nextDate }.prefix(4))
    }

    /// 统计口径（design-spec §5.2）
    var stats: LibraryStats {
        LibraryStats(
            watching: series.filter { $0.watch == .watching }.count,
            planned: series.filter { $0.watch == .planned }.count
                + movies.filter { $0.watch == .planned }.count,
            completed: series.filter { $0.watch == .completed }.count
                + movies.filter { $0.watch == .seen }.count,
            animeCompleted: series.filter { $0.kind == .anime && $0.watch == .completed }.count,
            tvCompleted: series.filter { $0.kind == .tv && $0.watch == .completed }.count,
            movieSeen: movies.filter { $0.watch == .seen }.count
        )
    }

    // MARK: - 导航

    /// 在当前 Tab 的栈上 push
    func push(_ route: Route) {
        switch selectedTab {
        case .home: homePath.append(route)
        case .series: seriesPath.append(route)
        case .movie: moviePath.append(route)
        case .profile: profilePath.append(route)
        }
    }

    func openSeries(_ id: String) { push(.series(id)) }
    func openMovie(_ id: String) { push(.movie(id)) }

    func popLast() {
        switch selectedTab {
        case .home: if !homePath.isEmpty { homePath.removeLast() }
        case .series: if !seriesPath.isEmpty { seriesPath.removeLast() }
        case .movie: if !moviePath.isEmpty { moviePath.removeLast() }
        case .profile: if !profilePath.isEmpty { profilePath.removeLast() }
        }
    }

    /// 清空所有 Tab 的 push 栈
    func resetPaths() {
        homePath = []
        seriesPath = []
        moviePath = []
        profilePath = []
    }

    /// 切 Tab 并清空栈（首页「查看全部正在观看」等跨 Tab 跳转用）
    func switchTab(_ tab: RTTab) {
        selectedTab = tab
        resetPaths()
    }

    // MARK: - 剧集增删改

    @discardableResult
    func addSeries(
        kind: MediaKind,
        title: String,
        year: Int,
        total: Int,
        current: Int = 0,
        watch: SeriesWatch = .planned,
        release: ReleaseState = .releasing,
        weekday: Int? = 5,
        airTime: String? = "20:00",
        note: String = ""
    ) -> String {
        var item = Series(
            kind: kind.isSeries ? kind : .anime,
            title: title,
            year: year,
            total: total,
            current: current,
            watch: watch,
            release: release,
            weekday: weekday,
            airTime: airTime,
            note: note
        )
        if watch == .completed { item.current = item.total }
        if watch == .planned { item.current = 0 }
        item = sanitize(item)
        series.append(item)
        persist()
        return item.id
    }

    func updateSeries(_ value: Series) {
        guard let index = series.firstIndex(where: { $0.id == value.id }) else { return }
        series[index] = sanitize(value)
        persist()
    }

    func deleteSeries(id: String) {
        series.removeAll { $0.id == id }
        if pendingCompletionPrompt == id { pendingCompletionPrompt = nil }
        persist()
    }

    /// 改观看状态：待看 → 集数归 0；已看完 → 集数置为总集数
    func setSeriesWatch(id: String, watch: SeriesWatch) {
        guard let index = series.firstIndex(where: { $0.id == id }) else { return }
        series[index].watch = watch
        switch watch {
        case .planned:
            series[index].current = 0
        case .completed:
            // 已看完的作品不再更新：更新状态自动置为已完结，并清掉更新时间
            series[index].current = series[index].total
            series[index].release = .finished
            series[index].weekday = nil
            series[index].airTime = nil
        case .watching:
            break
        }
        persist()
    }

    /// 改集数（自动 clamp、待看自动转正在追）。返回是否需要弹「标记为已看完？」。
    @discardableResult
    func setSeriesProgress(id: String, to value: Int) -> Bool {
        guard let index = series.firstIndex(where: { $0.id == id }) else { return false }
        let clamped = min(max(value, 0), series[index].total)
        series[index].current = clamped
        if clamped > 0, series[index].watch == .planned {
            series[index].watch = .watching
        }
        let needsPrompt = clamped == series[index].total && series[index].watch != .completed
        if needsPrompt { pendingCompletionPrompt = id }
        persist()
        return needsPrompt
    }

    /// 步进 ±1，返回是否需要弹「标记为已看完？」
    @discardableResult
    func stepSeriesProgress(id: String, by delta: Int) -> Bool {
        guard let current = series(id: id)?.current else { return false }
        return setSeriesProgress(id: id, to: current + delta)
    }

    /// 直接完成（弹窗确认后调用）
    func markSeriesCompleted(id: String) {
        setSeriesWatch(id: id, watch: .completed)
        if pendingCompletionPrompt == id { pendingCompletionPrompt = nil }
    }

    /// 移回正在追（集数保留）
    func moveSeriesToWatching(id: String) {
        setSeriesWatch(id: id, watch: .watching)
    }

    /// 改更新状态；改为已完结时清空星期与时间
    func setSeriesRelease(id: String, release: ReleaseState) {
        guard let index = series.firstIndex(where: { $0.id == id }) else { return }
        series[index].release = release
        if release == .finished {
            series[index].weekday = nil
            series[index].airTime = nil
        } else {
            if series[index].weekday == nil { series[index].weekday = 5 }
            if series[index].airTime == nil { series[index].airTime = "20:00" }
        }
        persist()
    }

    /// 更新时间页「完成」后写回
    func setSeriesSchedule(id: String, weekday: Int?, airTime: String?) {
        guard let index = series.firstIndex(where: { $0.id == id }) else { return }
        series[index].weekday = weekday
        series[index].airTime = airTime
        if series[index].release == .finished, weekday != nil {
            series[index].release = .releasing
        }
        persist()
    }

    func clearCompletionPrompt() {
        pendingCompletionPrompt = nil
    }

    // MARK: - 电影增删改

    @discardableResult
    func addMovie(title: String, year: Int, runtime: Int, rating: Double = 0) -> String {
        let item = Movie(
            title: title,
            year: year,
            runtime: max(0, runtime),
            watch: .planned,
            rating: clampRating(rating)
        )
        movies.append(item)
        persist()
        return item.id
    }

    func updateMovie(_ value: Movie) {
        guard let index = movies.firstIndex(where: { $0.id == value.id }) else { return }
        var item = value
        item.runtime = max(0, item.runtime)
        item.rating = clampRating(item.rating)
        movies[index] = item
        persist()
    }

    func deleteMovie(id: String) {
        movies.removeAll { $0.id == id }
        persist()
    }

    func setMovieWatch(id: String, watch: MovieWatch) {
        guard let index = movies.firstIndex(where: { $0.id == id }) else { return }
        movies[index].watch = watch
        persist()
    }

    func setMovieRating(id: String, rating: Double) {
        guard let index = movies.firstIndex(where: { $0.id == id }) else { return }
        movies[index].rating = clampRating(rating)
        persist()
    }

    // MARK: - 外观与提醒

    /// 跟随系统：开启后忽略手动深浅，随 iOS 切换
    func setFollowSystem(_ enabled: Bool) {
        appearance.followSystem = enabled
        persist()
    }

    /// 手动深色：仅在不跟随系统时生效
    func setDarkMode(_ enabled: Bool) {
        guard !appearance.followSystem else { return }
        appearance.darkMode = enabled
        persist()
    }

    func setReminder(_ enabled: Bool) {
        reminderEnabled = enabled
        persist()
    }

    // MARK: - 内部

    private func clampRating(_ value: Double) -> Double {
        min(5, max(0, (value * 2).rounded() / 2))
    }

    private func sanitize(_ value: Series) -> Series {
        var item = value
        if item.kind == .movie { item.kind = .anime }
        item.total = max(1, item.total)
        item.current = min(max(0, item.current), item.total)
        // 状态不变式：已看完的作品不会再更新，更新状态必须是已完结
        if item.watch == .completed { item.release = .finished }
        if item.release == .finished {
            item.weekday = nil
            item.airTime = nil
        } else {
            if item.weekday == nil { item.weekday = 5 }
            if item.airTime == nil { item.airTime = "20:00" }
        }
        return item
    }

    // MARK: - 数据导入与导出

    /// 导出为备份 JSON（prettyPrinted + sortedKeys，方便用户自己查看 / 备份）
    func makeBackupData() throws -> Data {
        let backup = BackupFile(series: series, movies: movies)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(backup)
    }

    /// 按作品名称合并导入：已存在的同名词条保持原样，不覆盖已有进度。
    /// - Returns: 新增 / 跳过的条数，便于回显
    @discardableResult
    func importBackup(_ data: Data) throws -> ImportSummary {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        guard let backup = try? decoder.decode(BackupFile.self, from: data) else {
            throw BackupError.unrecognized
        }
        guard backup.app == "ReelTrack", backup.version <= BackupFile.currentVersion else {
            throw BackupError.unrecognized
        }
        guard !backup.series.isEmpty || !backup.movies.isEmpty else {
            throw BackupError.empty
        }

        var summary = ImportSummary()

        // 同名（忽略大小写与首尾空白）即视为同一部作品；剧集再区分动漫 / 美剧
        var seriesKeys = Set(series.map { Self.seriesKey($0) })
        for item in backup.series {
            let key = Self.seriesKey(item)
            guard !seriesKeys.contains(key) else {
                summary.skippedSeries += 1
                continue
            }
            seriesKeys.insert(key)

            var copy = sanitize(item)
            copy.id = UUID().uuidString      // 重新分配 id，避免与现有记录冲突
            copy.title = copy.title.trimmingCharacters(in: .whitespacesAndNewlines)
            series.append(copy)
            summary.addedSeries += 1
        }

        var movieKeys = Set(movies.map { Self.movieKey($0) })
        for item in backup.movies {
            let key = Self.movieKey(item)
            guard !movieKeys.contains(key) else {
                summary.skippedMovies += 1
                continue
            }
            movieKeys.insert(key)

            var copy = item
            copy.id = UUID().uuidString
            copy.title = copy.title.trimmingCharacters(in: .whitespacesAndNewlines)
            copy.rating = clampRating(item.rating)
            copy.runtime = max(0, item.runtime)
            movies.append(copy)
            summary.addedMovies += 1
        }

        if summary.addedCount > 0 {
            persist()
        }
        return summary
    }

    private static func seriesKey(_ item: Series) -> String {
        item.title.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() + "#" + item.kind.rawValue
    }

    private static func movieKey(_ item: Movie) -> String {
        item.title.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}
