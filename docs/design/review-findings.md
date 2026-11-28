# 审查结论

逐屏比对 17 屏后，文案与种子数据基本逐字一致，主要问题集中在共用组件的边距/尺寸上：**P0 3 条 / P1 2 条 / P2 7 条**，另有 3 处规范自身歧义。

## P0 与规范明显不符，必须修

### 1. 剧集详情的观看进度卡没有左右 16 边距，整张卡贴死屏幕两边
- 位置：`apps/swift-ios/ReelTrack/Screens/SeriesDetailView.swift:97-107`（`RTProgressCard` 调用在 98 行）
- 规范：§2.11.1「左右外边距 16（sheet 内为 0），圆角 10」；§2.4.1 卡片左右外边距 16
- 现状：`RTSection` 不加水平内边距，`RTProgressCard` 自身也不加（`apps/swift-ios/ReelTrack/Design/Components.swift:789-791` 只有内边距 18 和裁剪），卡片宽度 = 393，其他卡片都是 361；截图 `s-series-detail.png`、`d-detail.png` 中圆角直接切在屏幕边缘
- 修法：只在调用处加 `.padding(.horizontal, RTMetrics.screenMargin)`（放在 106 行括号后）。**不要改组件内部**——`ProgressSheet.swift:35` 已经在最外层加了 16，组件再加会变 32；契约 `api.md §8.5` 的示例同样漏了这行，应一并补上

### 2. 进度 sheet 的系统拖拽条与标题重叠
- 位置：`apps/swift-ios/ReelTrack/Screens/ProgressSheet.swift:54` + `apps/swift-ios/ReelTrack/Design/Components.swift:646`
- 规范：§2.16「拖拽条 36 × 5，圆角 3，`grabber`，距顶 6、距内容 2」；§3.12 #2「标题 17/600，上内边距 6」
- 现状：`.presentationDragIndicator(.visible)` 的系统 grabber 画在 y≈5–10，`RTSheetHeader` 的标题框从 y=6 开始，两者在同一区域（截图 `s-progress.png` 中拖拽条几乎压在「编辑观看进度」字头上）
- 修法：`ProgressSheet.swift:54` 改为 `.presentationDragIndicator(.hidden)`；在 `RTSheetHeader` 之前插入自绘拖拽条：
  ```swift
  Capsule().fill(RTColor.grabber)
      .frame(width: 36, height: 5)
      .padding(.top, 6).padding(.bottom, 2)
      .allowsHitTesting(false)
  ```
  保留 `RTSheetHeader` 现有的 `.padding(.top, 6)`，标题框顶 = 6+5+2+6 = 19，符合 §3.12。`allowsHitTesting(false)` 保证不挡下滑手势

### 3. 更新时间页滚轮首帧错位：选中带停在 18，加粗项是 20（偏移恰好 88 pt = 2 行）
- 位置：`apps/swift-ios/ReelTrack/Design/Components.swift:914`（LazyVStack）、`931`（scrollPosition）、`933`（contentMargins）
- 规范：§2.19.2「选中带距容器顶 88、高 44」、§2.19.5「按 44 pt 步长对齐，滚动结束取 round(offset/44)」；§3.13 #14/#16「当前 20 居中 / 00 居中」
- 现状：`.contentMargins(.vertical, 88)` 与 `.scrollPosition(id:anchor:.center)` 一起用时，首帧的 scrollPosition 在 contentMargins 生效前解析 id，实际 offset 比正确值少 88 pt，正好两行；分钟列因为初值是 0（offset 0）所以「00」是对的，小时列 20 就落到 18（截图 `s-airtime.png` 完全吻合：带在 18，20 加粗，00 与 18 同带）
- 修法（保留自绘滚轮，不做 native Picker）：
  1. `914` 行 `LazyVStack` → `VStack`（24 行 / 12 行，无性能问题，且保证 `scrollTo` 能找到目标）；
  2. 删除 `933` 行的 `.contentMargins(...)`，改为在滚动内容最外层用 88 pt 占位撑出首尾可居中空间：`VStack { Color.clear.frame(height: 88); VStack{rows}.scrollTargetLayout(); Color.clear.frame(height: 88) }`；
  3. 保留 `scrollPosition(id: position, anchor: .center)` 与 `.scrollTargetBehavior(.viewAligned)`；
  4. 若个别系统版本首帧仍偏，用 `ScrollViewReader` + `.task { await Task.yield(); proxy.scrollTo(selection, anchor: .center) }` 校正一次（只校正首帧，不要每次 body 都调用）。
- 影响：不会破坏点击吸附——点击仍写入 `selection`，由 `scrollPosition` 动画滚到该行，步长仍是 44；也不会破坏选中带对齐——行中心在 88+i×44+22，viewport 中心 110，`scrollTo(anchor:.center)` / `viewAligned` 都对齐到 110，带仍在 110。**不要改用 `Picker(.wheel)`**：系统自带约 32 pt 灰色选中带且字号/三级色不可配，会与 §2.19.2 的 44 pt `fill3` 带冲突，必须删带，反而丢规范

## P1 交互或分支不正确

