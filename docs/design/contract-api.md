# ReelTrack 基础层 API 契约

面向：即将实现各个屏幕的同学（看不到基础层代码，只应看这一份 + `.orchestration/spec/` 两份规范）。
事实来源：本文件 + `ReelTrack/Design/*.swift` + `ReelTrack/Models/*.swift` + `ReelTrack/Store/AppStore.swift`。
本文件中的签名已与代码逐条核对（写于 2026-11-17）。**改屏幕时不要修改基础层文件**（Design / Models / Store / RootTabView / ReelTrackApp），需要新组件请先问编排者。

---

## 0. 30 秒上手

```swift
struct MovieListView: View {
    @Environment(AppStore.self) private var store   // 只读访问
    @State private var filter: MovieFilter = .planned

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                RTSegmented(MovieFilter.segmentOptions, selection: $filter)
                    .rtSegmentedStandalone()

                RTSection("待看 · \(items.count) 部") {
                    RTCard {
                        ForEach(Array(items.enumerated()), id: \.element.id) { index, movie in
                            RTMediaRow(
                                title: movie.title,
                                subtitle: movie.subtitle,
                                showsDivider: index > 0,
                                onTap: { store.openMovie(movie.id) }
                            )
                        }
                    }
                }
            }
            .padding(.bottom, 22)
        }
        .rtRootChrome("电影")          // 大标题 + navBg 导航栏 + 页面底色
    }
}
```

约定：

| 事项 | 约定 |
|---|---|
| store 取用 | `@Environment(AppStore.self) private var store`（`ReelTrackApp` 已注入） |
| 需要绑定 store 的可写属性时 | 在 `body` 里写 `@Bindable var store = store`（只有 `selectedTab` / 各 `*Path` / `pendingCompletionPrompt` 可写） |
| 数据修改 | 一律调 `store.xxx()` 方法，**不要**直接改 `store.series[i]`（`private(set)`，也保证持久化） |
| 页面根容器 | `ScrollView { VStack(spacing: 0) { ... } }`，底部留白 22（有 Tab bar）/ 38（详情页） |
| 卡片左右边距 | `RTCard` / `RTStatCard` 自带 16，不要再加 `.padding(.horizontal)` |
| 分割线 | 行组件自带顶部 0.5 pt 分割线；**卡片第一行传 `showsDivider: false`** |
| 字号 | 全部用 `RTFont.*` 或 `.system(size:weight:)`，禁止 Dynamic Type 语义字体（`.body` / `.headline`） |
| 颜色 | 全部用 `RTColor.*`，禁止 `Color.gray` / `Color(.systemGray5)` 之类 |
| 数字 | 统计数字、集数、百分比、评分、时间加 `.monospacedDigit()` |

---

## 1. 构建与运行（本机必读）

```bash
cd apps/swift-ios
xcodegen generate                       # 新增文件后必须重跑（sources 自动收录 ReelTrack/）

xcodebuild -scheme ReelTrack \
  -destination 'platform=iOS Simulator,name=iPhone 16 Pro,OS=18.6' \
  -derivedDataPath build/DerivedData \
  OTHER_SWIFT_FLAGS="-disable-sandbox" \
  build
```

- **`OTHER_SWIFT_FLAGS="-disable-sandbox"` 不能省**。本机 `sandbox-exec` 无法嵌套，Swift 宏插件进程会启动失败，`@Observable` 会报 `external macro implementation type 'ObservationMacros.ObservableMacro' could not be found ... produced malformed response`。这不是代码问题。
- `-derivedDataPath build/DerivedData` 是为了避开系统 DerivedData 的写入限制，`build/` 已在 `.gitignore`。
- 安装 & 启动 & 截图：

```bash
xcrun simctl install booted build/DerivedData/Build/Products/Debug-iphonesimulator/ReelTrack.app
xcrun simctl launch booted com.chao.reeltrack -rtTab 2      # 0 首页 / 1 追剧 / 2 电影 / 3 我的（截图专用参数）
xcrun simctl io booted screenshot shot.png
xcrun simctl ui booted appearance dark                    # 切深色；light 切回
```

---

## 2. 数据模型（`apps/swift-ios/ReelTrack/Models/Models.swift`）

### 2.1 枚举

```swift
enum MediaKind: String, Codable, CaseIterable, Hashable, Identifiable, Sendable {
    case anime, tv, movie
    var displayName: String    // 动漫 / 美剧 / 电影
    var isSeries: Bool         // 非 .movie
    static var seriesKinds: [MediaKind]   // [.anime, .tv]
}

enum SeriesWatch: String, Codable, CaseIterable, Hashable, Identifiable, Sendable {
    case planned, watching, completed     // displayName：待看 / 正在追 / 已看完
}

enum MovieWatch: String, Codable, CaseIterable, Hashable, Identifiable, Sendable {
    case planned, seen                    // displayName：待看 / 已看
}

enum ReleaseState: String, Codable, CaseIterable, Hashable, Identifiable, Sendable {
    case releasing, finished              // displayName：更新中 / 已完结
}

/// 外观偏好：两个开关（refactor-ui.md §2.3），不再有独立的「外观设置」页
struct AppearanceSettings: Codable, Hashable, Sendable {
    var followSystem: Bool                // 默认 true
    var darkMode: Bool                    // 默认 false，仅 followSystem == false 时生效
    var colorScheme: ColorScheme?         // followSystem → nil
}

enum SeriesFilter: String, CaseIterable, Hashable, Identifiable, Sendable {
    case all, releasing, finished         // displayName：全部 / 更新中 / 已完结
    func matches(_ series: Series) -> Bool
}

enum MovieFilter: String, CaseIterable, Hashable, Identifiable, Sendable {
    case planned, seen                    // displayName：待看 / 已看
    func matches(_ movie: Movie) -> Bool
    var watch: MovieWatch
}
```

