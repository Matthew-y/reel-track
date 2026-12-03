# CODEBUDDY.md

This file provides guidance to CodeBuddy Code when working with code in this repository.

## 仓库性质

ReelTrack 是影视观看记录 App 的 monorepo，**同一套业务、两份互不共享代码的原生实现**：

- `apps/android/`：Kotlin / Jetpack Compose / Material 3，UI 按 `docs/design/compose-material3.html`。
- `apps/swift-ios/`：SwiftUI / iOS 18，UI 来自 `docs/design/` 的设计稿。

两端只通过三样东西保持一致：**备份 JSON 格式**、**种子数据**、**App 图标源文件**。改业务规则时同步改两端（`apps/android/.../data/` 与 `apps/swift-ios/ReelTrack/{Models,Store}/`）。

## 常用命令

所有命令在仓库根执行，`make help` 列出全部目标。

```bash
make setup            # xcodegen generate（Android 构建自动拉依赖）
make check            # Android 单测/打包 + iOS 构建 + 图标一致性
make interop          # Android 测试 + iOS 互读 shared/fixtures/backup-v1.json
make android-check    # Android 11 条单测 + debug APK
```

### Android 原生

```bash
cd apps/android
./gradlew :app:assembleDebug      # universal + arm64-v8a 两个 APK
./gradlew :app:testDebugUnitTest  # BackupTest + LibraryTest（11 条）
./gradlew :app:installDebug       # 安装到已连接设备/模拟器
```

产物：

```text
app/build/outputs/apk/debug/app-arm64-v8a-debug.apk
app/build/outputs/apk/debug/app-universal-debug.apk
```

- Gradle 9.3.1 / AGP 9.1.0 / Kotlin 2.4.0 / Compose BOM 2025.06.01；compileSdk 36、minSdk 26、targetSdk 36、JVM target 17。
- `android.newDsl=false` 与 `android.builtInKotlin=false` 是为了让 AGP 9 继续使用外部 Kotlin 插件，不要删。
- `kotlin.incremental=false` 是当前工程配置；调整前先确认构建表现，不要随手改成 true。
- 本机 Android SDK 路径写在 `apps/android/local.properties`（已忽略）。
- ABI 分包开启且保留 universal：`splits.abi.include("arm64-v8a")` + `isUniversalApk = true`。
- 当前只输出 **debug 签名** APK；发布前需补充正式签名配置。
- 包名 `com.chao.reeltrackAndroid`，namespace `com.chao.reeltrack.android`，与 iOS 的 `com.chao.reeltrack` 可同机并存。
- 新增/删除 Kotlin 源文件不需要重新生成工程，Gradle 自动收录；与 iOS 的 xcodegen 不同。

### iOS 原生

```bash
cd apps/swift-ios
xcodegen generate              # 新增/删除源文件后必须重跑（project.yml 自动收录 ReelTrack/）
open ReelTrack.xcodeproj
```

```bash
make ios-build                 # 模拟器编译
make ios-test                  # XCTest：备份 9 条 + 跨端互读 4 条
make ios-interop               # 只跑跨端互读
```

- `OTHER_SWIFT_FLAGS="-disable-sandbox"` **不能省**：本机 `sandbox-exec` 不能嵌套，`@Observable` 宏会报 `produced malformed response`。
- 模拟器目标必须带 `OS=18.6`；用 `SIM=` 覆盖，例如 `make ios-test SIM='platform=iOS Simulator,name=iPhone 16e,OS=18.6'`。
- `-derivedDataPath build/DerivedData` 用于避开系统 DerivedData 写入限制；`build/` 已忽略。

截图 / 调试启动参数（DEBUG，定义见 `ReelTrack/Debug/ScreenshotHarness.swift`）：

```bash
xcrun simctl install booted build/DerivedData/Build/Products/Debug-iphonesimulator/ReelTrack.app
xcrun simctl launch booted com.chao.reeltrack -rtTab 2
xcrun simctl launch booted com.chao.reeltrack -rtRoute series:frieren -rtSheet progress
xcrun simctl io booted screenshot shot.png
```

`-rtTab` 0/1/2/3 = 首页/追剧/电影/我的；`-rtSheet` = add / edit / progress / airTime / search；`-rtAction` = `complete:<id>` / `watch:<rawValue>` / `appearance:system|dark|light`。

### 共享资源

```bash
make fixture        # 用 Swift 真实实现重新导出 shared/fixtures/backup-v1.json
make icons          # 从 shared/assets/app-icon/ 生成 Android mipmap 与 iOS 图标
make icons-check    # 校验仓库内图标与源文件字节一致
```

种子数据或备份格式变化后必须重跑 `make fixture`；图标生成物提交在仓库里，改图后跑 `make icons` 并一起提交。

## Android 架构

### 分层与数据流

