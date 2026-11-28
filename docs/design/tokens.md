# ReelTrack · 设计令牌表

来源文件：`index.html`（113KB，单文件设计稿）。所有数值均从 `<style>` 中的 CSS 变量与实际规则直接读取，未做估算。
坐标系：iPhone 393 × 852 pt，状态栏 59 pt，底部 home indicator 区 34 pt。**画框本身（bezel、灵动岛、9:41 状态栏、home indicator）属于展示外壳，不在 App 内实现。**

---

## 1. 颜色

### 1.1 基础语义色（浅色 / 深色）

| 令牌 | 浅色 | 深色 | 用途 | 设计稿来源 |
|---|---|---|---|---|
| `bgGrouped` | `#F2F2F7` | `#000000` | 页面背景、分组背景、sheet 底色 | `--bg-grouped` |
| `bgCard` | `#FFFFFF` | `#1C1C1E` | 分组卡片、行底色、按钮底色 | `--bg-card` |
| `label` | `#000000` | `#FFFFFF` | 一级文字 | `--label` |
| `label2` | `rgba(60,60,67,0.60)` | `rgba(235,235,245,0.60)` | 二级文字：值、副标题、说明 | `--label-2` |
| `label3` | `rgba(60,60,67,0.30)` | `rgba(235,235,245,0.30)` | 三级文字：chevron、placeholder、禁用图标 | `--label-3` |
| `separator` | `rgba(60,60,67,0.29)` | `rgba(84,84,88,0.65)` | 0.5 pt 分割线、卡片描边 | `--sep` |
| `fill1` | `rgba(120,120,128,0.20)` | `rgba(120,120,128,0.36)` | 进度条轨道、步进按钮按下态 | `--fill-1` |
| `fill2` | `rgba(120,120,128,0.14)` | `rgba(120,120,128,0.32)` | 设计稿定义但未被任何组件直接引用（保留） | `--fill-2` |
| `fill3` | `rgba(118,118,128,0.12)` | `rgba(118,118,128,0.24)` | 分段控件轨道、搜索框底、步进按钮底、空状态图标底、滚轮选中带 | `--fill-3` |
| `navBg` | `#F2F2F7` | `#000000` | 导航栏、搜索栏背景（不透明） | `--nav-bg` |
| `pressBg` | `#EFEFF3` | `#2C2C2E` | 行 / 表单行按下态 | `--press-bg` |
| `sheetNavBg` | `#F9F9F9` | `#1C1C1E` | sheet 内导航条背景 | `--sheet-nav-bg` |
| `alertBg` | `rgba(249,249,249,0.97)` | `rgba(44,44,46,0.98)` | alert、action sheet 面板（叠加 blur 20） | `--alert-bg` |
| `alertLine` | `rgba(60,60,67,0.36)` | `rgba(84,84,88,0.60)` | alert 内分割线 | `--alert-line` |
| `tabBg` | `rgba(249,249,249,0.94)` | `rgba(22,22,24,0.94)` | Tab bar 背景（叠加 blur 18 + saturate 180%） | `--tab-bg` |
| `tabInactive` | `#7C7C82` | `#8E8E93` | Tab 未选中图标与文字 | `--tab-inactive` |
| `grabber` | `rgba(60,60,67,0.30)` | `rgba(235,235,245,0.30)` | sheet 顶部拖拽条 | `--grab` |
| `scrim` | `rgba(0,0,0,0.34)` | `rgba(0,0,0,0.50)` | sheet / alert 背后的遮罩 | `.overlay` / `[data-theme="dark"] .overlay` |
| `statusFg` | `#111214` | `#F5F5F7` | 仅画框状态栏使用，App 内不实现 | `--phone-system-fg` |

### 1.2 强调色与状态色

