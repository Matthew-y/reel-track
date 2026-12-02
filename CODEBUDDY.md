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
./gradlew :app:assembleDebug      # universal + arm64-v8a APK
./gradlew :app:testDebugUnitTest  # BackupTest + LibraryTest（11 条）
./gradlew :app:installDebug       # 安装到已连接设备/模拟器
```

- Gradle 9.3.1 / AGP 9.1 / Kotlin 2.4 / Compose BOM 2025.06.01；compileSdk 36、minSdk 26。
- `android.newDsl=false` 与 `android.builtInKotlin=false` 是为了让 AGP 9 继续使用外部 Kotlin 插件，不要删。
- 本机 Android SDK 路径写在 `apps/android/local.properties`（已忽略）。
- ABI 分包开启并保留 universal APK：`app/build/outputs/apk/debug/app-arm64-v8a-debug.apk` / `app-universal-debug.apk`。
- 页面入口 `MainActivity` → `ui/AppRoot`；状态机 `ui/MainViewModel`；纯业务层 `data/Library`；备份 `data/Backup`；持久化 `data/LibraryStore`（键 `reeltrack.android.v1`）。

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

## 代码结构

### Android

```
app/src/main/java/com/chao/reeltrack/android/
  MainActivity.kt          入口，edge-to-edge + ViewModel
  data/Models.kt           枚举、Series / Movie / Draft、下次更新时间
  data/SeedData.kt         与 iOS 逐条一致的种子数据
  data/Backup.kt           备份 v1 编解码（org.json）
  data/Library.kt          业务规则、导入合并（纯 Kotlin，可单测）
  data/LibraryStore.kt     SharedPreferences 持久化
  ui/MainViewModel.kt      单状态机：数据、导航、草稿、提示
  ui/Theme.kt              Material 3 ColorScheme / Typography / Shapes
  ui/Components.kt         卡片、行、徽标、分段、chip、输入框、弹层、对话框
  ui/AppRoot.kt            Scaffold、NavigationBar、FAB、Snackbar、返回键
  ui/screens/              8 个页面
```

关键设计：

- 单 Activity；`UiState.screen` 枚举决定页面，`AppRoot` 用 `Scaffold` + `Crossfade` 切换，`BackHandler` 处理二级页面返回。
- 所有数据修改走 `MainViewModel` → `Library` 方法，随后 `commitData()` 更新 `StateFlow` 并写入 `SharedPreferences`。
- 分段控件/筛选胶囊的选中态使用颜色与尺寸动画；不要在动画目标里直接使用 `Color.Transparent`（会经过黑色中间帧），用同色相 `copy(alpha = 0f)`。
- 详情页等无底部导航的页面需要 `navigationBarsPadding()`，避免内容被系统手势条遮挡。
- 设计令牌在 `ui/Theme.kt`，共用样式集中在 `ui/Components.kt`；页面不要硬编码颜色/字号。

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

## 业务不变式

两端逻辑必须一致（实现分别在 `apps/android/.../data/Library.kt` 与 `apps/swift-ios/ReelTrack/Store/AppStore.swift`）：

- 观看状态改为「已看完」→ 当前集数置满、更新状态置为「已完结」、清空 `weekday` / `airTime`。
- 状态改为「待看」→ 当前集数归 0。
- 当前集数 clamp 到 `0...total`；「待看」且集数 > 0 自动转「正在追」。
- 当前集数加满且仍未标记完成时，写入待确认状态，由详情页弹「标记为已看完？」确认框。
- 电影评分 clamp 到 `0...5`；两端都取 0.5 步进。
- 「即将更新」= `watch == watching && release == releasing && weekday != nil && airTime != nil`，按下次更新时刻升序；已完结作品没有下次更新。

## 测试

- Android：`app/src/test/.../BackupTest.kt`（4 条）覆盖编码、异常文件、共享 fixture、导入幂等；`LibraryTest.kt`（7 条）覆盖进度、状态、评分、更新时间与归一化。
- iOS：`BackupTests` 覆盖导入导出；`BackupInteropTests` 从 `#filePath` 反推仓库根读取共享 fixture。
- 两端 bundle id 不同（`com.chao.reeltrack` / `com.chao.reeltrackAndroid`），可同机并存对照。

## 设计与文档

- Android：`docs/design/compose-material3.html` 是视觉与组件的事实来源。
- iOS：`docs/design/tokens.md`（令牌）、`design-spec.md`（逐屏）、`contract-api.md`（Swift 基础层 API）、`review-findings.md`（历史评审）。
- 两端一致的是数据与交互规则，不是像素；不要把 Swift 的 `RT*` 规格套到 Android 的 Material 3 组件上。
