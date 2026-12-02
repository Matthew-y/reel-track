# CODEBUDDY.md

This file provides guidance to CodeBuddy Code when working with code in this repository.

## 仓库性质

ReelTrack 是影视观看记录 App 的 monorepo，**同一套业务、三份互不共享代码的实现**：

- `apps/android/`：Kotlin / Jetpack Compose / Material 3，当前 Android 原生实现，UI 按 `docs/design/compose-material3.html`。
- `apps/flutter/`：Flutter 3.47 / Dart 3.13，早期跨平台版，UI 按 shadcn/ui（new-york · zinc）。
- `apps/swift-ios/`：SwiftUI / iOS 18 原生版，UI 来自设计稿。

三端只通过三样东西保持一致：**备份 JSON 格式**、**种子数据**、**App 图标源文件**。改业务规则时要同步改三端（`apps/android/.../data/`、`apps/flutter/lib/data/`、`apps/swift-ios/ReelTrack/{Models,Store}/`）。


## 常用命令

所有命令在仓库根执行，`make help` 列出全部目标。

```bash
make setup            # flutter pub get + xcodegen generate
make check            # 提交前全量：Flutter 测试 + iOS 构建 + 图标一致性
make interop          # 两端互读 shared/fixtures/backup-v1.json
make android-check    # Android 单测 + debug APK
```

### Android 原生

```bash
cd apps/android
./gradlew :app:assembleDebug      # app/build/outputs/apk/debug/app-debug.apk
./gradlew :app:testDebugUnitTest  # BackupTest + LibraryTest（11 条）
./gradlew :app:installDebug       # 安装到已连接设备/模拟器
```

- Gradle 9.3.1 / AGP 9.1 / Kotlin 2.4 / Compose BOM 2025.06.01；compileSdk 36、minSdk 26。
- `android.newDsl=false` 与 `android.builtInKotlin=false` 是为了让 AGP 9 继续使用外部 Kotlin 插件，不要删。
- 本机 Android SDK 路径写在 `apps/android/local.properties`（已忽略）。
- 页面入口 `MainActivity` → `ui/AppRoot`；状态机 `ui/MainViewModel`；纯业务层 `data/Library`；备份 `data/Backup`。

### Flutter

```bash
cd apps/flutter
flutter pub get
flutter run -d chrome          # 或模拟器 / 真机；web 端仅模板，不维护
flutter analyze                # lint
flutter test                   # 全量 39 条

# 单文件 / 单用例
flutter test test/backup_test.dart
flutter test test/golden_test.dart --plain-name "golden · 首页"

# 重新生成 golden 基准图（需 macOS 系统字体）
flutter test --update-goldens test/golden_test.dart
```

仓库根等价入口：`make flutter-get` / `flutter-analyze` / `flutter-test` / `flutter-golden` / `flutter-interop`。

### iOS 原生

```bash
cd apps/swift-ios
xcodegen generate              # 新增/删除源文件后必须重跑（project.yml 自动收录 ReelTrack/）
open ReelTrack.xcodeproj
```

命令行构建 / 测试（Makefile 已封装好参数）：

```bash
make ios-build                 # 模拟器编译
make ios-test                  # 单元 + UI 测试（备份 9 条 + 跨端互读 4 条，另含 UI 测试）
make ios-interop               # 只跑跨端互读

# 跑单个 XCTest
cd apps/swift-ios
xcodebuild test -scheme ReelTrack \
  -destination 'platform=iOS Simulator,name=iPhone 16 Pro,OS=18.6' \
  -derivedDataPath build/DerivedData \
  OTHER_SWIFT_FLAGS="-disable-sandbox" \
  -only-testing:ReelTrackTests/BackupTests/testExportedBackupContainsAllLibraryData
```

必须注意：