| 令牌 | 浅色 | 深色 | 用途 | 来源 |
|---|---|---|---|---|
| `blue` | `#007AFF` | `#0A84FF` | 主操作、选中态、进度条填充、chip 选中底、勾选图标、stepper 图标 | `--ios-blue` |
| `bluePress` | `#0062CC` | `#0060DF` | 主按钮按下态 | `--ios-blue-press` |
| `blueText` | `#0062CC` | `#0A84FF` | 蓝色文字按钮（取消 / 完成 / 保存 / 行操作） | `--ios-blue-text` |
| `orange` | `#FF9500` | `#FF9F0A` | 星级评分填充 | `--ios-orange` |
| `orangeText` | `#A85400` | `#FFB340` | 「更新中」徽章文字 | `--ios-orange-text` |
| `green` | `#34C759` | `#30D158` | 设计稿定义；界面中未直接使用纯绿（仅徽章底色用其透明变体） | `--ios-green` |
| `greenText` | `#1F7A38` | `#5BE07A` | 「已完结」徽章文字 | `--ios-green-text` |
| `redText` | `#D70015` | `#FF453A` | 危险操作：删除行、删除按钮、表单错误提示 | `--ios-red-text` |
| `starOff` | `#D9D9DF` | `#48484A` | 未点亮星 | `--star-off` |

### 1.3 徽章（胶囊标签）

固定尺寸：高 20 pt，左右内边距 7 pt，圆角 6 pt，字号 11 pt / 600，行高 1，`white-space: nowrap`。

| 徽章 | 文字色（浅 / 深） | 底色（浅 / 深） | 文案 | 来源 |
|---|---|---|---|---|
| 更新中 | `#A85400` / `#FFB340` | `rgba(255,149,0,0.16)` / `rgba(255,159,10,0.18)` | 更新中 | `.badge-orange` |
| 已完结 | `#1F7A38` / `#5BE07A` | `rgba(52,199,89,0.16)` / `rgba(48,209,88,0.18)` | 已完结 | `.badge-green` |
| 正在追 | `#0062CC` / `#7CBAFF` | `rgba(0,122,255,0.12)` / `rgba(10,132,255,0.26)` | 正在追 | `.badge-blue` + 深色覆盖 |
| 灰色徽章 | `#616168` / `#D1D1D6` | `rgba(120,120,128,0.14)` / `rgba(120,120,128,0.32)` | 待看 / 已看完 / 已看 | `.badge-gray` |

深色额外覆盖：`.badge-blue` 文字 `#7CBAFF`；`.alert-actions button` 文字 `#409CFF`（仅 alert 按钮，其他蓝色文字仍用 `blueText`）。

### 1.4 深色下的 sheet 抬升

sheet 在深色中比页面高一阶：`bgGrouped #1C1C1E`、`bgCard #2C2C2E`、`pressBg #3A3A3C`、`fill3 rgba(118,118,128,0.32)`。浅色下 sheet 沿用页面令牌，不抬升（`background: var(--bg-grouped)`）。来源：`.phone-frame[data-theme="dark"] .sheet`。

### 1.5 与 iOS 系统色的对应

| 令牌 | UIKit / SwiftUI 对应 | 是否可直接用系统语义色 |
|---|---|---|
| `bgGrouped` | `.systemGroupedBackground` | 是（浅 `#F2F2F7` / 深 `#000000` 一致） |
| `bgCard` | `.secondarySystemGroupedBackground` | 是 |
| `label` / `label2` / `label3` | `.label` / `.secondaryLabel` / `.tertiaryLabel` | 是 |
| `separator` | `.separator` | 是 |
| `fill1` / `fill3` | `.systemFill` / `.tertiarySystemFill` | 是 |
| `blue` | `.systemBlue` | 是 |
| `blueText` | `.link`（浅色 `#0062CC` 接近，深色 `#0A84FF` 一致） | 否，直接用 hex |
| `orangeText` / `greenText` / `badge*` / `tabInactive` / `starOff` | 无系统对应 | 否，必须自定义 Color |

---

## 2. 字体

字体栈：`-apple-system, "SF Pro Text", "SF Pro Display", "PingFang SC"`。数字一律 `font-variant-numeric: tabular-nums`（等宽数字）：统计数字、集数、百分比、评分、时间。标题收紧字距，正文 0。

