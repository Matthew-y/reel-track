import SwiftUI

// MARK: - 按压反馈样式

/// 通用按压样式：按下时给底色（如 pressBg）或降透明度（如媒体行 0.6）。
struct RTPressableStyle: ButtonStyle {
    var pressedBackground: Color? = nil
    var pressedOpacity: Double = 1
    var cornerRadius: CGFloat = 0

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background {
                if let pressedBackground, configuration.isPressed {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(pressedBackground)
                }
            }
            .opacity(configuration.isPressed ? pressedOpacity : 1)
    }
}

// MARK: - 分割线

/// 0.5 pt 分割线（tokens §0）
struct RTHairline: View {
    var body: some View {
        Rectangle()
            .fill(RTColor.separator)
            .frame(height: RTMetrics.hairline)
    }
}

// MARK: - 徽章（design-spec §2.6 / tokens §1.3）

struct RTBadge: View {
    enum Style {
        case orange
        case green
        case blue
        case gray
    }

    let text: String
    let style: Style

    init(_ text: String, style: Style) {
        self.text = text
        self.style = style
    }

    /// 更新中 / 已完结
    init(release: ReleaseState) {
        self.init(release.displayName, style: release == .releasing ? .orange : .green)
    }

    /// 待看 / 正在追 / 已看完
    init(seriesWatch: SeriesWatch) {
        switch seriesWatch {
        case .planned: self.init(seriesWatch.displayName, style: .gray)
        case .watching: self.init(seriesWatch.displayName, style: .blue)
        case .completed: self.init(seriesWatch.displayName, style: .gray)
        }
    }

    /// 待看 / 已看
    init(movieWatch: MovieWatch) {
        self.init(movieWatch.displayName, style: .gray)
    }

    private var foreground: Color {
        switch style {
        case .orange: return RTColor.badgeOrangeText
        case .green: return RTColor.badgeGreenText
        case .blue: return RTColor.badgeBlueText
        case .gray: return RTColor.badgeGrayText
        }
    }

    private var background: Color {
        switch style {
        case .orange: return RTColor.badgeOrangeBg
        case .green: return RTColor.badgeGreenBg
        case .blue: return RTColor.badgeBlueBg
        case .gray: return RTColor.badgeGrayBg
        }
    }

    var body: some View {
        Text(text)
            .font(RTFont.badge)
            .foregroundStyle(foreground)
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, RTMetrics.badgeHPadding)
            .frame(height: RTMetrics.badgeHeight)
            .background(background, in: RoundedRectangle(cornerRadius: RTMetrics.badgeRadius, style: .continuous))
    }
}

// MARK: - 进度条（design-spec §2.7）

struct RTProgressBar: View {
    let progress: Double
    var height: CGFloat = RTMetrics.barSmall

    /// progress 取 0...1
    init(progress: Double, height: CGFloat = RTMetrics.barSmall) {
        self.progress = progress
        self.height = height
    }

    init(current: Int, total: Int, height: CGFloat = RTMetrics.barSmall) {
        let value = total > 0 ? Double(current) / Double(total) : 0
        self.progress = min(1, max(0, value))
        self.height = height
    }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(RTColor.fill1)
                Capsule()
                    .fill(RTColor.blue)
                    .frame(width: geo.size.width * progress)
            }
        }
        .frame(height: height)
        .animation(.timingCurve(0.32, 0.72, 0, 1, duration: 0.24), value: progress)
    }
}

// MARK: - 星级（design-spec §2.12）

/// 只读星级：13 pt，间距 6，点亮数量 = round(rating)
struct RTStarDisplay: View {
    let rating: Double
    var size: CGFloat = 13

    init(rating: Double, size: CGFloat = 13) {
        self.rating = rating
        self.size = size
    }

    var body: some View {
        let lit = Int(rating.rounded())
        HStack(spacing: 6) {
            ForEach(1...5, id: \.self) { index in
                Image(systemName: "star.fill")
                    .font(.system(size: size))
                    .foregroundStyle(index <= lit ? RTColor.orange : RTColor.starOff)
            }
        }
    }
}