所有枚举都 `Identifiable`（`id` 为 rawValue），可直接 `ForEach(SeriesFilter.allCases)`，也可用下面这些现成选项数组（定义在 `Components.swift` 末尾）：

```swift
MediaKind.segmentOptions            // [RTSegmentedOption<MediaKind>]
SeriesWatch.segmentOptions          // 待看 / 正在追 / 已看完
MovieWatch.segmentOptions           // 待看 / 已看
ReleaseState.segmentOptions         // 更新中 / 已完结
MovieFilter.segmentOptions          // 待看 / 已看
SeriesFilter.chipTitles             // ["全部", "更新中", "已完结"]（仅文案）
```

### 2.2 结构体

```swift
struct Series: Identifiable, Codable, Hashable, Sendable {
    var id: String
    var kind: MediaKind        // 仅 .anime / .tv
    var title: String
    var year: Int
    var total: Int             // 总集数 ≥ 1
    var current: Int           // 0...total
    var watch: SeriesWatch
    var release: ReleaseState
    var weekday: Int?          // 1 = 周一 … 7 = 周日；已完结为 nil
    var airTime: String?       // "HH:mm"；已完结为 nil
    var note: String

    init(id: String = UUID().uuidString, kind: MediaKind = .anime,
         title: String = "", year: Int = 当前年份, total: Int = 1, current: Int = 0,
         watch: SeriesWatch = .planned, release: ReleaseState = .releasing,
         weekday: Int? = 5, airTime: String? = "20:00", note: String = "")
}

struct Movie: Identifiable, Codable, Hashable, Sendable {
    var id: String
    var title: String
    var year: Int
    var runtime: Int           // 片长（分钟），未知为 0
    var watch: MovieWatch
    var rating: Double         // 0...5，0 表示未评分

    init(id: String = UUID().uuidString, title: String = "", year: Int = 当前年份,
         runtime: Int = 0, watch: MovieWatch = .planned, rating: Double = 0)
}
```

### 2.3 派生计算（**不要自己在屏幕里重算**）

`Series` 扩展：

| 成员 | 说明 | 例 |
|---|---|---|
| `var progress: Double` | 0...1 | 0.428 |
| `var percent: Int` | 四舍五入整数百分比 | 43 |
| `var subtitle: String` | 媒体行副标题 | `动漫 · 12 / 28 集` |
| `var nextEpisode: Int` | 下一集（到顶停在 total） | 13 |
| `var episodeText: String` | 更新行第二行 | `第 13 集` |
| `var detailProgressText: String` | 详情进度卡说明 | `43% · 还剩 16 集` / `0% · 尚未开始` / `100% · 已全部看完` |
| `var sheetProgressText: String` | 进度 sheet 说明 | `83% · 共 24 集` |
| `var hasSchedule: Bool` | 更新中且已设星期+时间 | — |
| `func nextUpdateDate(now: Date = Date(), calendar: Calendar = .current) -> Date?` | 下次更新时刻 | — |
| `func nextUpdateText(now: Date = Date(), calendar: Calendar = .current) -> String?` | `今天 20:00` / `明天 22:00` / `周一 21:00` | — |
| `func updateBadgeText(now: Date = Date()) -> String?` | 追剧列表第四行 | `今天 20:00 更新` |

`Movie` 扩展：`subtitle`（`2024 · 166 分钟`）、`ratingText`（`未评分` / `4.5`）、`ratingWithUnit`（`未评分` / `4.5 分`）。

其他：

```swift
enum RTWeekday {
    static let names: [String]                                  // ["周一" … "周日"]
    static func name(_ weekday: Int) -> String                  // 1...7
    static func minutes(from airTime: String) -> Int?           // "20:30" → 1230
    static func timeText(hour: Int, minute: Int) -> String      // → "20:30"
}

struct UpcomingUpdate: Identifiable, Hashable, Sendable {
    let series: Series
    let nextDate: Date
    let timeText: String     // "今天 20:00"
    let episode: Int
    var id: String           // series.id
    var episodeText: String  // "第 13 集"
}

struct LibraryStats: Hashable, Sendable {
    var watching: Int        // 正在追
    var planned: Int         // 待看（剧集+电影）
    var completed: Int       // 已看完 + 已看
    var animeCompleted: Int
    var tvCompleted: Int
    var movieSeen: Int
}
```

---

## 3. AppStore（`apps/swift-ios/ReelTrack/Store/AppStore.swift`）

```swift
@MainActor @Observable final class AppStore
```