| 角色 | 字号 / 行高 | 字重 | 字距 | 设计稿来源 | SwiftUI 参考 |
|---|---|---|---|---|---|
| 大标题（页面） | 34 / 41 pt | 700 | −0.5 pt | `.nav-large` | `.system(size:34, weight:.bold)` + `.tracking(-0.5)` |
| 统计大数字 | 22 / 28 pt | 600 | −0.3 pt | `.stat-num` | `.system(size:22, weight:.semibold)` |
| 导航标题（compact） | 17 / 22 pt | 600 | 0 | `.nav-title` | `.system(size:17, weight:.semibold)` |
| 行标题 / 正文 / 表单值 | 17 / 22 pt | 400（媒体行标题 500） | 0 | `.row-label` `.row-value` `.media-title` | `.system(size:17)` / 媒体标题 `.medium` |
| 主按钮文字 | 17 pt | 600 | 0 | `.btn-fill` | `.system(size:17, weight:.semibold)` |
| 次级按钮 / 行操作 | 17 pt | 400（纯色按钮 500） | 0 | `.btn-plain` `.row-action` | `.system(size:17)` |
| Action Sheet 选项 | 20 pt | 400（取消 600） | 0 | `.as-group button` | 系统 `confirmationDialog` |
| 说明 / 副标题 | 15 / 20 pt | 400 | 0 | `.media-sub` `.count-total`(500) | `.system(size:15)` |
| 脚注 / 分区标题 | 13 / 18 pt | 500（分区标题）/ 400（说明） | 0 | `.sec-head` `.media-note` `.form-hint`(400) | `.system(size:13)` |
| 评论 / 评分文字 | 13 pt | 600 | 0 | `.rating` `.progress-meta` | `.system(size:13, weight:.semibold)` |
| 空状态正文 | 14 / 21 pt | 400 | 0 | `.empty p` | `.system(size:14)` |
| 表单提示 | 12 / 17 pt | 400 | 0 | `.form-hint` `.sec-foot`(13) | `.system(size:12)` |
| 统计说明 | 12 / 16 pt | 400 | 0 | `.stat-cap` | `.system(size:12)` |
| 徽章 | 11 pt | 600 | 0 | `.badge` | `.system(size:11, weight:.semibold)` |
| Tab 标签 | 10 pt | 500 | +0.1 pt | `.tab-label` | `.system(size:10, weight:.medium)` |
| 大号集数 | 44 / 44 pt | 700 | −1.2 pt | `.count-num` | `.system(size:44, weight:.bold)` + `.monospacedDigit()` |
| 滚轮数字 | 19 pt | 400（居中项 500） | 0 | `.wheel-row` | `.system(size:19)` |

行高换算（SwiftUI `.lineSpacing` = 目标行高 − SF Pro 默认行高）：
- 17 pt 正文目标 22 pt → `.lineSpacing(2)`
- 15 pt 目标 20 pt → `.lineSpacing(1.5)`
- 13 pt 目标 18 pt → `.lineSpacing(2)`
- 14 pt 目标 21 pt → `.lineSpacing(2.5)`
- 34 pt 目标 41 pt → 默认行高已约 41，`.lineSpacing(0)`

---

## 3. 间距