/// 可点星级：默认 22 pt（表单传 20）。点第 n 颗设为 n，再点同一颗归零。
struct RTStarInput: View {
    @Binding var rating: Double
    var size: CGFloat = 22

    init(rating: Binding<Double>, size: CGFloat = 22) {
        self._rating = rating
        self.size = size
    }

    var body: some View {
        let lit = Int(rating.rounded())
        HStack(spacing: 0) {
            ForEach(1...5, id: \.self) { index in
                Button {
                    rating = (lit == index && rating == Double(index)) ? 0 : Double(index)
                } label: {
                    Image(systemName: "star.fill")
                        .font(.system(size: size))
                        .foregroundStyle(index <= lit ? RTColor.orange : RTColor.starOff)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .frame(height: 44)
    }
}

/// 列表 / 详情里的「★ 4.5」文字
struct RTRatingLabel: View {
    let rating: Double

    init(rating: Double) {
        self.rating = rating
    }

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: "star.fill")
                .font(.system(size: 12))
                .foregroundStyle(RTColor.orange)
            Text(String(format: "%.1f", rating))
                .font(RTFont.footnoteSemibold)
                .foregroundStyle(RTColor.label2)
                .monospacedDigit()
        }
    }
}

// MARK: - 分段控件（design-spec §2.8）

struct RTSegmentedOption<Value: Hashable>: Identifiable {
    let title: String
    let value: Value

    var id: Value { value }

    init(_ title: String, _ value: Value) {
        self.title = title
        self.value = value
    }
}

struct RTSegmented<Value: Hashable>: View {
    let options: [RTSegmentedOption<Value>]
    @Binding var selection: Value

    init(_ options: [RTSegmentedOption<Value>], selection: Binding<Value>) {
        self.options = options
        self._selection = selection
    }

    var body: some View {
        HStack(spacing: 2) {
            ForEach(options) { option in
                let isOn = option.value == selection
                Button {
                    withAnimation(.easeOut(duration: 0.18)) { selection = option.value }
                } label: {
                    Text(option.title)
                        .font(.system(size: 13, weight: isOn ? .semibold : .regular))
                        .foregroundStyle(RTColor.label)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity)
                        .frame(height: RTMetrics.segHeight - 4)
                        .background {
                            if isOn {
                                RoundedRectangle(cornerRadius: RTMetrics.segOnRadius, style: .continuous)
                                    .fill(RTColor.segOn)
                                    .shadow(color: .black.opacity(0.12), radius: 1.5, x: 0, y: 1)
                            }
                        }
                        // 未选中的分段没有背景填充，不加 contentShape 时命中框只有文字本身，
                        // 点在段内空白处不会切换（实测命中框仅 26 × 16）
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(2)
        .frame(height: RTMetrics.segHeight)
        .background(RTColor.fill3, in: RoundedRectangle(cornerRadius: RTMetrics.segRadius, style: .continuous))
    }
}

extension View {
    /// 页面内独立分段控件：左右 16，上 4 下 2
    func rtSegmentedStandalone() -> some View {
        padding(.horizontal, RTMetrics.screenMargin)
            .padding(.top, 4)
            .padding(.bottom, 2)
    }

    /// 卡片内分段控件：左右 16，上下 10
    func rtSegmentedInCard() -> some View {
        padding(.horizontal, RTMetrics.screenMargin)
            .padding(.vertical, 10)
    }
}

// MARK: - 筛选 chip（design-spec §2.9）

struct RTChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    init(_ title: String, isSelected: Bool, action: @escaping () -> Void) {
        self.title = title
        self.isSelected = isSelected
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: isSelected ? .semibold : .medium))
                .foregroundStyle(isSelected ? Color.white : RTColor.label)
                .lineLimit(1)
                .padding(.horizontal, RTMetrics.chipHPadding)
                .frame(height: RTMetrics.chipHeight)
                .background(isSelected ? RTColor.blue : RTColor.bgCard, in: Capsule())
                .contentShape(Capsule())
                .overlay {
                    if !isSelected {
                        Capsule().strokeBorder(RTColor.separator, lineWidth: RTMetrics.hairline)
                    }
                }
                .padding(.vertical, 7)
                .padding(.horizontal, 2)
                .contentShape(Rectangle())
        }
        .buttonStyle(RTPressableStyle(pressedOpacity: 0.7))
    }
}

