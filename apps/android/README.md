# ReelTrack · Android 原生

Kotlin + Jetpack Compose 实现，界面依据 `docs/design/compose-material3.html`。
与 Flutter / Swift 版共享备份格式、种子数据和 App 图标。

## 构建

```bash
cd apps/android
./gradlew :app:assembleDebug      # 输出 universal 与 arm64-v8a 两个 APK
# app/build/outputs/apk/debug/app-universal-debug.apk
# app/build/outputs/apk/debug/app-arm64-v8a-debug.apk
./gradlew :app:testDebugUnitTest  # 数据层单测
./gradlew :app:installDebug       # 安装到已连接的设备 / 模拟器
```

工具链：AGP 9.1、Kotlin 2.4、Compose BOM 2025.06.01、compileSdk 36、minSdk 26。
`local.properties` 里的 `sdk.dir` 按本机 Android SDK 调整（已在 .gitignore 中）。

## 结构

```
app/src/main/java/com/chao/reeltrack/android/
  MainActivity.kt          入口，edge-to-edge + ViewModel
  data/Models.kt           枚举、Series / Movie / Draft、下次更新时间
  data/SeedData.kt         与两端逐条一致的种子数据
  data/Backup.kt           备份 v1 编解码（org.json）
  data/Library.kt          业务规则、导入合并（纯 Kotlin，可单测）
  data/LibraryStore.kt     SharedPreferences 持久化（reeltrack.android.v1）
  ui/MainViewModel.kt      单状态机：数据、导航、草稿、提示
  ui/Theme.kt              Material 3 ColorScheme / Typography / Shapes
  ui/Components.kt         卡片、行、徽标、分段、chip、输入框、弹层、对话框
  ui/AppRoot.kt            Scaffold、NavigationBar、FAB、Snackbar、返回键
  ui/screens/              8 个页面
```

## 跨端契约

- 备份 JSON 与两端同构；剧集更新时间键为 `airTime`，`exportedAt` 精确到秒。
- 导入按标题合并（忽略大小写和首尾空白，剧集再区分动漫/美剧），同名跳过、不覆盖进度。
- 业务不变式：已看完 ⇒ 集数置满、更新状态已完结、清空更新时间；待看 ⇒ 集数归零；
  进度 clamp 到 `0..total`；电影评分 clamp `0..5` 并取 0.5 步进。
- App 图标由 `shared/assets/app-icon/` 生成，mipmap 与 Flutter Android 版一致。