| 用途 | 数值 | 来源 |
|---|---|---|
| 页面左右外边距（卡片、分区标题、搜索栏） | 16 pt | `.group { margin: 0 16px }` `.sec-head { padding: 0 16px }` |
| 分区之间的垂直间距 | 20 pt | `.sec { margin-top: 20px }` |
| 首个分区与导航栏的间距 | 10 pt | `.app-scroll > .sec:first-child { margin-top: 10px }` |
| 分区标题到卡片 | 7 pt | `.sec-head { padding-bottom: 7px }` |
| 卡片内行高（普通行） | 最小 44 pt，上下 9 pt，左右 16 pt | `.row { min-height:44px; padding:9px 16px }` |
| 卡片内行高（媒体行） | 内容区上下 12 pt，左 16 pt，右 0（尾部 44 pt 按钮） | `.row-main { padding:12px 0 12px 16px }` |
| 行内元素间距 | 10 pt（媒体行主内容列 7 pt） | `.row { gap:10px }` `.row-main { gap:7px }` |
| 分割线左边缩进 | 16 pt，右侧 0，高 0.5 pt | `.row + .row::before { left:16px }` |
| 导航栏左右内边距 | 左 8 pt（compact 左 4 pt），右 6 pt | `.nav-row` `.nav-compact` |
| 大标题左右内边距 / 底部 | 16 pt / 10 pt | `.nav-large { padding: 0 16px 10px }` |
| 统计卡内单元格 | 上下 14 / 13 pt，左右 6 pt，列间 0.5 pt 分割 | `.stat { padding:14px 6px 13px }` |
| 进度卡内边距 | 上 18，左右 18，下 16 pt；内部间距 14 pt | `.progress-card` |
| 步进器按钮间距 | 22 pt | `.step-row { gap:22px }` |
| 集数与 `/ N 集` 间距 | 7 pt | `.count-row { gap:7px }` |
| 星级间距 | 展示态 6 pt；可点态 0（用 11 pt padding 撑开触控区） | `.stars` `.stars.is-interactive` |
| 空状态内边距 | 上 54，左右 34，下 34 pt；元素间距 6 pt，图标下方额外 8 pt，按钮上方 12 pt | `.empty` |
| sheet 顶部拖拽条 | 上 6 pt，下 2 pt，居中，36 × 5 pt | `.sheet-grab` |
| sheet 导航条 | 高 50 pt，左右 16 pt | `.sheet-nav` |
| sheet 底部留白 | 28 pt | `.sheet { padding-bottom:28px }` |
| sheet 主体底部留白 | 20 pt | `.sheet-body` |
| 进度 sheet 内容区 | 上 18，左右 16 pt | 内联 `padding:18px 16px 0` |
| 搜索栏 | 上 6，左右 16，下 10 pt | `.search-bar` |
| Tab bar 内标签与图标 | 3 pt | `.tab-item { gap:3px }` |

---

## 4. 圆角

| 元素 | 圆角 | 来源 |
|---|---|---|
| 分组卡片 / 统计卡 / 进度卡 | 10 pt | `--r-card: 10px` |
| 列表行导航按钮 | 10 pt | `.nav-btn { border-radius:10px }` |
| 分段控件轨道 | 9 pt；选中段 7 pt | `.seg { border-radius:9px }` `.seg button { border-radius:7px }` |
| 徽章 | 6 pt | `.badge` |
| chip | 999 pt（胶囊） | `.chip` |
| 搜索输入框 | 10 pt | `.search-field` |
| 主按钮 / 次级按钮 | 12 pt | `.btn-fill` `.btn-plain` |
| 空状态圆形图标底 | 50%（56 × 56） | `.empty-ico` |
| 步进器按钮 | 50%（44 × 44） | `.step` |
| sheet 顶部 | 上 12 pt，下 0 | `.sheet` |
| alert / action sheet 分组 | 14 pt | `.alert` `.as-group` |
| 滚轮选中带 | 8 pt | `.wheel-band` |
| 进度条 | 4 pt 高 → 2 pt 圆角；大号 6 pt 高 → 3 pt | `.bar` `.bar-lg` |
| 圆形按压缩放起点 | 0.94（alert 进场） | `@keyframes pop` |

---

## 5. 尺寸

