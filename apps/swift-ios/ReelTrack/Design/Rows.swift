import SwiftUI

// MARK: - 文本行（design-spec §2.4）

struct RTRow: View {
    enum ValueStyle {
        /// 17 pt / label2（默认）
        case secondary
        /// 15 pt / 600 / label（如「下次更新」的时间）
        case emphasized
    }

    /// 标题样式：默认 17 / label；空态单行文案用 17 / label2（§3.1）
    enum TitleStyle {
        case primary
        case empty
    }

    let title: String
    let value: String?
    let badge: RTBadge?
    let showsChevron: Bool
    let showsDivider: Bool
    let titleStyle: TitleStyle
    let valueStyle: ValueStyle
    let action: (() -> Void)?

    /// - Parameters:
    ///   - title: 左侧标签，17 pt / label
    ///   - value: 右侧值，17 pt / label2
    ///   - badge: 值位置放徽章（与 value 互斥，badge 优先）
    ///   - showsChevron: 是否显示 16 pt 的 chevron.right
    ///   - showsDivider: 顶部 0.5 pt 分割线（卡片内第一行传 false）
    ///   - titleStyle: 标题色，空态单行文案传 .empty
    init(
        _ title: String,
        value: String? = nil,
        badge: RTBadge? = nil,
        showsChevron: Bool = false,
        showsDivider: Bool = true,
        titleStyle: TitleStyle = .primary,
        valueStyle: ValueStyle = .secondary,
        action: (() -> Void)? = nil
    ) {
        self.title = title
        self.value = value
        self.badge = badge
        self.showsChevron = showsChevron
        self.showsDivider = showsDivider
        self.titleStyle = titleStyle
        self.valueStyle = valueStyle
        self.action = action
    }

    private var rowContent: some View {
        HStack(spacing: RTMetrics.rowSpacing) {
            Text(title)
                .font(RTFont.row)
                .foregroundStyle(titleStyle == .empty ? RTColor.label2 : RTColor.label)
                .lineLimit(1)

            Spacer(minLength: 8)

            if let badge {
                badge
            } else if let value {
                Text(value)
                    .font(valueStyle == .emphasized ? RTFont.subEmphasis : RTFont.row)
                    .foregroundStyle(valueStyle == .emphasized ? RTColor.label : RTColor.label2)
                    .monospacedDigit()
                    .lineLimit(1)
            }

            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(RTColor.label3)
            }
        }
        .padding(.horizontal, RTMetrics.screenMargin)
        .padding(.vertical, RTMetrics.rowVPadding)
        .frame(minHeight: RTMetrics.rowMinHeight)
        .overlay(alignment: .top) {
            if showsDivider {
                RTHairline().padding(.leading, RTMetrics.screenMargin)
            }
        }
        .contentShape(Rectangle())
    }

    var body: some View {
        if let action {
            Button(action: action) { rowContent }
                .buttonStyle(RTPressableStyle(pressedBackground: RTColor.pressBg))
        } else {
            rowContent
        }
    }
}

// MARK: - 操作行 / 危险行（design-spec §2.4.5）

struct RTActionRow: View {
    let title: String
    let tint: Color
    let showsDivider: Bool
    let action: () -> Void

    init(
        _ title: String,
        tint: Color = RTColor.blueText,
        showsDivider: Bool = true,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.tint = tint
        self.showsDivider = showsDivider
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(RTFont.action)
                .foregroundStyle(tint)
                .frame(maxWidth: .infinity)
                .frame(minHeight: RTMetrics.actionRowHeight)
                .contentShape(Rectangle())
                .overlay(alignment: .top) {
                    if showsDivider {
                        RTHairline().padding(.leading, RTMetrics.screenMargin)
                    }
                }
        }
        .buttonStyle(RTPressableStyle(pressedBackground: RTColor.pressBg))
    }
}

/// 危险操作行（红字）
struct RTDangerRow: View {
    let title: String
    let showsDivider: Bool
    let action: () -> Void

    init(_ title: String, showsDivider: Bool = true, action: @escaping () -> Void) {
        self.title = title
        self.showsDivider = showsDivider
        self.action = action
    }

    var body: some View {
        RTActionRow(title, tint: RTColor.redText, showsDivider: showsDivider, action: action)
    }
}

// MARK: - 选择行（外观 / 更新星期）

struct RTSelectRow: View {
    let title: String
    let isSelected: Bool
    let showsDivider: Bool
    let action: () -> Void

    init(_ title: String, isSelected: Bool, showsDivider: Bool = true, action: @escaping () -> Void) {
        self.title = title
        self.isSelected = isSelected
        self.showsDivider = showsDivider
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: RTMetrics.rowSpacing) {
                Text(title)
                    .font(RTFont.row)
                    .foregroundStyle(RTColor.label)
                Spacer(minLength: 8)
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(RTColor.blue)
                }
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
        .buttonStyle(RTPressableStyle(pressedBackground: RTColor.pressBg))
    }
}

// MARK: - 表单行（design-spec §2.15）

struct RTFormRow: View {
    let label: String
    @Binding var text: String
    let placeholder: String
    let keyboard: UIKeyboardType
    let showsDivider: Bool

    @FocusState private var isFocused: Bool

