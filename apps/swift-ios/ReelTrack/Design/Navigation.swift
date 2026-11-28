import SwiftUI

// MARK: - Tab

enum RTTab: Int, CaseIterable, Hashable, Identifiable, Sendable {
    case home
    case series
    case movie
    case profile

    var id: Int { rawValue }

    /// 首页 / 追剧 / 电影 / 我的
    var title: String {
        switch self {
        case .home: return "首页"
        case .series: return "追剧"
        case .movie: return "电影"
        case .profile: return "我的"
        }
    }

    /// Tab 图标（系统自动切换选中实心变体）
    var icon: String {
        switch self {
        case .home: return "house"
        case .series: return "tv"
        case .movie: return "film"
        case .profile: return "person"
        }
    }
}

// MARK: - 路由

/// 每个 Tab 的 NavigationStack 共用这一套目的地。
enum Route: Hashable {
    case series(String)
    case movie(String)
}

/// 「添加 / 编辑作品」sheet 的三种模式
enum AddEditMode: Hashable {
    case add
    case editSeries(String)
    case editMovie(String)

    var isEditing: Bool {
        if case .add = self { return false }
        return true
    }
}

// MARK: - 导航图标按钮（design-spec §2.1.3）

struct RTToolbarIconButton: View {
    let systemImage: String
    let action: () -> Void

    init(_ systemImage: String, action: @escaping () -> Void) {
        self.systemImage = systemImage
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: glyphSize, weight: .regular))
                .foregroundStyle(RTColor.blue)
                .frame(width: RTMetrics.navButtonSize, height: RTMetrics.navButtonSize)
                .contentShape(Rectangle())
        }
        .buttonStyle(RTPressableStyle(pressedOpacity: 0.45))
    }

    /// 设计稿的导航图标是 22 pt 的 24-viewBox SVG（笔画 1.7），字形实际只占约 18 pt；
    /// SF Symbol 同字号下字形明显更大、且各字形大小不一，按字形逐个校正，
    /// 让放大镜、加号、省略号在 44 pt 按钮里视觉一致。
    private var glyphSize: CGFloat {
        switch systemImage {
        case "magnifyingglass": return 17
        case "plus": return 21
        default: return 20
        }
    }
}

// MARK: - 导航外观修饰器

private struct RTRootChrome: ViewModifier {
    let title: String

    func body(content: Content) -> some View {
        content
            .background(RTColor.bgGrouped.ignoresSafeArea())
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.large)
            .toolbarBackground(RTColor.navBg, for: .navigationBar)
    }
}

private struct RTDetailChrome: ViewModifier {
    let title: String
    let backTitle: String
    let onBack: (() -> Void)?

    @Environment(\.dismiss) private var dismiss

    func body(content: Content) -> some View {
        content
            .background(RTColor.bgGrouped.ignoresSafeArea())
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden(true)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        if let onBack {
                            onBack()
                        } else {
                            dismiss()
                        }
                    } label: {
                        HStack(spacing: 1) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 20, weight: .regular))
                            Text(backTitle)
                                .font(RTFont.action)
                        }
                        .foregroundStyle(RTColor.blueText)
                        .contentShape(Rectangle())
                    }
                }
            }
            .toolbar(.hidden, for: .tabBar)
            .toolbarBackground(RTColor.navBg, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .tint(RTColor.blue)
    }
}

extension View {
    /// Tab 根屏外观：large title + navBg 导航栏 + bgGrouped 背景。
    func rtRootChrome(_ title: String) -> some View {
        modifier(RTRootChrome(title: title))
    }

    /// 详情 / 外观页外观：inline 标题、自定义返回文字、隐藏 Tab bar。
    func rtDetailChrome(_ title: String, back: String, onBack: (() -> Void)? = nil) -> some View {
        modifier(RTDetailChrome(title: title, backTitle: back, onBack: onBack))
    }