```text
MainActivity
  └─ MainViewModel (AndroidViewModel)
       ├─ LibraryStore.load()  ── SharedPreferences: reeltrack.android.v1
       ├─ Library               ── 纯 Kotlin 业务规则与导入合并
       └─ UiState (StateFlow)
            └─ AppRoot        ── Scaffold / NavigationBar / FAB / Snackbar / BackHandler
                 └─ Screens   ── 8 个 @Composable 页面
```

- 数据写入唯一路径：**Screen → MainViewModel → Library → commitData() → StateFlow + LibraryStore.save()**。页面不得直接修改列表。
- `Library` 不依赖 Android API，可在 JVM 单元测试中直接构造。
- `UiState` 是唯一可观察状态（`MainViewModel.state: StateFlow<UiState>`），页面只读；交互通过 ViewModel 方法回到状态机。
- `MainViewModel` 是 `AndroidViewModel`，用 application context 建 `LibraryStore`；不使用 Hilt/Koin 等 DI。
- 启动时先 `store.load()`，无数据或解析失败则回落到 `SeedData`；随后构造 `Library`。

### 目录

```text
app/src/main/java/com/chao/reeltrack/android/
  MainActivity.kt          入口：edge-to-edge、ViewModel、主题、下拉深色判断
  data/
    Models.kt              枚举、Series / Movie / Draft、下次更新时间计算
    SeedData.kt            与 iOS 逐条一致的种子数据
    Backup.kt              备份 v1 编解码（org.json），导入校验
    Library.kt             业务规则、进度、评分、导入归一化与合并（纯 Kotlin）
    LibraryStore.kt        SharedPreferences 持久化（键 reeltrack.android.v1）
  ui/
    MainViewModel.kt       单状态机：UiState、导航、草稿、导入导出、跨零点刷新
    Theme.kt               Material 3 ColorScheme / Typography / Shapes、RTExtraColors
    Components.kt          Material 3 共用组件库
    AppRoot.kt             Scaffold、NavigationBar、FAB、Snackbar、BackHandler
    screens/
      HomeScreen.kt        首页：统计卡、正在观看、即将更新、待看
      SeriesScreen.kt      追剧：动漫/美剧分段、更新状态筛选、已看完折叠
      MoviesScreen.kt      电影：待看/已看分段、评分展示
      DetailScreen.kt      剧集/电影详情、进度步进、更多操作面板、删除/完成确认
      FormScreen.kt        添加/编辑作品，剧集与电影字段切换
      SearchScreen.kt      标题搜索，按动漫/美剧/电影分组
      TimeScreen.kt        更新时间滚轮与每周更新日
      ProfileScreen.kt     统计、外观、提醒、备份导入导出
app/src/test/java/com/chao/reeltrack/android/data/
  BackupTest.kt            4 条
  LibraryTest.kt           7 条
```

### 导航（无 Navigation 库）

- `Screen` 枚举 8 个页面：`Home / Series / Movies / Profile / Detail / Form / Search / Time`。
- `Tab` 枚举 4 个根页：`Home / Series / Movies / Profile`；`UiState.tab` 驱动 `NavigationBar` 选中态。
- `AppRoot` 用 `Scaffold` + `Crossfade(targetState = state.screen)` 切换页面；**不要引入 Navigation Compose**。
- `bottomBar` 仅在 `state.isTabScreen` 时显示；`FloatingActionButton` 仅在首页/追剧/电影显示，点击 `openForm()`。
- `BackHandler(enabled = !state.isTabScreen)` 调 `viewModel.back()`：详情回 `detailReturn`，表单回 `formReturn`，搜索回 `searchReturn`，时间页回表单。
- 二级页面用返回字段记录来源（`detailReturn` / `formReturn` / `searchReturn`），保存后回到详情时复用`detailReturn`。
- `switchTab()` 会重置 `showDone`、`searchQuery`、`draft` 与编辑 id，避免跨 Tab 残留。

### UI 与设计令牌

- 颜色：只取 `MaterialTheme.colorScheme`；业务语义色（已完结绿）取 `rtExtra.finishedBg / finishedFg`，错误柔光取 `rtExtra.errorSoft`。
- 字体：只用 `RTType`（`pageTitle` 22 / `detailTitle` 26 / `listTitle` 16 / `body` 14 / `sub` 13 / `label` 12 / `bigNum` 44 / `statNum` 24 / `num` 13 / `value` 14 / `section` 14 / `help` 12 / `navLabel` 12 / `timeNum` 22）。
- 形状：`MaterialTheme.shapes` 为 4 / 8 / 12 / 16 / 28；胶囊用 `CircleShape`。
- 共用组件集中在 `ui/Components.kt`：`RTCard`、`RTList`、`RTSectionHeader`、`RTBadge` / `RTReleaseBadge`、`RTWatchingRow`、`RTProgress`、`RTRow`、`RTKeyValueRow`、`RTButton`、`RTIconButton`、`RTSegmented`、`RTFilterChip`、`RTTopBar`、`RTSearchField`、`RTFieldLabel`、`RTTextField`、`RTSwitch`、`RTEmpty`、`RTSheet`、`RTActionGroup` / `RTActionRow`、`RTAlert`、`RTSnackbarHost`、`RTNavigationBar`。页面不要重复实现这些样式。