// MARK: - 统计卡（design-spec §2.10）

struct RTStatItem: Identifiable {
    let value: String
    let caption: String

    var id: String { caption }

    init(_ value: String, _ caption: String) {
        self.value = value
        self.caption = caption
    }
}

struct RTStatCard: View {
    let items: [RTStatItem]

    init(_ items: [RTStatItem]) {
        self.items = items
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                if index > 0 {
                    Rectangle()
                        .fill(RTColor.separator)
                        .frame(width: RTMetrics.hairline, height: 44)
                }
                VStack(spacing: 3) {
                    Text(item.value)
                        .font(RTFont.statNumber)
                        .tracking(-0.3)
                        .foregroundStyle(RTColor.label)
                        .monospacedDigit()
                    Text(item.caption)
                        .font(RTFont.hint)
                        .foregroundStyle(RTColor.label2)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 14)
                .padding(.bottom, 13)
                .padding(.horizontal, 6)
            }
        }
        .background(RTColor.bgCard)
        .clipShape(RoundedRectangle(cornerRadius: RTMetrics.cardRadius, style: .continuous))
        .padding(.horizontal, RTMetrics.screenMargin)
    }
}

// MARK: - 按钮（design-spec §2.13）

private struct RTPrimaryButtonStyle: ButtonStyle {
    let height: CGFloat
    let radius: CGFloat
    let horizontalPadding: CGFloat
    let fontSize: CGFloat
    let fullWidth: Bool
    let isEnabled: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: fontSize, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, horizontalPadding)
            .frame(height: height)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .background(
                configuration.isPressed && isEnabled ? RTColor.bluePress : RTColor.blue,
                in: RoundedRectangle(cornerRadius: radius, style: .continuous)
            )
            .opacity(isEnabled ? 1 : 0.4)
    }
}

struct RTPrimaryButton: View {
    enum Size {
        /// 50 高 / 圆角 12 / 17 pt（详情、sheet）
        case regular
        /// 40 高 / 圆角 10 / 15 pt（空状态）
        case compact
    }

    let title: String
    let systemImage: String?
    let size: Size
    let isEnabled: Bool
    let action: () -> Void

    init(
        _ title: String,
        systemImage: String? = nil,
        size: Size = .regular,
        isEnabled: Bool = true,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.size = size
        self.isEnabled = isEnabled
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let systemImage {
                    Image(systemName: systemImage)
                }
                Text(title)
            }
        }
        .buttonStyle(
            RTPrimaryButtonStyle(
                height: size == .regular ? RTMetrics.buttonHeight : RTMetrics.compactButtonHeight,
                radius: size == .regular ? RTMetrics.buttonRadius : RTMetrics.compactButtonRadius,
                horizontalPadding: size == .regular ? 20 : 18,
                fontSize: size == .regular ? 17 : 15,
                fullWidth: size == .regular,
                isEnabled: isEnabled
            )
        )
        .disabled(!isEnabled)
    }
}

private struct RTSecondaryButtonStyle: ButtonStyle {
    let background: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(RTFont.actionMedium)
            .foregroundStyle(RTColor.blueText)
            .frame(maxWidth: .infinity)
            .frame(height: RTMetrics.buttonHeight)
            .background(
                configuration.isPressed ? RTColor.pressBg : background,
                in: RoundedRectangle(cornerRadius: RTMetrics.buttonRadius, style: .continuous)
            )
    }
}

struct RTSecondaryButton: View {
    let title: String
    let background: Color
    let action: () -> Void

    /// - Parameter background: 默认 bgCard；sheet 内传 RTColor.sheetCard（深色下需要抬升一阶）
    init(_ title: String, background: Color = RTColor.bgCard, action: @escaping () -> Void) {
        self.title = title
        self.background = background
        self.action = action
    }

    var body: some View {
        Button(title, action: action)
            .buttonStyle(RTSecondaryButtonStyle(background: background))
    }
}

// MARK: - 空状态（design-spec §2.14）

struct RTEmptyState: View {
    let systemImage: String
    let title: String
    let message: String
    let actionTitle: String?
    let action: (() -> Void)?