    /// 内容区最大宽度 600 居中（iPad / 横屏不拉伸，iPhone 无影响）
    func rtColumnWidth() -> some View {
        frame(maxWidth: RTMetrics.contentMaxWidth)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - 自绘导航条（原生导航不可用时使用）

/// compact 导航条：高 44，返回「‹ 标题」+ 居中标题 + 右侧 22 pt 图标。
struct RTCompactNavBar: View {
    let title: String
    let backTitle: String?
    let onBack: (() -> Void)?
    let trailingSystemImage: String?
    let onTrailing: (() -> Void)?

    @Environment(\.dismiss) private var dismiss

    init(
        title: String,
        backTitle: String? = nil,
        onBack: (() -> Void)? = nil,
        trailingSystemImage: String? = nil,
        onTrailing: (() -> Void)? = nil
    ) {
        self.title = title
        self.backTitle = backTitle
        self.onBack = onBack
        self.trailingSystemImage = trailingSystemImage
        self.onTrailing = onTrailing
    }

    var body: some View {
        ZStack {
            Text(title)
                .font(RTFont.navTitle)
                .foregroundStyle(RTColor.label)
                .lineLimit(1)
                .frame(maxWidth: 190)

            HStack(spacing: 0) {
                if let backTitle {
                    Button {
                        if let onBack {
                            onBack()
                        } else {
                            dismiss()
                        }
                    } label: {
                        HStack(spacing: 1) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 20))
                            Text(backTitle)
                                .font(RTFont.action)
                        }
                        .foregroundStyle(RTColor.blueText)
                        .frame(height: RTMetrics.navHeight)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(RTPressableStyle(pressedOpacity: 0.45))
                }

                Spacer(minLength: 0)

                if let trailingSystemImage {
                    Button {
                        onTrailing?()
                    } label: {
                        Image(systemName: trailingSystemImage)
                            .font(.system(size: 22))
                            .foregroundStyle(RTColor.blue)
                            .frame(width: RTMetrics.navButtonSize, height: RTMetrics.navHeight)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(RTPressableStyle(pressedOpacity: 0.45))
                }
            }
        }
        .padding(.leading, 8)
        .padding(.trailing, 6)
        .frame(height: RTMetrics.navHeight)
        .frame(maxWidth: .infinity)
        .background(RTColor.navBg)
        .overlay(alignment: .bottom) { RTHairline() }
    }
}

/// sheet 导航条：高 50，左「取消」/ 标题 / 右「保存」，底部 0.5 pt 分割线。
struct RTSheetNavBar: View {
    let title: String
    let leadingTitle: String?
    let trailingTitle: String?
    let trailingEnabled: Bool
    let onLeading: (() -> Void)?
    let onTrailing: (() -> Void)?

    @Environment(\.dismiss) private var dismiss

    init(
        title: String,
        leadingTitle: String? = "取消",
        trailingTitle: String? = nil,
        trailingEnabled: Bool = true,
        onLeading: (() -> Void)? = nil,
        onTrailing: (() -> Void)? = nil
    ) {
        self.title = title
        self.leadingTitle = leadingTitle
        self.trailingTitle = trailingTitle
        self.trailingEnabled = trailingEnabled
        self.onLeading = onLeading
        self.onTrailing = onTrailing
    }

    var body: some View {
        ZStack {
            Text(title)
                .font(RTFont.navTitle)
                .foregroundStyle(RTColor.label)
                .lineLimit(1)

            HStack(spacing: 0) {
                if let leadingTitle {
                    Button(leadingTitle) {
                        if let onLeading {
                            onLeading()
                        } else {
                            dismiss()
                        }
                    }
                    .font(RTFont.action)
                    .foregroundStyle(RTColor.blueText)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }

                Spacer(minLength: 0)

                if let trailingTitle {
                    Button(trailingTitle) {
                        onTrailing?()
                    }
                    .font(RTFont.navTitle)
                    .foregroundStyle(trailingEnabled ? RTColor.blueText : RTColor.label3)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                    .disabled(!trailingEnabled)
                }
            }
        }
        .padding(.horizontal, RTMetrics.screenMargin)
        .frame(height: RTMetrics.sheetNavHeight)
        .background(RTColor.sheetNavBg)
        .overlay(alignment: .bottom) { RTHairline() }
    }
}