### 动画与交互约定

- 分段控件、筛选胶囊的选中背景**不要**动画到 `Color.Transparent`（黑色 0 透明度，中间帧会发黑）；用同色相 `copy(alpha = 0f)`，只过渡 alpha。
- 分段与胶囊的点击用 `indication = null` 去掉 Material 默认水波纹，避免选中切换时叠加灰色闪烁；选中反馈交给颜色/勾选动画。
- 勾选图标用 `AnimatedVisibility`（`fadeIn + expandHorizontally` / `fadeOut + shrinkHorizontally`）；进度条用 `animateFloatAsState`，420ms `FastOutSlowInEasing`。
- 分区标题的计数用 14sp `RTType.num` 并与标题 `alignByBaseline()`，不要用 12sp 或独立居中。
- 详情页等无底部导航的页面必须 `navigationBarsPadding()`，并在末尾留 24dp；`AppRoot` 已统一 `statusBarsPadding()`，且 `contentWindowInsets = WindowInsets(0,0,0,0)`，不要重复加系统栏 padding。
- 表单编辑时类型选项要收窄：编辑电影只保留「电影」，编辑剧集只保留「动漫/美剧」，避免改动类型导致数据错位。
- 跨零点由 `MainViewModel.init` 的协程在次日 0 点刷新 `now`，保证「即将更新」的「今天/明天」文案不滞后。

### 备份导入 / 导出

入口：`ProfileScreen` →「数据导入与导出」底部面板。

- 导出：`ActivityResultContracts.CreateDocument("application/json")` → `viewModel.exportBackup()`（`Backup.encode`）→ `ContentResolver.openOutputStream` 写入。`exportedAt` 精确到秒。
- 导入：`ActivityResultContracts.OpenDocument()`（`application/json` / `text/plain`）→ 读文本 → `Backup.decode` 校验 → `Library.importBackup` → `commitData()` + `persist()`。
- 校验失败抛 `Backup.BackupException`；`MainViewModel.importBackup` 返回 `ImportResult.Success/Failure`，页面用 `RTAlert` 展示。
- 导入只合并作品，不影响外观、深色、提醒等设置；同名条目（标题忽略大小写与首尾空白，剧集再加 `kind`）整条跳过，不覆盖本地进度；新条目重新分配 id。
- 归一化在 `Library.normalize`：已看完 ⇒ 集数置满 + 已完结 + 清空排期；待看 ⇒ 集数归零；已完结 ⇒ 清空 `weekday` / `airTime`；更新中缺排期 ⇒ 默认周五 20:00。
- 全程本地处理，无网络请求。

### 持久化

- `LibraryStore` 使用 `SharedPreferences`（`MODE_PRIVATE`），单键 `reeltrack.android.v1`，值为 JSON：`series`、`movies`、`followSystem`、`darkMode`、`reminder`。
- 读取失败或键缺失时回落到 `SeedData`；每次写操作后同步 `save()`。
- 清除应用数据（`adb shell pm clear com.chao.reeltrackAndroid`）即可回到种子数据。

### 主题与深色

- `ReelTrackTheme(darkTheme)` 提供 `lightColorScheme` / `darkColorScheme`、`RTType`、`Shapes` 与 `LocalRTColors`。
- `MainActivity` 中 `dark = if (state.followSystem) isSystemInDarkTheme() else state.darkMode`；`AppRoot` 用 `WindowCompat` 同步状态栏/导航栏图标明暗。
- 背景 `surface = #FBF8FF`（浅）/ `#121318`（深），卡片用 `surfaceContainer`，输入框 `surfaceContainerHighest`，弹层 `surfaceContainerLow`。

## SwiftUI 架构

```text
ReelTrack/ReelTrackApp.swift      入口：注入 AppStore、Tab bar 外观
ReelTrack/Models/{Models,SeedData}.swift
ReelTrack/Store/{AppStore,Backup,BackupDocument}.swift
ReelTrack/Design/{Tokens,Components,Rows,Navigation}.swift   基础层设计系统
ReelTrack/Screens/*.swift         4 个 Tab 根屏 + 详情 / 表单 / sheet
ReelTrack/Debug/ScreenshotHarness.swift
ReelTrackTests/                   BackupTests + BackupInteropTests
ReelTrackUITests/
```

关键设计：

