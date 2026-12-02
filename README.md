# ReelTrack

影视观看记录 App。同一套业务、两份原生实现：

| 目录 | 技术栈 | 说明 |
|---|---|---|
| `apps/android/` | Kotlin / Jetpack Compose / Material 3 | Android 原生版，界面按 `docs/design/compose-material3.html` |
| `apps/swift-ios/` | SwiftUI / iOS 18 | iOS 原生版，界面来自 `docs/design/` 的 iOS 18 设计稿 |

两端共用同一份备份格式、同一套种子数据、同一张 1024 图标。

## 目录

```
apps/
  android/          Kotlin + Jetpack Compose 原生 App（Gradle 工程）
  swift-ios/        SwiftUI 工程（project.yml + xcodegen 生成 xcodeproj）
shared/
  assets/app-icon/  icon-light-1024.png / icon-dark-1024.png —— 图标唯一定义
  fixtures/         backup-v1.json —— Swift 真实导出的备份，两端测试共读
docs/design/        设计令牌、逐屏规范、组件契约、历史评审记录
scripts/            sync-icons.sh（图标生成/校验）、gen-backup-fixture.sh
Makefile            两个 App 的构建与测试入口
```

## 快速开始

```bash
make setup          # xcodegen generate
make android-check  # Android 单测 + debug APK
make help           # 查看全部目标
```

**Android 原生**

```bash
cd apps/android
./gradlew :app:assembleDebug      # universal + arm64-v8a APK
./gradlew :app:testDebugUnitTest  # 备份 / 导入归一化 / 进度规则
```

**iOS 原生**

```bash
cd apps/swift-ios
xcodegen generate            # 新增源文件后必须重跑
open ReelTrack.xcodeproj     # 或 make ios-build 走命令行
```

## 测试

```bash
make check          # Android 单测/打包 + iOS 构建 + 图标一致性
make interop        # 两端读取 shared/fixtures/backup-v1.json
```

| 目标 | 内容 |
|---|---|
| `make android-check` | Android：11 条数据层单测 + debug 打包 |
| `make ios-test` | XCTest：备份导入导出 9 条 + 跨端互读 4 条 |
| `make icons-check` | 校验两端图标与 `shared/assets/app-icon/` 字节一致 |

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
make icons          # 生成 iOS 1024 图标与 Android mipmap 各密度
make icons-check    # 校验
```

生成物提交在仓库里（构建需要），脚本只负责让它们保持一致。

## 说明

- 两端 bundle id 不同（`com.chao.reeltrack` / `com.chao.reeltrackAndroid`），可以在同一台设备上并存对照
- Android 当前输出 debug 签名 APK；发布前需配置正式签名
- 设计依据：Android 见 `docs/design/compose-material3.html`；iOS 见 `docs/design/`（tokens / design-spec / contract-api）
- iOS 侧构建必须带 `OTHER_SWIFT_FLAGS="-disable-sandbox"`，原因见 `docs/design/contract-api.md` §1