    init(
        systemImage: String,
        title: String,
        message: String,
        actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.systemImage = systemImage
        self.title = title
        self.message = message
        self.actionTitle = actionTitle
        self.action = action
    }

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle().fill(RTColor.fill3).frame(width: 56, height: 56)
                Image(systemName: systemImage)
                    .font(.system(size: 26))
                    .foregroundStyle(RTColor.label2)
            }
            .padding(.bottom, 8)

            Text(title)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(RTColor.label)
                .multilineTextAlignment(.center)

            Text(message)
                .font(RTFont.emptyBody)
                .foregroundStyle(RTColor.label2)
                .multilineTextAlignment(.center)
                .lineSpacing(2.5)
                .frame(maxWidth: 364)

            if let actionTitle, let action {
                RTPrimaryButton(actionTitle, size: .compact, action: action)
                    .padding(.top, 12)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 54)
        .padding(.horizontal, 34)
        .padding(.bottom, 34)
    }
}

// MARK: - 分组卡片与分区（design-spec §2.4）

/// 圆角 10 的分组卡片。行之间用 RTRow / RTMediaRow 的 showsDivider 控制分割线。
struct RTCard<Content: View>: View {
    let background: Color
    private let content: () -> Content

    init(background: Color = RTColor.bgCard, @ViewBuilder content: @escaping () -> Content) {
        self.background = background
        self.content = content
    }

    var body: some View {
        VStack(spacing: 0) {
            content()
        }
        .frame(maxWidth: .infinity)
        .background(background)
        .clipShape(RoundedRectangle(cornerRadius: RTMetrics.cardRadius, style: .continuous))
        .padding(.horizontal, RTMetrics.screenMargin)
    }
}

/// 分区：可选 13 pt/500 标题 + 内容，自带顶部 20（首个分区传 10）。
struct RTSection<Content: View>: View {
    let title: String?
    let topPadding: CGFloat
    private let content: () -> Content

    init(
        _ title: String? = nil,
        topPadding: CGFloat = RTMetrics.sectionGap,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.title = title
        self.topPadding = topPadding
        self.content = content
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let title {
                Text(title)
                    .font(RTFont.footnoteMedium)
                    .foregroundStyle(RTColor.label2)
                    .padding(.horizontal, RTMetrics.screenMargin)
                    .padding(.bottom, RTMetrics.sectionHeaderBottom)
            }
            content()
        }
        .padding(.top, topPadding)
    }
}

// MARK: - 说明文字（design-spec §2.15）

/// 表单提示：12 / 17，错误态红
struct RTHint: View {
    let text: String
    let isError: Bool

    init(_ text: String, isError: Bool = false) {
        self.text = text
        self.isError = isError
    }

    var body: some View {
        Text(text)
            .font(RTFont.hint)
            .foregroundStyle(isError ? RTColor.redText : RTColor.label2)
            .lineSpacing(2)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, RTMetrics.screenMargin)
            .padding(.top, 7)
    }
}

/// 分区脚注：13 / 19
struct RTFootnote: View {
    let text: String
    let alignment: TextAlignment

    init(_ text: String, alignment: TextAlignment = .leading) {
        self.text = text
        self.alignment = alignment
    }

    var body: some View {
        Text(text)
            .font(RTFont.footnote)
            .foregroundStyle(RTColor.label2)
            .multilineTextAlignment(alignment)
            .lineSpacing(2)
            .frame(maxWidth: .infinity, alignment: alignment == .center ? .center : .leading)
            .padding(.horizontal, RTMetrics.screenMargin)
            .padding(.top, 7)
    }
}

// MARK: - Sheet 外壳（design-spec §2.16）

/// sheet 顶部标题块（无导航条时用，如进度 sheet）
struct RTSheetHeader: View {
    let title: String
    let subtitle: String?

    init(title: String, subtitle: String? = nil) {
        self.title = title
        self.subtitle = subtitle
    }