### 3.1 可读数据

```swift
private(set) var series: [Series]          // 顺序即列表顺序
private(set) var movies: [Movie]
private(set) var appearance: AppearanceSettings
private(set) var reminderEnabled: Bool     // 「更新提醒」开关，仅保存偏好
```

### 3.2 查询

```swift
func series(id: String) -> Series?
func movie(id: String) -> Movie?

var watchingSeries: [Series]               // watch == .watching（全部类型）
var plannedSeries: [Series]
var completedSeries: [Series]
var plannedMovies: [Movie]
var seenMovies: [Movie]

func series(in kind: MediaKind, filter: SeriesFilter = .all) -> [Series]   // 追剧页主查询
func series(in kind: MediaKind, watch: SeriesWatch) -> [Series]            // 分组用
func movies(in filter: MovieFilter) -> [Movie]                            // 电影页主查询

var upcomingUpdates: [UpcomingUpdate]      // 已排序、最多 4 条（首页「即将更新」直接用）
var stats: LibraryStats                    // 首页统计卡 / 我的页统计
```

### 3.3 导航（每个 Tab 的栈由 store 持有）

```swift
var selectedTab: RTTab                     // 可写；RootTabView 已绑定
var homePath: [Route]                      // 一般不要直接改
var seriesPath: [Route]
var moviePath: [Route]
var profilePath: [Route]

func push(_ route: Route)                  // push 到「当前 Tab」
func openSeries(_ id: String)              // == push(.series(id))
func openMovie(_ id: String)               // == push(.movie(id))
func popLast()
func resetPaths()                          // 清空 4 个栈
func switchTab(_ tab: RTTab)               // 切 Tab + 清栈（首页「查看全部正在观看」→ 追剧）
```

- 切 Tab 时 `RootTabView` 会自动 `resetPaths()`（规范要求：切 Tab 清栈）。
- push 之后由 `RootTabView` 的 `navigationDestination(for: Route.self)` 渲染 `SeriesDetailView(seriesID:)` / `MovieDetailView(movieID:)`。

### 3.4 剧集修改

```swift
@discardableResult
func addSeries(kind: MediaKind, title: String, year: Int, total: Int,
               current: Int = 0, watch: SeriesWatch = .planned,
               release: ReleaseState = .releasing,
               weekday: Int? = 5, airTime: String? = "20:00",
               note: String = "") -> String          // 返回新 id；内部 clamp / 已看完置满 / 待看归零

func updateSeries(_ value: Series)                   // 按 id 覆盖（编辑保存用），内部同样 clamp
func deleteSeries(id: String)

func setSeriesWatch(id: String, watch: SeriesWatch)  // .planned → current = 0；.completed → current = total
@discardableResult
func setSeriesProgress(id: String, to value: Int) -> Bool
// clamp 到 0...total；待看且 >0 自动转正在追；
// 返回值 == true 表示「已加满且未完成」，同时写入 pendingCompletionPrompt
@discardableResult
func stepSeriesProgress(id: String, by delta: Int) -> Bool   // 同上，delta 一般 ±1

func markSeriesCompleted(id: String)                 // 确认弹窗里调用：状态→已看完、集数→总集数、更新状态→已完结（清空星期/时间）
func moveSeriesToWatching(id: String)                // 集数保留
func setSeriesRelease(id: String, release: ReleaseState)     // .finished 会清空 weekday/airTime
func setSeriesSchedule(id: String, weekday: Int?, airTime: String?)  // 更新时间页「完成」
func clearCompletionPrompt()
var pendingCompletionPrompt: String?                 // 可写；配合 alert 使用（见 §8.5）
```

### 3.5 电影修改

```swift
@discardableResult
func addMovie(title: String, year: Int, runtime: Int, rating: Double = 0) -> String
// 新建电影状态固定为 .planned（规范 3.10 保存校验），评分保留

func updateMovie(_ value: Movie)
func deleteMovie(id: String)
func setMovieWatch(id: String, watch: MovieWatch)
func setMovieRating(id: String, rating: Double)      // 内部 clamp 0...5 并取 0.5 步进
```

### 3.6 外观、提醒与持久化

```swift
func setFollowSystem(_ enabled: Bool)        // 「跟随系统」开关
func setDarkMode(_ enabled: Bool)            // 「深色模式」开关；followSystem 为 true 时忽略
func setReminder(_ enabled: Bool)            // 「更新提醒」开关
func persist()                               // 所有修改方法内部已调用，一般不用管
func resetToSeed()                           // 调试：恢复 §5.3 种子数据
```

持久化：`UserDefaults` 键 `reeltrack.state.v1`，JSON 存 `{ series, movies, appearance, reminderEnabled }`，首次启动装载 `SeedData`。旧数据的 `appearance: "system"` 字符串会在解码时迁移成新结构。

---

## 4. 设计令牌（`apps/swift-ios/ReelTrack/Design/Tokens.swift`）

### 4.1 `RTColor` 全清单

按 tokens.md §1。每个都是深浅两套的动态色，随 `preferredColorScheme` 即时切换。