- `AppStore` 是 `@MainActor @Observable` 全局状态对象；所有写操作走 `store.xxx()`，内部立即 `persist()` 到 `UserDefaults`（键 `reeltrack.state.v1`）。
- 每个 Tab 一个 `NavigationStack`，路径存于 `store.homePath` / `seriesPath` / `moviePath` / `profilePath`；切 Tab 清空路径。
- 基础层（`Models/`、`Store/`、`Design/`、`RootTabView.swift`、`ReelTrackApp.swift`、`project.yml`）是屏幕实现的公共契约，见 `docs/design/contract-api.md`。
- 设计令牌全部在 `Design/Tokens.swift`（`RTColor` / `RTFont` / `RTMetrics`），屏幕里禁止硬编码颜色和字号。

## 共享契约（跨端改动必须同步）

`apps/android/app/src/main/java/com/chao/reeltrack/android/data/Backup.kt` 与 `apps/swift-ios/ReelTrack/Store/Backup.swift` 必须保持同构：

```json
{ "app": "ReelTrack", "version": 1, "exportedAt": "2026-11-28T16:54:47Z",
  "series": [{ "id", "kind", "title", "year", "total", "current",
               "watch", "release", "weekday", "airTime", "note" }],
  "movies": [{ "id", "title", "year", "runtime", "watch", "rating", "note" }] }
```

- 剧集更新时间字段在 JSON 中是 **`airTime`**（Swift 属性名）；Android 读取时兼容旧的 `time` 字段。
- `exportedAt` 必须精确到秒：Swift 的 `.iso8601` 不接受小数秒。
- 导入按标题合并（忽略大小写与首尾空白，剧集再按 `kind` 区分动漫/美剧），同名整条跳过、不覆盖进度；导入后重新分配 id。
- Swift 的 `Movie` 没有 `note` 字段；Android 备份会写 `note`，Swift 解码时忽略未知字段，Android 读取 Swift 文件时缺省为空串。
- 跨端测试的唯一事实来源是 `shared/fixtures/backup-v1.json`，由 `scripts/gen-backup-fixture.sh` 调用 Swift 真实实现生成；两端测试都读这一份。
- 枚举值以字符串互读：`kind` = anime / tv / movie，`watch` = planned / watching / completed（电影为 planned / seen），`release` = releasing / finished。

## 业务不变式

两端逻辑必须一致（实现分别在 `apps/android/.../data/Library.kt` 与 `apps/swift-ios/ReelTrack/Store/AppStore.swift`）：

- 观看状态改为「已看完」→ 当前集数置满、更新状态置为「已完结」、清空 `weekday` / `airTime`。
- 状态改为「待看」→ 当前集数归 0。
- 当前集数 clamp 到 `0...total`；「待看」且集数 > 0 自动转「正在追」。
- 当前集数加满且仍未标记完成时，写入 `pendingCompletionPrompt`，由详情页弹「标记为已看完？」确认框。
- 电影评分 clamp 到 `0...5`；两端都取 0.5 步进。
- 「即将更新」= `watch == watching && release == releasing && weekday != nil && airTime != nil`，按下次更新时刻升序；已完结作品没有下次更新。
- 总集数至少为 1；更新中作品缺少排期时归一化为周五 20:00。
- 集数达到总集数但未标记完成时只提示，不自动改状态。

## 测试

- Android：`app/src/test/.../BackupTest.kt`（4 条）覆盖编码、异常文件、共享 fixture、导入幂等；`LibraryTest.kt`（7 条）覆盖进度、状态、评分、更新时间与归一化。
- Android 测试运行目录为 `apps/android/app`，共享 fixture 通过 `File("../../../shared/fixtures/backup-v1.json")` 读取；缺文件时用 `Assume` 跳过。
- iOS：`BackupTests` 覆盖导入导出；`BackupInteropTests` 从 `#filePath` 反推仓库根读取共享 fixture。
- 两端 bundle id 不同（`com.chao.reeltrack` / `com.chao.reeltrackAndroid`），可同机并存对照。
- Android UI 当前无仪器化测试；改动页面后至少手动跑一遍安装 + 启动 + 关键路径（新增、进度、导入导出），并检查 logcat 无 `FATAL EXCEPTION`。

## 设计与文档

- Android：`docs/design/compose-material3.html` 是视觉与组件的事实来源（8 个场景、M3 颜色角色、组件规格、尺寸与动效）。
- iOS：`docs/design/tokens.md`（令牌）、`design-spec.md`（逐屏）、`contract-api.md`（Swift 基础层 API）、`review-findings.md`（历史评审）。
- 两端一致的是数据与交互规则，不是像素；不要把 Swift 的 `RT*` 规格套到 Android 的 Material 3 组件上。
- Android 的组件契约在 `ui/Components.kt`，新增页面优先复用；需要新样式时先扩展组件库，不要在页面内写一次性样式。