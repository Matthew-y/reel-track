# ReelTrack

影视观看记录 App。同一套业务、三份实现：

| 目录 | 技术栈 | 说明 |
|---|---|---|
| `apps/android/` | Kotlin / Jetpack Compose / Material 3 | Android 原生版，界面按 `docs/design/compose-material3.html` 实现 |
| `apps/flutter/` | Flutter 3.47 / Dart 3.13 | 早期跨平台版（iOS / Android / macOS），界面按 shadcn/ui 规范 |
| `apps/swift-ios/` | SwiftUI / iOS 18 | iOS 原生版，界面来自 Open Design 的 iOS 18 设计稿 |

三者共用同一份备份格式、同一套种子数据、同一张 1024 图标。

## 目录

```
apps/
  android/          Kotlin + Jetpack Compose 原生 App（Gradle 工程）
  flutter/          早期跨平台 App（自带 ios/ android/ macos/ web/）
  swift-ios/        SwiftUI 工程（project.yml + xcodegen 生成 xcodeproj）
shared/
  assets/app-icon/  icon-light-1024.png / icon-dark-1024.png —— 图标唯一定义
  fixtures/         backup-v1.json —— Swift 真实导出的备份，三端测试共读
docs/design/        设计令牌、逐屏规范、组件契约、历史评审记录
scripts/            sync-icons.sh（图标生成/校验）、gen-backup-fixture.sh
Makefile            三个 App 的构建与测试入口
```

## 快速开始

```bash
make setup          # flutter pub get + xcodegen generate
make android-check  # Android 单测 + debug APK
make help           # 查看全部目标
```

**Android 原生**

```bash
cd apps/android
./gradlew :app:assembleDebug      # app/build/outputs/apk/debug/app-debug.apk
./gradlew :app:testDebugUnitTest  # 数据层：备份 / 导入归一化 / 进度规则
```

**Flutter**

```bash
cd apps/flutter
flutter run -d chrome        # 或指定模拟器 / 真机
```

**iOS 原生**

```bash
cd apps/swift-ios
xcodegen generate            # 新增源文件后必须重跑
open ReelTrack.xcodeproj     # 或 make ios-build 走命令行
```

## 测试

```bash
make check          # Flutter 全量测试 + iOS 构建 + 图标一致性
make interop        # 两端互读 shared/fixtures/backup-v1.json
```

| 目标 | 内容 |
|---|---|
| `make android-check` | Android：11 条数据层单测 + debug 打包 |
| `make flutter-test` | 39 条：数据层、交互、10 张 golden、时钟校准、跨端 |
| `make flutter-golden` | 重新生成 `apps/flutter/test/goldens/*.png` |
| `make ios-test` | XCTest：备份导入导出 9 条 + 跨端互读 4 条 |
| `make icons-check` | 校验两端图标与 `shared/assets/app-icon/` 字节一致 |

golden 测试依赖 macOS 系统字体（`Arial Unicode.ttf`），非 macOS 环境会回退默认字体导致像素不一致，这是已知限制。

## 共享契约

**备份格式**（两端同构，可互读）

```json
{ "app": "ReelTrack", "version": 1, "exportedAt": "2026-11-28T16:54:47Z",
  "series": [{ "id", "kind", "title", "year", "total", "current",
               "watch", "release", "weekday", "airTime", "note" }],
  "movies": [{ "id", "title", "year", "runtime", "watch", "rating", "note" }] }
```

- 剧集的更新时间字段名是 **`airTime`**（Swift 属性名），不是 `time`
- `exportedAt` 精确到秒：Swift 的 `.iso8601` 不接受小数秒
- 导入按标题合并（忽略大小写与空白，剧集再区分动漫/美剧），同名整条跳过、不覆盖进度
- 种子数据或格式变化后跑 `make fixture` 重新生成共享 fixture

**App 图标**

`shared/assets/app-icon/` 是唯一来源。改了图之后：

```bash
make icons          # 生成 iOS（两个 App）/ macOS / Android 各尺寸
make icons-check    # 校验
```

生成物提交在仓库里（构建需要），脚本只负责让它们保持一致。

## 说明

- 两个 App 的 bundle id 不同（`com.chao.reeltrack` / `com.chao.reeltrackFlutter`），可以在同一台设备上并存对照
- `apps/flutter/web/` 仍是 Flutter 模板图标，本项目不维护 web 端
- 设计依据见 `docs/design/`：`tokens.md`（令牌）、`design-spec.md`（逐屏结构）、`contract-api.md`（组件契约）
- iOS 侧构建必须带 `OTHER_SWIFT_FLAGS="-disable-sandbox"`，原因见 `docs/design/contract-api.md` §1