| 分类 | 令牌 |
|---|---|
| 底色 | `bgGrouped` `bgCard` `navBg` `pressBg` `sheetNavBg` `tabBg` |
| 文字 | `label` `label2` `label3` |
| 线条 / 填充 | `separator` `fill1` `fill2` `fill3` `grabber` `scrim` |
| 强调 | `blue` `bluePress` `blueText` `orange` `orangeText` `green` `greenText` `redText` `starOff` |
| 徽章 | `badgeOrangeText` `badgeOrangeBg` `badgeGreenText` `badgeGreenBg` `badgeBlueText` `badgeBlueBg` `badgeGrayText` `badgeGrayBg` |
| 弹窗 | `alertBg` `alertLine` `tabInactive` |
| sheet 抬升（tokens §1.4） | `sheetBg` `sheetCard` `sheetPress` `sheetFill3` |
| 分段选中底 | `segOn` |

**sheet 内用抬升色**：sheet 里的卡片背景用 `RTColor.sheetCard`（`RTCard(background: RTColor.sheetCard)`），进度 sheet 的卡用 `RTProgressCard(background: RTColor.sheetCard)`，sheet 页面底色用 `RTColor.sheetBg`。屏幕（非 sheet）用 `bgCard` / `bgGrouped`。

### 4.2 `RTFont` 全清单

| 令牌 | 规格 | 用途 |
|---|---|---|
| `largeTitle` | 34 / 700 | 大标题（由原生 large title 渲染，一般不用） |
| `statNumber` | 22 / 600 | 统计大数字 |
| `navTitle` | 17 / 600 | 导航标题、sheet 标题、右侧「保存」 |
| `row` | 17 / 400 | 行标题、正文、表单值 |
| `rowMedium` | 17 / 500 | 媒体行标题、「/ 28 集」 |
| `button` | 17 / 600 | 主按钮 |
| `action` | 17 / 400 | 次级按钮、行操作、返回文字 |
| `actionMedium` | 17 / 500 | 次级按钮文字 |
| `sub` | 15 / 400 | 副标题、说明 |
| `subMedium` | 15 / 500 | — |
| `subEmphasis` | 15 / 600 | 下次更新时间值、更新行右侧时间 |
| `footnoteMedium` | 13 / 500 | 分区标题、chip |
| `footnote` | 13 / 400 | 脚注、进度说明 |
| `footnoteSemibold` | 13 / 600 | 评分文字 |
| `emptyBody` | 14 / 400 | 空状态正文 |
| `hint` | 12 / 400 | 表单提示、统计说明 |
| `badge` | 11 / 600 | 徽章 |
| `tabLabel` | 10 / 500 | Tab 标签（原生 Tab bar，一般不用） |
| `hugeNumber` | 44 / 700 | 大号集数 |
| `wheel` / `wheelSelected` | 19 / 400、19 / 500 | 时间滚轮 |
| `rating` | 13 / 600 | 评分 |

### 4.3 `RTMetrics` 全清单

| 令牌 | 值 | 用途 |
|---|---|---|
| `screenMargin` | 16 | 页面左右边距 |
| `sectionGap` | 20 | 分区垂直间距 |
| `firstSectionGap` | 10 | 首个分区距导航 |
| `sectionHeaderBottom` | 7 | 分区标题到卡片 |
| `rowMinHeight` | 44 | 行最小高 |
| `rowVPadding` | 9 | 行上下内边距 |
| `actionRowHeight` | 48 | 操作行 / 危险行 |
| `rowSpacing` | 10 | 行内元素间距 |
| `hairline` | 0.5 | 分割线 |
| `cardRadius` | 10 | 卡片圆角 |
| `badgeHeight` / `badgeRadius` / `badgeHPadding` | 20 / 6 / 7 | 徽章 |
| `barSmall` / `barLarge` | 4 / 6 | 进度条 |
| `segHeight` / `segRadius` / `segOnRadius` | 32 / 9 / 7 | 分段控件 |
| `chipHeight` / `chipHPadding` | 30 / 13 | chip |
| `buttonHeight` / `buttonRadius` | 50 / 12 | 主/次级按钮 |
| `compactButtonHeight` / `compactButtonRadius` | 40 / 10 | 空状态按钮 |
| `navHeight` / `navButtonSize` / `sheetNavHeight` | 44 / 44 / 50 | 导航 |
| `sheetBottomPadding` / `sheetContentBottom` / `sheetCornerRadius` | 28 / 20 / 12 | sheet |
| `contentMaxWidth` | 600 | iPad / 横屏内容最大宽 |
| `progressSheetHeight` | 340 | 进度 sheet 高度 |
| `counterWidth` | 108 | 大号集数宽度 |
| `stepperSize` | 44 | 步进按钮 |

---

## 5. 组件（`apps/swift-ios/ReelTrack/Design/Components.swift`）

> 每个组件已实现设计稿规格，**屏幕里不要再手写同样的样式**。

### 5.1 徽章 `RTBadge` — design-spec §2.6 / tokens §1.3

```swift
RTBadge(_ text: String, style: RTBadge.Style)      // .orange / .green / .blue / .gray
RTBadge(release: ReleaseState)                     // 更新中=橙 / 已完结=绿
RTBadge(seriesWatch: SeriesWatch)                  // 待看=灰 / 正在追=蓝 / 已看完=灰
RTBadge(movieWatch: MovieWatch)                    // 待看 / 已看 都是灰
```