    var body: some View {
        VStack(spacing: 3) {
            Text(title)
                .font(RTFont.navTitle)
                .foregroundStyle(RTColor.label)
            if let subtitle {
                Text(subtitle)
                    .font(RTFont.footnote)
                    .foregroundStyle(RTColor.label2)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 6)
    }
}

/// 标准 sheet 外壳：原生导航条（取消 / 标题 / 确认）+ 可滚动内容。
/// 内部含 NavigationStack，因此可以 push 下一页（如「更新时间」），返回时保留草稿。
struct RTSheetScaffold<Content: View>: View {
    let title: String
    let leadingTitle: String
    let trailingTitle: String?
    let trailingEnabled: Bool
    let background: Color
    let onLeading: (() -> Void)?
    let onTrailing: (() -> Void)?
    private let content: () -> Content

    init(
        title: String,
        leadingTitle: String = "取消",
        trailingTitle: String? = nil,
        trailingEnabled: Bool = true,
        background: Color = RTColor.sheetBg,
        onLeading: (() -> Void)? = nil,
        onTrailing: (() -> Void)? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.title = title
        self.leadingTitle = leadingTitle
        self.trailingTitle = trailingTitle
        self.trailingEnabled = trailingEnabled
        self.background = background
        self.onLeading = onLeading
        self.onTrailing = onTrailing
        self.content = content
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    content()
                }
                .padding(.bottom, RTMetrics.sheetContentBottom)
                .frame(maxWidth: RTMetrics.contentMaxWidth)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(background)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    RTSheetLeadingButton(title: leadingTitle, action: onLeading)
                }
                if let trailingTitle {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            onTrailing?()
                        } label: {
                            Text(trailingTitle)
                                .font(RTFont.navTitle)
                                .foregroundStyle(trailingEnabled ? RTColor.blueText : RTColor.label3)
                        }
                        .disabled(!trailingEnabled)
                    }
                }
            }
            .toolbarBackground(RTColor.sheetNavBg, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
        .background(background.ignoresSafeArea())
        .presentationBackground(background)
        .tint(RTColor.blueText)
    }
}

private struct RTSheetLeadingButton: View {
    let title: String
    let action: (() -> Void)?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Button(title) {
            if let action {
                action()
            } else {
                dismiss()
            }
        }
        .font(RTFont.action)
        .foregroundStyle(RTColor.blueText)
    }
}

// MARK: - 观看进度卡（design-spec §2.11）

struct RTProgressCard: View {
    @Binding var current: Int
    let total: Int
    let summary: String
    let isEditable: Bool
    let onTapCount: (() -> Void)?
    let background: Color

    @State private var draftText: String = ""

    init(
        current: Binding<Int>,
        total: Int,
        summary: String,
        isEditable: Bool = false,
        background: Color = RTColor.bgCard,
        onTapCount: (() -> Void)? = nil
    ) {
        self._current = current
        self.total = total
        self.summary = summary
        self.isEditable = isEditable
        self.background = background
        self.onTapCount = onTapCount
    }

    private var clampedTotal: Int { max(total, 1) }

    var body: some View {
        VStack(spacing: 14) {
            HStack(spacing: 22) {
                stepButton(systemImage: "minus", enabled: current > 0) {
                    current = max(0, current - 1)
                }
                counter
                stepButton(systemImage: "plus", enabled: current < clampedTotal) {
                    current = min(clampedTotal, current + 1)
                }
            }

            RTProgressBar(current: current, total: clampedTotal, height: RTMetrics.barLarge)

            summaryText
                .frame(maxWidth: .infinity, alignment: .center)
        }
        .padding(EdgeInsets(top: 18, leading: 18, bottom: 16, trailing: 18))
        .background(background)
        .clipShape(RoundedRectangle(cornerRadius: RTMetrics.cardRadius, style: .continuous))
    }

    /// 说明 13 label2，其中百分比数字 600 / label（§2.11.6）
    private var summaryText: Text {
        let parts = summary.components(separatedBy: " · ")
        guard parts.count > 1, parts[0].hasSuffix("%") else {
            return Text(summary)
                .font(RTFont.footnote)
                .foregroundStyle(RTColor.label2)
        }
        let percent = Text(parts[0])
            .font(RTFont.footnoteSemibold)
            .foregroundStyle(RTColor.label)
        let rest = Text(" · " + parts.dropFirst().joined(separator: " · "))
            .font(RTFont.footnote)
            .foregroundStyle(RTColor.label2)
        return percent + rest
    }

