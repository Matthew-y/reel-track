# ReelTrack · Flutter

影视观看记录 App 的跨平台版本。界面按 `flutter-shadcn.html` 规范，用 shadcn/ui（new-york · zinc）的组件语汇重做，与 iOS（SwiftUI）版共用同一套业务数据与备份格式。

## 运行

```bash
flutter pub get
flutter run -d <device>
```

## 测试

```bash
flutter test                                            # 39 条：数据层 / 交互 / golden / 时钟 / 跨端
flutter test --update-goldens test/golden_test.dart     # 更新 test/goldens/*.png
```

在 monorepo 根也可以用 `make flutter-test` / `make flutter-golden`。

## 结构

```
lib/theme/   设计令牌（shadcn zinc，浅深双套）与 ThemeData
lib/ui/      组件库 + 8 个界面（首页 / 追剧 / 电影 / 详情 / 添加编辑 / 更新时间 / 搜索 / 我的）
lib/data/    模型、种子数据、AppState（含持久化）、备份格式
```

## 数据互操作

备份文件与 iOS 版同构：`{ app, version, exportedAt, series, movies }`，剧集的更新时间字段为 `airTime`，时间戳精确到秒（Swift `.iso8601` 不接受毫秒）。
导入按标题合并，同名条目跳过、不覆盖已有进度。

跨端测试读的是仓库根的 `shared/fixtures/backup-v1.json`（由 iOS 版真实导出，`make fixture` 重新生成），路径解析见 `test/support/paths.dart`。