### 5.2 进度条 `RTProgressBar` — §2.7

```swift
RTProgressBar(progress: Double, height: CGFloat = RTMetrics.barSmall)      // progress 0...1
RTProgressBar(current: Int, total: Int, height: CGFloat = RTMetrics.barSmall)
```
列表 4 pt、详情 / 进度 sheet 6 pt（传 `height: RTMetrics.barLarge`）。宽度动画 240 ms 已内置。

### 5.3 星级 — §2.12

```swift
RTStarDisplay(rating: Double, size: CGFloat = 13)      // 只读，点亮 = round(rating)，间距 6
RTStarInput(rating: Binding<Double>, size: CGFloat = 22)   // 可点，点同颗归零；触控高 44
RTRatingLabel(rating: Double)                          // 「★ 4.5」13/600 label2
```

### 5.4 分段 `RTSegmented` — §2.8

```swift
RTSegmented(_ options: [RTSegmentedOption<Value>], selection: Binding<Value>)
RTSegmentedOption(_ title: String, _ value: Value)     // 也可直接用 Xxx.segmentOptions

// 外边距（重要，用这两个修饰器，别自己写 padding）
view.rtSegmentedStandalone()   // 页面内独立：左右 16 / 上 4 / 下 2
view.rtSegmentedInCard()       // 卡片内：左右 16 / 上下 10
```

### 5.5 筛选 chip `RTChip` — §2.9

```swift
RTChip(_ title: String, isSelected: Bool, action: @escaping () -> Void)
```
自带 30 pt 高 + 上下 7 pt 触控外扩；横向排列用 `HStack(spacing: 8)` + 外层 `.padding(.horizontal, 16)`。

### 5.6 统计卡 `RTStatCard` — §2.10

```swift
RTStatItem(_ value: String, _ caption: String)          // 如 RTStatItem("6", "正在追")
RTStatCard(_ items: [RTStatItem])                       // 3 等分 + 列间分割线，自带左右 16
```

### 5.7 按钮 — §2.13

```swift
RTPrimaryButton(_ title: String, systemImage: String? = nil,
                size: RTPrimaryButton.Size = .regular,   // .regular 50 高 / .compact 40 高（空状态）
                isEnabled: Bool = true,
                action: @escaping () -> Void)            // .regular 自动撑满宽度

RTSecondaryButton(_ title: String, background: Color = RTColor.bgCard, action: @escaping () -> Void)   // 50 高、blueText；sheet 内传 RTColor.sheetCard
```
双按钮并排：`HStack(spacing: 10) { RTSecondaryButton("取消"){}; RTPrimaryButton("保存"){} }`（两者都撑满，1:1 等宽）。

### 5.8 空状态 `RTEmptyState` — §2.14

```swift
RTEmptyState(systemImage: String,
             title: String,
             message: String,
             actionTitle: String? = nil,
             action: (() -> Void)? = nil)   // 自带 54/34/34 内边距与 56 pt 圆底图标
```

### 5.9 卡片与分区 — §2.4

```swift
RTCard(background: Color = RTColor.bgCard) { ... }        // 圆角 10 + 左右 16，内部 VStack(spacing:0)
RTSection(_ title: String? = nil,
          topPadding: CGFloat = RTMetrics.sectionGap) { ... }
// 第一个分区传 topPadding: RTMetrics.firstSectionGap（10）
```
`RTSection` 的标题是 13/500 label2，标题与卡片间距 7。

### 5.10 说明文字 — §2.15.4 / §2.15.5

```swift
RTHint(_ text: String, isError: Bool = false)            // 12/17，上 7，左右 16
RTFootnote(_ text: String, alignment: TextAlignment = .leading)   // 13/19，上 7，左右 16
```

### 5.11 进度卡 `RTProgressCard` — §2.11

```swift
RTProgressCard(current: Binding<Int>,
               total: Int,
               summary: String,                    // 详情用 series.detailProgressText；sheet 用 series.sheetProgressText
               isEditable: Bool = false,           // true：数字变成数字键盘输入框（进度 sheet 用）
               background: Color = RTColor.bgCard, // sheet 内传 RTColor.sheetCard
               onTapCount: (() -> Void)? = nil)    // 点大号集数（详情页弹进度 sheet）
```
自带 **18/18/16 内边距**。进度 sheet 里的用法：外层 `VStack` 加 `.padding(.horizontal, 16)`（规范 3.12「外层上 18 / 左右 16」），卡片本身**不要**再加水平 padding。

### 5.12 时间滚轮 — §2.19

```swift
RTTimeWheel(hour: Binding<Int>, minute: Binding<Int>)   // 220 高，00–23 / 00–55 步长 5，居中选中带
RTWheelColumn(values: [Int], selection: Binding<Int>, format: @escaping (Int) -> String)
```

### 5.13 sheet 外壳 — §2.16