- `OTHER_SWIFT_FLAGS="-disable-sandbox"` **不能省**。本机 `sandbox-exec` 不能嵌套，Swift 宏插件会失败，`@Observable` 报 `produced malformed response`，看起来像代码错误。
- 模拟器目标要带 `OS=18.6`（本机只装了该运行时）。用 `SIM=` 覆盖，例如 `make ios-test SIM='platform=iOS Simulator,name=iPhone 16e,OS=18.6'`。
- `-derivedDataPath build/DerivedData` 用于避开系统 DerivedData 写入限制；`build/` 已忽略。

截图 / 调试启动参数（在 `apps/swift-ios/` 下执行；DEBUG 编译，定义见 `ReelTrack/Debug/ScreenshotHarness.swift`）：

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
make icons          # 从 shared/assets/app-icon/ 生成两端各平台图标
make icons-check    # 校验仓库内图标与源文件字节一致
```

种子数据或备份格式变化后必须重跑 `make fixture`；图标生成物提交在仓库里，改图后跑 `make icons` 并一起提交。

## 代码结构

### Flutter

```
lib/main.dart            入口：SharedPreferences → AppState → AppScope + MaterialApp
lib/data/models.dart     枚举、Series / Movie / Draft、下次更新时间计算
lib/data/seed.dart       首次启动种子数据（与设计稿、iOS 版一致）
lib/data/app_state.dart  唯一状态中心 + 导航状态机 + 持久化 + 导入导出
lib/data/backup.dart     跨端备份格式编解码
lib/theme/{tokens,theme}.dart   shadcn 令牌（浅深双套）与 ThemeData
lib/ui/shell.dart        AppShell：内容最大宽 560、页面切换动画、Tab bar、Toast、系统返回
lib/ui/*_view.dart       8 个界面（home / series / movies / detail / form / time / search / profile）
lib/ui/widgets.dart      共用组件
```

关键设计：

- **没有使用 Navigator 路由**。`AppState.view`（`AppView` 枚举）决定渲染哪个页面，`direction` 决定进场方向，`_detailReturn` / `_searchReturn` 记录返回目标。`shell.dart` 用 `PageTransitionSwitcher` + `KeyedSubtree` 做转场，并拦截 Android 系统返回键。
- 状态通过 `InheritedNotifier`（`AppScope.of(context)`）下发，不引入第三方状态库。
- `AppState` 可注入时钟（构造函数 `now`），测试里固定 `DateTime(2026, 11, 26, 12)`；`startClock()` 在跨零点时自动刷新。
- `themeModeNotifier` 单独拆出来，避免改一集 / 切开关时重建整棵 `MaterialApp`。
- 持久化键 `reeltrack.flutter.v1`，JSON 存 `{series, movies, followSystem, darkMode, reminder}`；读取失败回落到种子数据。
- 业务规则集中在 `AppState` 方法里（`bump` / `setWatch` / `markCompleted` / `save` / `importBackup`），不要绕过它直接改列表，否则不会持久化。

### SwiftUI

```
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

- `AppStore` 是 `@MainActor @Observable` 全局状态对象（在 `ReelTrackApp` 创建，由 `.environment(store)` 注入）。所有写操作必须是 `store.xxx()` 方法，内部立即 `persist()` 到 `UserDefaults`（键 `reeltrack.state.v1`，JSON `{series, movies, appearance, reminderEnabled}`）。
- 每个 Tab 一个 `NavigationStack`，路径存于 `store.homePath` / `seriesPath` / `moviePath` / `profilePath`；`Route` 只有 `.series(id)` / `.movie(id)`。切 Tab 时 `RootTabView` 会清空所有路径。
- 基础层（`Models/`、`Store/`、`Design/`、`RootTabView.swift`、`ReelTrackApp.swift`、`project.yml`）是屏幕实现的公共契约，API 清单与用法见 `docs/design/contract-api.md`。修改屏幕时优先复用 `RT*` 组件和令牌，不要在屏幕里重写样式或直接改 `store.series`。
- 设计令牌全部在 `Design/Tokens.swift`（`RTColor` / `RTFont` / `RTMetrics`），屏幕里禁止硬编码颜色和字号。

## 共享契约（跨端改动必须同步）

`apps/android/app/src/main/java/com/chao/reeltrack/android/data/Backup.kt`、`apps/flutter/lib/data/backup.dart` 与 `apps/swift-ios/ReelTrack/Store/Backup.swift` 必须保持同构：

```json
{ "app": "ReelTrack", "version": 1, "exportedAt": "2026-11-28T16:54:47Z",
  "series": [{ "id", "kind", "title", "year", "total", "current",
               "watch", "release", "weekday", "airTime", "note" }],
  "movies": [{ "id", "title", "year", "runtime", "watch", "rating", "note" }] }
```

- 剧集更新时间字段在 JSON 中是 **`airTime`**（Swift 属性名）；Flutter 内部叫 `time`，读写时做映射，并兼容旧的 `time` 字段。
- `exportedAt` 必须精确到秒：Swift 的 `.iso8601` 不接受小数秒。
- 导入按标题合并（忽略大小写与首尾空白，剧集再按 `kind` 区分动漫/美剧），同名整条跳过、不覆盖进度；导入后重新分配 id。
- Swift 的 `Movie` 没有 `note` 字段；Flutter 的备份会写 `note`，Swift 解码时忽略未知字段，Flutter 读取 Swift 文件时缺省为空串。改动任一端模型都要同时检查另一端的兼容性。
- 跨端测试的唯一事实来源是 `shared/fixtures/backup-v1.json`，由 `scripts/gen-backup-fixture.sh` 调用 Swift 真实实现生成；两端测试都读这一份。

## 业务不变式

两端逻辑必须一致（实现分别在 `apps/flutter/lib/data/app_state.dart` 与 `apps/swift-ios/ReelTrack/Store/AppStore.swift`）：

- 观看状态改为「已看完」→ 当前集数置为总集数、更新状态置为「已完结」、清空 `weekday` / `airTime`。
- 状态改为「待看」→ 当前集数归 0。
- 当前集数 clamp 到 `0...total`；「待看」且集数 > 0 自动转「正在追」。
- 当前集数加满且仍未标记完成时，Swift 版还会写入 `pendingCompletionPrompt`，由详情页弹「标记为已看完？」确认框。
- 电影评分 clamp 到 `0...5`；Swift 额外取 0.5 步进。
- 「即将更新」= `watch == watching && release == releasing && weekday != nil && airTime != nil`，按下次更新时刻升序；已完结作品没有下次更新。

## 测试与视觉回归

- Flutter 测试分数据层、交互、时钟、安全区、golden、跨端互读；`test/support/paths.dart` 负责从任意 CWD 找仓库根，**不要用相对 CWD 拼共享 fixture 路径**。
- Golden 基准图在 `apps/flutter/test/goldens/*.png`。测试依赖 macOS 系统字体 `Arial Unicode.ttf` 和 `test/fixtures/lucide.ttf`；非 macOS 环境会像素不一致，这是已知限制。改视觉后先确认差异是有意的，再 `make flutter-golden`。
- iOS 单元测试覆盖备份导入导出；`BackupInteropTests` 从 `#filePath` 反推仓库根读取共享 fixture。
- 两端 bundle id 不同（`com.chao.reeltrack` / `com.chao.reeltrackFlutter`），刻意支持同机并存对照。

## 设计与文档

`docs/design/` 是视觉与交互的事实来源：

- `tokens.md`：颜色 / 字号 / 间距 / 圆角 / 尺寸全表。
- `design-spec.md`：导航层级、共用组件、逐屏规格、种子数据、深色模式差异。
- `contract-api.md`：Swift 基础层 API、组件签名、导航用法、常见错误；含「改屏幕不要改基础层」的约定。
- `review-findings.md`：历史评审记录。

Flutter 版刻意采用 shadcn 视觉，不复刻 iOS 令牌；不要为了「两端一致」把 Swift 的 `RT*` 规格强行套到 Flutter 上。两端一致的是数据与交互规则，不是像素。