### 1. 搜索进入详情会丢掉关键词与结果
- 位置：`apps/swift-ios/ReelTrack/Screens/SearchView.swift:154-155`、`171-172`（同时 `27-42` 没有 NavigationStack）
- 规范：§3.14 状态「进入详情后返回，搜索关键词与结果保持」
- 现状：点结果执行 `store.openSeries/openMovie`（推到首页栈）后再 `dismiss()` 关闭搜索；从详情返回会回到首页，关键词和分组结果全部丢失
- 修法：在 `SearchView` 外层包 `NavigationStack(path: $path)`（`@State private var path: [Route] = []`），`.toolbar(.hidden, for: .navigationBar)` 保留自绘搜索栏；结果行改为 `path.append(.series(item.id))` / `.movie(item.id)`，删除 `dismiss()`；加 `.navigationDestination(for: Route.self)` 指向 `SeriesDetailView` / `MovieDetailView`。详情页返回仍用现有 `dismiss()`（在子栈里即 pop），「取消」仍是关闭 fullScreenCover

### 2. 电影详情星级单颗触控区只有 22 × 44，五颗星总宽仅 110 pt
- 位置：`apps/swift-ios/ReelTrack/Design/Components.swift:177`（`MovieDetailView.swift:77-83` 调用）
- 规范：§2.12「可点（电影详情）星 22 pt，间距 0，单星 11 pt 内边距 + 负外边距，触控区 44 × 44」；§0「最小点击区域 44 × 44」
- 现状：`.frame(width: max(size, 22), height: 44)`，22 pt 星只占 22 宽，5 颗共 110 pt（截图 `s-movie-detail.png` 星级挤在左侧 1/3）
- 修法：宽度改为固定 44——`.frame(width: 44, height: 44)`，字形仍 22/20 pt 居中；`HStack(spacing: 0)` 保留。5 颗 = 220 pt，与「评分」文字仍能同排（卡内可用宽 329 - 文字约 51 - 间距 8 = 270 > 220）

## P2 细节偏差（可延后）

- 位置：`apps/swift-ios/ReelTrack/Design/Components.swift:784-787` / 规范 §2.11.6「说明 13 label2，其中百分比数字 600 / label」/ 现状：整行一个 `Text`，13/400、`label2`，百分比没有加深
- 位置：`apps/swift-ios/ReelTrack/Design/Components.swift:509` / 规范 §2.14「说明最大宽 26 字符」（14 pt ≈ 364）/ 现状：`maxWidth: 300`，使「把想看的电影加进来…」（23 字）、「换一个更新状态筛选…」（22 字）提前折成两行，设计应为一行
- 位置：`apps/swift-ios/ReelTrack/Screens/HomeView.swift:28`（57、75 同模式）/ 规范 §3.1 空态「卡内单行『没有正在观看的作品』（17 label2）」/ 现状：用 `RTRow` 标题样式，17 pt `label` 黑字
- 位置：`apps/swift-ios/ReelTrack/Design/Components.swift:445`（`ProgressSheet.swift:42` 的「取消」）/ 规范 §1.4 深色 sheet 卡片 `#2C2C2E` / 现状：次级按钮固定 `RTColor.bgCard`，深色下 `#1C1C1E` 与 sheet 面板同色，按钮底完全消失
- 位置：`apps/swift-ios/ReelTrack/Screens/MovieListView.swift:31` / 规范 §3.4「未评分不显示评分文字，显示评分才出现『★ 5.0』」/ 现状：条件多加 `filter == .seen`，待看电影即使已有评分也不显示
- 位置：`apps/swift-ios/ReelTrack/Models/Models.swift:269` / 规范 §5.2「若 delta == 0 且当日时间已过则 delta = 7」/ 现状：`minutes <= nowMinutes`，恰好到更新那一分钟就被判为已过，显示下周
- 位置：`apps/swift-ios/ReelTrack/Design/Components.swift:341-344` / tokens §2 统计大数字「22 / 600 / 字距 −0.3」/ 现状：未加 `.tracking(-0.3)`

## 规范歧义

1. **§3.1 #20 统计卡与 §5.2/§3.6 自相矛盾**：种子数据推导为 6 正在追 / 6 待看 / 6 已看完（动漫 2 + 美剧 1 + 电影 3），但 §3.1 写「5 已看完」。实现按 §5.2 公式显示 6（`AppStore.stats`）；若要 5，需先说明剔除哪一类。
2. **§3.2「已完结」筛选的分组列举不完整**：原文写「正在观看 1（咒术回战）+ 已看完 2」，但迷宫饭本身是「已完结 + 待看」，按 release 过滤后实现会多出「待看 · 1」。实现（`AppStore.series(in:filter:)` 只按 `release` 过滤，再按 `watch` 分组）逻辑自洽，规范未说明待看作品是否参与更新状态筛选。
3. **表单把观看状态改为「已看完」时集数是否置满**：§3.8 详情分段选已看完会把集数置为总集数，`AppStore.addSeries` 也会置满；但编辑作品保存走 `updateSeries` 不会（`apps/swift-ios/ReelTrack/Screens/AddEditSheet.swift:266-282`），可出现「已看完 / 12 / 28 集 / 43%」。规范只写了 clamp，未写这条不变式。

## 未发现问题的屏幕

03（美剧）、05（电影已看）、06（我的）、07（外观）、10（添加作品）、11（编辑作品）、15（空列表）、16（标记已看完 alert）、17（删除确认 alert）。