```swift
RTSheetScaffold(title: String,
                leadingTitle: String = "取消",
                trailingTitle: String? = nil,          // 如 "添加" / "保存"
                trailingEnabled: Bool = true,          // false → label3 + 不可点
                background: Color = RTColor.sheetBg,
                onLeading: (() -> Void)? = nil,        // nil → dismiss()
                onTrailing: (() -> Void)? = nil,
                @ViewBuilder content: () -> Content)
```
内部是 `NavigationStack + ScrollView`：**可以直接 push「更新时间」页**，返回时父视图状态（草稿）自动保留。

```swift
RTSheetHeader(title: String, subtitle: String? = nil)   // 无导航条的 sheet 顶部标题（进度 sheet）
```

### 5.14 其他

```swift
RTHairline()                                  // 0.5 pt separator
RTPlaceholder(_ text: String)                 // 仅占位屏幕用，正式实现后删掉
RTPressableStyle(pressedBackground: Color? = nil, pressedOpacity: Double = 1, cornerRadius: CGFloat = 0)
```
`RTPressableStyle` 用于自绘可点区域：行按下 `pressedBackground: RTColor.pressBg`；媒体行主内容 / 导航按钮用 `pressedOpacity: 0.6 / 0.45`。**不要**用 `.buttonStyle(.plain)` 后自己写按压态（除非只是图标）。

---

## 6. 行组件（`apps/swift-ios/ReelTrack/Design/Rows.swift`）

| 组件 | 签名 | 用途 / 规格 |
|---|---|---|
| `RTRow` | `RTRow(_ title: String, value: String? = nil, badge: RTBadge? = nil, showsChevron: Bool = false, showsDivider: Bool = true, titleStyle: RTRow.TitleStyle = .primary, valueStyle: RTRow.ValueStyle = .secondary, action: (() -> Void)? = nil)` | §2.4 文本行。17/17，9/16 内边距，最小高 44。`valueStyle: .emphasized` → 15/600 label（「下次更新」用）；`titleStyle: .empty` → 标题 17 label2（卡内空态单行）。`action == nil` 即只读。 |
| `RTActionRow` | `RTActionRow(_ title: String, tint: Color = RTColor.blueText, showsDivider: Bool = true, action: @escaping () -> Void)` | §2.4.5 操作行：居中 17 pt，高 48 |
| `RTDangerRow` | `RTDangerRow(_ title: String, showsDivider: Bool = true, action: @escaping () -> Void)` | 同上，红字 |
| `RTSelectRow` | `RTSelectRow(_ title: String, isSelected: Bool, showsDivider: Bool = true, action: @escaping () -> Void)` | 外观 / 更新星期：右侧 19 pt 蓝色 checkmark |
| `RTFormRow` | `RTFormRow(_ label: String, text: Binding<String>, placeholder: String = "", keyboard: UIKeyboardType = .default, showsDivider: Bool = true)` | §2.15 表单行：12 pt 间距、右对齐输入、聚焦变 pressBg |
| `RTMediaRow` | 见下 | §2.5 媒体行（列表核心）。第一行标题占满宽度，评分 / 徽章**靠右对齐** |
| `RTUpdateRow` | `RTUpdateRow(title: String, episode: String, time: String, showsDivider: Bool = true, action: @escaping () -> Void)` | 首页「即将更新」行：标题 17/500、`第 13 集` 15 label2、右侧 `今天 20:00` 15/600 |

```swift
RTMediaRow(title: String,
           subtitle: String,
           badge: RTBadge? = nil,
           rating: Double? = nil,        // 电影已看：标题右侧「★ 4.5」
           progress: Double? = nil,      // 0...1；nil 不画进度条（待看 / 电影）
           updateText: String? = nil,    // 追剧列表第四行，用 series.updateBadgeText()
           showsEllipsis: Bool = false,  // 右侧 44×44 更多按钮
           showsDivider: Bool = true,
           onTap: @escaping () -> Void,
           onMore: (() -> Void)? = nil)
```

媒体行排版固定：12/16/12/0 内边距、纵向 7 间距、标题单行截断、副标 15 pt、进度条 4 pt。**不要把 `RTMediaRow` 和 `RTRow` 混在同一个卡片里**（内边距不同会错位）。

---

## 7. 导航（`apps/swift-ios/ReelTrack/Design/Navigation.swift`）

```swift
enum RTTab: Int { case home, series, movie, profile }   // title：首页/追剧/电影/我的，icon：house/tv/film/person
enum Route: Hashable { case series(String); case movie(String) }
enum AddEditMode: Hashable { case add; case editSeries(String); case editMovie(String)
                             var isEditing: Bool }
```

### 7.1 屏幕外观（**每个屏幕必须调用其中一个**）

```swift
func rtRootChrome(_ title: String) -> some View
// 首页 / 追剧 / 电影 / 我的 根屏：large title + navBg 背景，无导航栏下边框

func rtDetailChrome(_ title: String, back: String, onBack: (() -> Void)? = nil) -> some View
// 详情 / 外观：inline 标题、自定义返回「‹ 文字」、隐藏 Tab bar、navBg 导航栏
// back 固定为来源分组名：剧集详情 "追剧"，电影详情 "电影"，外观 "我的"

func rtColumnWidth() -> some View   // 600 最大宽居中，RootTabView 已对每个 Stack 应用，屏幕里不用管
```