    init(
        _ label: String,
        text: Binding<String>,
        placeholder: String = "",
        keyboard: UIKeyboardType = .default,
        showsDivider: Bool = true
    ) {
        self.label = label
        self._text = text
        self.placeholder = placeholder
        self.keyboard = keyboard
        self.showsDivider = showsDivider
    }

    var body: some View {
        HStack(spacing: 12) {
            Text(label)
                .font(RTFont.row)
                .foregroundStyle(RTColor.label)
                .fixedSize()

            TextField("", text: $text, prompt: Text(placeholder).foregroundStyle(RTColor.label3))
                .font(RTFont.row)
                .foregroundStyle(RTColor.label)
                .multilineTextAlignment(.trailing)
                .keyboardType(keyboard)
                .focused($isFocused)
        }
        .padding(.horizontal, RTMetrics.screenMargin)
        .padding(.vertical, 12)
        .frame(minHeight: RTMetrics.rowMinHeight)
        .background(isFocused ? RTColor.pressBg : Color.clear)
        .overlay(alignment: .top) {
            if showsDivider {
                RTHairline().padding(.leading, RTMetrics.screenMargin)
            }
        }
    }
}

// MARK: - 媒体行（design-spec §2.5）

struct RTMediaRow: View {
    let title: String
    let subtitle: String
    let badge: RTBadge?
    let rating: Double?
    let progress: Double?
    let updateText: String?
    let showsEllipsis: Bool
    let showsDivider: Bool
    let onTap: () -> Void
    let onMore: (() -> Void)?

    /// - Parameters:
    ///   - title: 17 pt / 500，单行截断
    ///   - subtitle: 15 pt / label2，如「动漫 · 12 / 28 集」/「2024 · 166 分钟」
    ///   - badge: 标题右侧徽章
    ///   - rating: 电影评分，显示「★ 4.5」
    ///   - progress: 0...1；nil 不显示进度条（待看、电影）
    ///   - updateText: 追剧列表第四行，如「今天 20:00 更新」
    ///   - showsEllipsis: 是否显示右侧 44 × 44 更多按钮
    init(
        title: String,
        subtitle: String,
        badge: RTBadge? = nil,
        rating: Double? = nil,
        progress: Double? = nil,
        updateText: String? = nil,
        showsEllipsis: Bool = false,
        showsDivider: Bool = true,
        onTap: @escaping () -> Void,
        onMore: (() -> Void)? = nil
    ) {
        self.title = title
        self.subtitle = subtitle
        self.badge = badge
        self.rating = rating
        self.progress = progress
        self.updateText = updateText
        self.showsEllipsis = showsEllipsis
        self.showsDivider = showsDivider
        self.onTap = onTap
        self.onMore = onMore
    }

    private var mainContent: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 8) {
                Text(title)
                    .font(RTFont.rowMedium)
                    .foregroundStyle(RTColor.label)
                    .lineLimit(1)
                    .layoutPriority(1)

                Spacer(minLength: 8)

                if let rating {
                    RTRatingLabel(rating: rating)
                }
                if let badge {
                    badge
                }
            }

            Text(subtitle)
                .font(RTFont.sub)
                .foregroundStyle(RTColor.label2)
                .lineLimit(1)

            if let progress {
                RTProgressBar(progress: progress, height: RTMetrics.barSmall)
                    .padding(.trailing, 2)
            }

            if let updateText {
                Text(updateText)
                    .font(RTFont.footnote)
                    .foregroundStyle(RTColor.label2)
                    .lineLimit(1)
            }
        }
        .padding(EdgeInsets(top: 12, leading: RTMetrics.screenMargin, bottom: 12, trailing: 0))
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }

    var body: some View {
        HStack(spacing: 0) {
            Button(action: onTap) { mainContent }
                .buttonStyle(RTPressableStyle(pressedOpacity: 0.6))

            if showsEllipsis, let onMore {
                Button(action: onMore) {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 20))
                        .foregroundStyle(RTColor.label2)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(RTPressableStyle(pressedOpacity: 0.45))
                .padding(.trailing, 2)
            }
        }
        .overlay(alignment: .top) {
            if showsDivider {
                RTHairline().padding(.leading, RTMetrics.screenMargin)
            }
        }
    }
}

// MARK: - 更新行（design-spec §3.1 #10–13）

struct RTUpdateRow: View {
    let title: String
    let episode: String
    let time: String
    let showsDivider: Bool
    let action: () -> Void

    /// - Parameters:
    ///   - title: 作品名 17 pt / 500
    ///   - episode: 「第 13 集」15 pt / label2
    ///   - time: 「今天 20:00」15 pt / 600 / label
    init(
        title: String,
        episode: String,
        time: String,
        showsDivider: Bool = true,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.episode = episode
        self.time = time
        self.showsDivider = showsDivider
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: RTMetrics.rowSpacing) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(RTFont.rowMedium)
                        .foregroundStyle(RTColor.label)
                        .lineLimit(1)
                    Text(episode)
                        .font(RTFont.sub)
                        .foregroundStyle(RTColor.label2)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                Text(time)
                    .font(RTFont.subEmphasis)
                    .foregroundStyle(RTColor.label)
                    .monospacedDigit()
                    .lineLimit(1)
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
        .buttonStyle(RTPressableStyle(pressedBackground: RTColor.pressBg))
    }
}