    private var counter: some View {
        HStack(alignment: .firstTextBaseline, spacing: 7) {
            Group {
                if isEditable {
                    TextField("0", text: $draftText)
                        .multilineTextAlignment(.center)
                        .keyboardType(.numberPad)
                        .frame(width: RTMetrics.counterWidth)
                } else {
                    Text("\(current)")
                        .frame(width: RTMetrics.counterWidth)
                        .contentShape(Rectangle())
                        .onTapGesture { onTapCount?() }
                }
            }
            .font(RTFont.hugeNumber)
            .tracking(-1.2)
            .monospacedDigit()
            .foregroundStyle(RTColor.label)

            Text("/ \(clampedTotal) 集")
                .font(RTFont.rowMedium)
                .foregroundStyle(RTColor.label2)
        }
        .onAppear { draftText = "\(current)" }
        .onChange(of: current) { _, newValue in
            if Int(draftText) != newValue { draftText = "\(newValue)" }
        }
        .onChange(of: draftText) { _, newValue in
            guard isEditable else { return }
            let digits = newValue.filter(\.isNumber)
            let parsed = Int(digits) ?? 0
            let clamped = min(max(parsed, 0), clampedTotal)
            if clamped != current { current = clamped }
        }
    }

    private func stepButton(systemImage: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 20))
        }
        .buttonStyle(RTStepButtonStyle(isEnabled: enabled))
        .disabled(!enabled)
    }
}

private struct RTStepButtonStyle: ButtonStyle {
    let isEnabled: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(isEnabled ? RTColor.blue : RTColor.label3)
            .frame(width: RTMetrics.stepperSize, height: RTMetrics.stepperSize)
            .background(
                configuration.isPressed ? RTColor.fill1 : RTColor.fill3,
                in: Circle()
            )
            // 圆形按钮四角是透明的，补齐后再点满 44 × 44 的触控区
            .contentShape(Rectangle())
    }
}

// MARK: - 时间滚轮（design-spec §2.19）

struct RTTimeWheel: View {
    @Binding var hour: Int
    @Binding var minute: Int

    private let hours = Array(0...23)
    private let minutes = Array(stride(from: 0, through: 55, by: 5))

    init(hour: Binding<Int>, minute: Binding<Int>) {
        self._hour = hour
        self._minute = minute
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(RTColor.fill3)
                .frame(height: 44)
                .padding(.horizontal, RTMetrics.screenMargin)

            HStack(spacing: 0) {
                RTWheelColumn(values: hours, selection: $hour) { String(format: "%02d", $0) }
                Text(":")
                    .font(RTFont.wheelSelected)
                    .foregroundStyle(RTColor.label)
                    .frame(width: 12)
                RTWheelColumn(values: minutes, selection: $minute) { String(format: "%02d", $0) }
            }
        }
        .frame(height: 220)
    }
}

struct RTWheelColumn: View {
    let values: [Int]
    @Binding var selection: Int
    let format: (Int) -> String

    private let rowHeight: CGFloat = 44
    private let visibleHeight: CGFloat = 220

    init(values: [Int], selection: Binding<Int>, format: @escaping (Int) -> String) {
        self.values = values
        self._selection = selection
        self.format = format
    }

    private var position: Binding<Int?> {
        Binding(
            get: { selection },
            set: { newValue in
                if let newValue, newValue != selection { selection = newValue }
            }
        )
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical) {
                // 首尾各占半屏，让首 / 尾项也能居中；不能用 .contentMargins，
                // 否则 scrollPosition 解析 id 时会忽略这段偏移，首帧正好差两行。
                // 占位必须与行同属 scrollTargetLayout，否则 id 对齐以内部布局为原点。
                VStack(spacing: 0) {
                    Color.clear
                        .frame(height: (visibleHeight - rowHeight) / 2)

                    ForEach(values, id: \.self) { value in
                        Text(format(value))
                            .font(value == selection ? RTFont.wheelSelected : RTFont.wheel)
                            .foregroundStyle(value == selection ? RTColor.label : RTColor.label3)
                            .monospacedDigit()
                            .frame(width: 70, height: rowHeight)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                withAnimation(.easeOut(duration: 0.2)) { selection = value }
                            }
                            .id(value)
                    }

                    Color.clear
                        .frame(height: (visibleHeight - rowHeight) / 2)
                }
                .scrollTargetLayout()
            }
            .scrollIndicators(.hidden)
            .scrollPosition(id: position, anchor: .center)
            .scrollTargetBehavior(.viewAligned)
            .task {
                // 只校正首帧：scrollPosition 不会在首次布局时定位到初值。
                await Task.yield()
                proxy.scrollTo(selection, anchor: .center)
            }
        }
        .frame(width: 70, height: visibleHeight)
    }
}