> 用 `rtRootChrome` / `rtDetailChrome` 后**不要**再写 `.navigationTitle` / `.toolbar(.hidden, for: .tabBar)` / `.background(RTColor.bgGrouped)`，它们已包含。

### 7.2 导航栏图标按钮

```swift
RTToolbarIconButton(_ systemImage: String, action: @escaping () -> Void)   // 44×44，22 pt，blue
```

用法：

```swift
.rtRootChrome("我的影视")
.toolbar {
    ToolbarItemGroup(placement: .topBarTrailing) {
        RTToolbarIconButton("magnifyingglass") { showSearch = true }
        RTToolbarIconButton("plus") { showAdd = true }
    }
}
```

详情右上 `ellipsis` 同理：`.toolbar { ToolbarItem(placement: .topBarTrailing) { RTToolbarIconButton("ellipsis") { showActions = true } } }`。

### 7.3 自绘导航条（仅在原生导航不可用的场合用）

```swift
RTCompactNavBar(title: String, backTitle: String? = nil, onBack: (() -> Void)? = nil,
                trailingSystemImage: String? = nil, onTrailing: (() -> Void)? = nil)   // 44 高

RTSheetNavBar(title: String, leadingTitle: String? = "取消", trailingTitle: String? = nil,
              trailingEnabled: Bool = true, onLeading: (() -> Void)? = nil,
              onTrailing: (() -> Void)? = nil)                                        // 50 高
```

---

## 8. 代码片段

### 8.1 取 store

```swift
struct SeriesListView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        let items = store.series(in: .anime, filter: filter)   // 直接在 body 里算，数据变了会自动重算
        ...
    }
}
```

需要写 store 的可写属性（如 `selectedTab`）时：

```swift
var body: some View {
    @Bindable var store = store
    SomeView(selection: $store.selectedTab)
}
```

### 8.2 拼一个分组卡片 + 空态

```swift
RTSection("正在观看 · \(items.count)") {
    if items.isEmpty {
        RTCard { RTRow("没有正在观看的作品", showsDivider: false) }
    } else {
        RTCard {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                RTMediaRow(
                    title: item.title,
                    subtitle: item.subtitle,
                    badge: RTBadge(release: item.release),
                    progress: item.watch == .planned ? nil : item.progress,
                    updateText: item.updateBadgeText(),
                    showsEllipsis: true,
                    showsDivider: index > 0,
                    onTap: { store.openSeries(item.id) },
                    onMore: { actionTarget = item.id }
                )
            }
        }
    }
}
```

### 8.3 触发详情跳转

```swift
store.openSeries(series.id)          // push 到当前 Tab 的栈
store.openMovie(movie.id)
store.switchTab(.series)             // 首页「查看全部正在观看」→ 追剧 Tab
```

搜索页（fullScreenCover）里跳详情：**先 push 再 dismiss**，返回时搜索页已关闭、落在详情。

```swift
store.openSeries(item.id)
dismiss()
```

### 8.4 弹 sheet / 全屏页（detents 由被弹出视图自己声明，调用方只写一行）

```swift
@State private var showAdd = false
@State private var showProgress = false
@State private var showSearch = false
@State private var showAirTime = false

// 添加（.large）：AddEditSheet 内部已声明 detents + 拖拽条
.sheet(isPresented: $showAdd) { AddEditSheet(mode: .add, presetKind: .anime) }

// 编辑（.large）
.sheet(isPresented: $showAdd) { AddEditSheet(mode: .editSeries(seriesID), presetKind: series.kind) }

// 编辑进度（.height(340)）：ProgressSheet 内部已声明
.sheet(isPresented: $showProgress) { ProgressSheet(seriesID: seriesID) }

// 搜索（全屏）
.fullScreenCover(isPresented: $showSearch) { SearchView() }

// 更新时间（全屏，AirTimeView 不自带 NavigationStack，必须包一层）
.fullScreenCover(isPresented: $showAirTime) {
    NavigationStack {
        AirTimeView(weekday: series.weekday ?? 5, airTime: series.airTime ?? "20:00") { weekday, time in
            store.setSeriesSchedule(id: seriesID, weekday: weekday, airTime: time)
        }
    }
}
```

> 进度 sheet 自己负责底色：`ProgressSheet` 里给根视图加 `.presentationBackground(RTColor.sheetBg)`（否则 sheet 底部安全区会露白）。`AddEditSheet` 用 `RTSheetScaffold` 时已自动处理。

### 8.5 进度变化 + 「标记为已看完？」alert

`setSeriesProgress` 在「加满且未完成」时会写入 `store.pendingCompletionPrompt`，详情页只需读写这个值：

```swift
RTProgressCard(
    current: Binding(
        get: { series.current },
        set: { store.setSeriesProgress(id: seriesID, to: $0) }
    ),
    total: series.total,
    summary: series.detailProgressText,
    onTapCount: { showProgress = true }
)
.padding(.horizontal, RTMetrics.screenMargin)

.alert("标记为已看完？", isPresented: Binding(
    get: { store.pendingCompletionPrompt == seriesID },
    set: { if !$0 { store.clearCompletionPrompt() } }
)) {
    Button("取消", role: .cancel) { store.clearCompletionPrompt() }
    Button("标记已完成") { store.markSeriesCompleted(id: seriesID) }
} message: {
    Text("《\(series.title)》共 \(series.total) 集，确认后移到已看完，随时可以改回。")
}
```