| 元素 | 尺寸 | 来源 |
|---|---|---|
| 屏幕 | 393 × 852 pt；顶部安全区 59，底部 34 | `--phone-screen-*` |
| 导航行 | 44 pt 高 | `.nav-row` `.nav-compact` |
| 导航图标按钮 | 44 × 44 pt，图标 20–22 pt，线宽 1.7 | `.nav-btn` |
| Tab bar | 总高 83 pt = 内容 49 + 底部安全区 34；图标 25 pt；4 等分 | `.tabbar` |
| 卡片层级行 | 最小 44 pt；操作行（蓝/红）最小 48 pt | `.row` `.row-action` `.row-danger` |
| 媒体行尾部更多按钮 | 44 × 44 pt，右外边距 2 pt | `.row-more` |
| 行 chevron | 16 pt，颜色 `label3` | `icon('chevron-right',16)` |
| 徽章 | 20 pt 高，11 pt 字 | `.badge` |
| 进度条 | 4 pt 高（列表） / 6 pt 高（详情、进度 sheet），宽度撑满容器 | `.bar` `.bar-lg` |
| 分段控件 | 32 pt 高，2 pt 内边距，2 pt 间隙，13 pt 字 | `.seg` |
| chip | 30 pt 高，左右 13 pt，13 pt 字；触控外扩 7 / 2 pt | `.chip` `.chip::after` |
| 搜索框 | 36 pt 高，左右 8 pt，圆角 10；图标 16 pt；清除图标 15 pt | `.search-field` |
| 主按钮 | 50 pt 高，左右 20 pt，17 pt/600 | `.btn-fill` |
| 次级按钮 | 50 pt 高，与主按钮 1:1 并排，间距 10 pt | `.btn-plain` `.sheet-actions` |
| 空状态按钮 | 40 pt 高，左右 18 pt，15 pt 字 | `.empty .btn-fill` |
| 步进器按钮 | 44 × 44 pt，图标 20 pt | `.step` |
| 大号集数可点区 | 宽 108 pt，44 pt 字 | `.count-num` |
| 星级（列表） | 13 pt；详情可点 22 pt；表单可点 20 pt；可点态单星触控 44 × 44（11 pt padding） | `.stars` `starsHTML` |
| 评分数字 | 13 pt/600，星图标 12 pt | `.rating` |
| alert | 宽 270 pt，圆角 14，正文区上下 19 / 17 pt，按钮高 44 pt | `.alert` |
| action sheet | 宽 = 屏宽 − 16 pt，距底 10 pt，组间 8 pt，选项高 56 pt | `.action-sheet` `.as-group button` |
| sheet | 宽 100%，最大高 = 屏高 − 59 pt；高 sheet 直接取该高度 | `.sheet` `.sheet.is-tall` |
| 滚轮 | 可视高 220 pt，列宽 70 pt，行高 44 pt，上下内边距 88 pt，选中带高 44 pt | `.wheel` `.wheel-band` |
| 表单行 | 最小 44 pt，上下 12 pt（input），标签与输入间距 12 pt | `.form-row` |
| 最小触控目标 | 44 × 44 pt | `.od-touch` 及规范摘要「触控目标不小于 44 × 44」 |

---

## 6. 动效

| 场景 | 曲线 / 时长 | 来源 |
|---|---|---|
| 通用缓动 | `cubic-bezier(.32, .72, 0, 1)` | `--ease` |
| 遮罩淡入 | 180 ms | `@keyframes fade` |
| sheet 上滑 | 260 ms，位移 18 pt，透明度 0.6 → 1 | `@keyframes rise` |
| action sheet 上滑 | 240 ms | `.action-sheet` |
| alert 弹入 | 180 ms，scale 0.94 → 1 | `@keyframes pop` |
| 进度条宽度 | 240 ms | `.bar > span` |
| 按压缩放/透明度反馈 | 行 `opacity .6`，导航按钮 `.45`，chip `.7`，tab `.55` | `:active` 规则 |
| 减少动态效果 | `prefers-reduced-motion` 下所有动画降至 1 ms | 媒体查询 |

---

## 7. 图标

全部为统一笔画的内联 SVG（24 × 24 viewBox，`stroke-width: 1.7`，圆头圆角），需替换为 SF Symbol：

| 设计图标 | 建议 SF Symbol | 出现位置 |
|---|---|---|
| `plus` | `plus` | 导航添加、步进器加 |
| `minus` | `minus` | 步进器减 |
| `search` | `magnifyingglass` | 首页、搜索框、空状态 |
| `chevron-left` | `chevron.left` | 返回按钮 |
| `chevron-right` | `chevron.right` | 行尾、可展开行 |
| `chevron-down` | `chevron.down` | 已展开行 |
| `ellipsis` | `ellipsis` | 行尾更多、详情右上 |
| `house` / `house-fill` | `house` / `house.fill` | Tab 首页 |
| `tv` / `tv-fill` | `tv` / `tv.fill` | Tab 追剧、空状态 |
| `film` / `film-fill` | `film` / `film.fill` | Tab 电影、空状态 |
| `person` / `person-fill` | `person` / `person.fill` | Tab 我的 |
| `checkmark` | `checkmark` | 外观、星期选中 |
| `star` | `star.fill` | 评分 |
| `xmark` | `xmark.circle.fill` | 搜索清除 |