// MARK: - 开关行（refactor-ui.md §3）

/// 整行可点的开关行：51 × 31 轨道、27 pt 白色圆钮、开启系统绿。
/// 置灰时不响应点击，但仍显示当前实际状态（避免「点了没反应」的假开关）。
struct RTSwitchRow: View {
    let title: String
    let isOn: Bool
    var isEnabled: Bool = true
    var showsDivider: Bool = true
    let onToggle: () -> Void

    var body: some View {
        Button {
            if isEnabled { onToggle() }
        } label: {
            HStack(spacing: RTMetrics.rowSpacing) {
                Text(title)
                    .font(RTFont.row)
                    .foregroundStyle(RTColor.label)

                Spacer(minLength: 8)

                RTSwitch(isOn: isOn)
            }
            .padding(.horizontal, RTMetrics.screenMargin)
            .padding(.vertical, RTMetrics.rowVPadding)
            .frame(minHeight: RTMetrics.rowMinHeight)
            .contentShape(Rectangle())
            .overlay(alignment: .top) {
                if showsDivider {
                    RTHairline().padding(.leading, RTMetrics.screenMargin)
                }
            }
        }
        .buttonStyle(RTPressableStyle(pressedBackground: isEnabled ? RTColor.pressBg : nil))
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.45)
        .accessibilityAddTraits(isOn ? [.isSelected] : [])
    }
}

/// 开关图形本体（轨道 + 圆钮），不接收点击，点击由所在行负责。
struct RTSwitch: View {
    let isOn: Bool

    var body: some View {
        Capsule()
            .fill(isOn ? RTColor.green : RTColor.fill1)
            .frame(width: 51, height: 31)
            .overlay(alignment: isOn ? .trailing : .leading) {
                Circle()
                    .fill(Color.white)
                    .frame(width: 27, height: 27)
                    .shadow(color: .black.opacity(0.18), radius: 2.5, y: 2)
                    .shadow(color: .black.opacity(0.12), radius: 0.5)
                    .padding(2)
            }
            .animation(.easeInOut(duration: 0.2), value: isOn)
            .accessibilityHidden(true)
    }
}

// MARK: - 占位（仅用于待实现的屏幕，正式实现时删除）

struct RTPlaceholder: View {
    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(RTFont.emptyBody)
            .foregroundStyle(RTColor.label2)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 60)
    }
}

// MARK: - 枚举 → 分段 / chip 选项

extension MediaKind {
    static var segmentOptions: [RTSegmentedOption<MediaKind>] {
        allCases.map { RTSegmentedOption($0.displayName, $0) }
    }
}

extension SeriesWatch {
    static var segmentOptions: [RTSegmentedOption<SeriesWatch>] {
        allCases.map { RTSegmentedOption($0.displayName, $0) }
    }
}

extension MovieWatch {
    static var segmentOptions: [RTSegmentedOption<MovieWatch>] {
        allCases.map { RTSegmentedOption($0.displayName, $0) }
    }
}

extension ReleaseState {
    static var segmentOptions: [RTSegmentedOption<ReleaseState>] {
        allCases.map { RTSegmentedOption($0.displayName, $0) }
    }
}

extension SeriesFilter {
    static var chipTitles: [String] { allCases.map(\.displayName) }
}

extension MovieFilter {
    static var segmentOptions: [RTSegmentedOption<MovieFilter>] {
        allCases.map { RTSegmentedOption($0.displayName, $0) }
    }
}