> 进度 sheet 保存后如果加满，也会写同一个 `pendingCompletionPrompt`；detail 用上面的 alert 就能自动接住。

### 8.6 更多操作 Action Sheet

```swift
.confirmationDialog("", isPresented: $showActions, titleVisibility: .hidden) {
    Button("编辑信息") { showEdit = true }
    if series.watch == .completed {
        Button("移回正在追") { store.moveSeriesToWatching(id: series.id) }
    } else {
        Button("标记为已看完") { showCompleteAlert = true }
    }
    Button("删除作品", role: .destructive) { showDeleteAlert = true }
    Button("取消", role: .cancel) {}
}
```

### 8.7 在「添加 / 编辑作品」sheet 内 push「更新时间」并保留草稿

```swift
@State private var draftWeekday = 5
@State private var draftAirTime = "20:00"
@State private var showAirTime = false

// RTSheetScaffold 自带 NavigationStack
RTCard {
    RTRow("更新星期", value: RTWeekday.name(draftWeekday), showsChevron: true, showsDivider: false) {
        showAirTime = true
    }
    RTRow("更新时间", value: draftAirTime, showsChevron: true) { showAirTime = true }
}
.navigationDestination(isPresented: $showAirTime) {
    AirTimeView(weekday: draftWeekday, airTime: draftAirTime) { weekday, time in
        draftWeekday = weekday
        draftAirTime = time
    }
}
```

### 8.8 保存后直接进详情

```swift
// 添加：先 push 再 dismiss，避免「关闭后没有页面」的闪烁
let id = store.addSeries(kind: kind, title: title, year: year, total: total, ...)
store.openSeries(id)
dismiss()
```

---

## 9. 不要做的事

1. **不要手写已有组件**：徽章、进度条、星级、分段、chip、统计卡、主/次按钮、空状态、进度卡、时间滚轮、sheet 外壳、媒体行、文本行 —— 全部已封装。重复实现必然导致字号/间距/颜色漂移。
2. **不要用 `List` / `Form` / `.listStyle(.insetGrouped)`**：设计稿的卡片是自绘的，List 的行高与圆角对不上。统一 `ScrollView + RTCard`。
3. **不要给 `RTCard` 加左右 padding**，也不要给行加背景色（卡片负责底色，按压态由 `RTPressableStyle` 负责）。
4. **卡片第一行必须 `showsDivider: false`**：分割线画在行的**顶部**，否则卡片顶部会多一条线。
5. **不要自己定义颜色 / 字号常量**：`RTColor` / `RTFont` / `RTMetrics` 已有全部令牌；缺令牌先找编排者。禁止 Assets 颜色、禁止 `Color(red:green:blue:)` 直接写字面值。
6. **不要写 `.navigationTitle` + `rtRootChrome` 两套**：只用 `rtRootChrome` / `rtDetailChrome`。
7. **不要在屏幕里改 `store.series` / `store.movies`**（`private(set)` 会编译报错），一律走 §3.4 / §3.5 的方法，否则不会持久化、也不会自动触发进度规则。
8. **不要给 sheet 重复加 `.presentationDetents` / `.presentationDragIndicator`**：`AddEditSheet`、`ProgressSheet` 内部已声明。
9. **不要用语义字体**（`.body` `.headline` `.title2`…）：设计稿全固定 pt；数字记得 `.monospacedDigit()`。
10. **不要做画框 / 状态栏 / 灵动岛 / home indicator**（设计稿外壳，系统提供）。
11. **不要在详情页自己画返回按钮**：`rtDetailChrome` 已给「‹ 追剧 / ‹ 电影 / ‹ 我的」，且标签固定不随来源变化。
12. **不要修改** `Models/`、`Store/`、`Design/`、`RootTabView.swift`、`ReelTrackApp.swift`、`project.yml`。

---

## 10. 三个最容易踩的坑

1. **编译必须带 `OTHER_SWIFT_FLAGS="-disable-sandbox"`**，否则 `@Observable` 宏报 `produced malformed response`，看起来像代码错了、其实是本机 `sandbox-exec` 不能嵌套。新增文件后记得先 `xcodegen generate`。
2. **删除后 route 仍指向已删除的 id**：详情页删除作品时顺序必须是 `store.deleteSeries(id:)` → `dismiss()`；并且详情页里 `series`/`movie` 必须当作可选处理（找不到时渲染一个占位/空态并允许返回），不要 `!` 强解包。
3. **`pendingCompletionPrompt` 是全局单值**：谁弹了 alert 谁负责在关闭时 `store.clearCompletionPrompt()`（用 §8.5 的 Binding 就自动满足）。忘了清空会导致下次进入另一个详情页时莫名弹窗。

补充：媒体行「待看」不显示进度条与更新提示（`progress: nil`、`updateText: nil`）；「已完结」没有下次更新（`updateBadgeText()` 返回 nil）。
