import SwiftUI
import UIKit

// MARK: - 动态颜色构造

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }

    /// 0...255 分量的 rgba
    convenience init(r: CGFloat, g: CGFloat, b: CGFloat, a: CGFloat) {
        self.init(red: r / 255, green: g / 255, blue: b / 255, alpha: a)
    }
}

extension Color {
    /// 浅色 / 深色两套值组成的动态色（随 preferredColorScheme 即时切换）
    init(light: UIColor, dark: UIColor) {
        self.init(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark ? dark : light
        })
    }
}

// MARK: - 颜色令牌（对应 tokens.md §1）

enum RTColor {

    // 1.1 基础语义色
    static let bgGrouped = Color(light: .init(hex: 0xF2F2F7), dark: .init(hex: 0x000000))
    static let bgCard = Color(light: .init(hex: 0xFFFFFF), dark: .init(hex: 0x1C1C1E))
    static let label = Color(light: .init(hex: 0x000000), dark: .init(hex: 0xFFFFFF))
    static let label2 = Color(
        light: .init(r: 60, g: 60, b: 67, a: 0.60),
        dark: .init(r: 235, g: 235, b: 245, a: 0.60)
    )
    static let label3 = Color(
        light: .init(r: 60, g: 60, b: 67, a: 0.30),
        dark: .init(r: 235, g: 235, b: 245, a: 0.30)
    )
    static let separator = Color(
        light: .init(r: 60, g: 60, b: 67, a: 0.29),
        dark: .init(r: 84, g: 84, b: 88, a: 0.65)
    )
    static let fill1 = Color(
        light: .init(r: 120, g: 120, b: 128, a: 0.20),
        dark: .init(r: 120, g: 120, b: 128, a: 0.36)
    )
    static let fill2 = Color(
        light: .init(r: 120, g: 120, b: 128, a: 0.14),
        dark: .init(r: 120, g: 120, b: 128, a: 0.32)
    )
    static let fill3 = Color(
        light: .init(r: 118, g: 118, b: 128, a: 0.12),
        dark: .init(r: 118, g: 118, b: 128, a: 0.24)
    )
    static let navBg = Color(light: .init(hex: 0xF2F2F7), dark: .init(hex: 0x000000))
    static let pressBg = Color(light: .init(hex: 0xEFEFF3), dark: .init(hex: 0x2C2C2E))
    static let sheetNavBg = Color(light: .init(hex: 0xF9F9F9), dark: .init(hex: 0x1C1C1E))
    static let alertBg = Color(
        light: .init(r: 249, g: 249, b: 249, a: 0.97),
        dark: .init(r: 44, g: 44, b: 46, a: 0.98)
    )
    static let alertLine = Color(
        light: .init(r: 60, g: 60, b: 67, a: 0.36),
        dark: .init(r: 84, g: 84, b: 88, a: 0.60)
    )
    static let tabBg = Color(
        light: .init(r: 249, g: 249, b: 249, a: 0.94),
        dark: .init(r: 22, g: 22, b: 24, a: 0.94)
    )
    /// Tab bar 不透明底色：设计稿的模糊层等同于白底，改用不透明色以保证滚动时始终是白底。
    static let tabBarSolid = Color(light: .init(hex: 0xF9F9F9), dark: .init(hex: 0x161618))
    static let tabInactive = Color(light: .init(hex: 0x7C7C82), dark: .init(hex: 0x8E8E93))
    static let grabber = Color(
        light: .init(r: 60, g: 60, b: 67, a: 0.30),
        dark: .init(r: 235, g: 235, b: 245, a: 0.30)
    )
    static let scrim = Color(
        light: .init(r: 0, g: 0, b: 0, a: 0.34),
        dark: .init(r: 0, g: 0, b: 0, a: 0.50)
    )

    // 1.2 强调色与状态色
    static let blue = Color(light: .init(hex: 0x007AFF), dark: .init(hex: 0x0A84FF))
    static let bluePress = Color(light: .init(hex: 0x0062CC), dark: .init(hex: 0x0060DF))
    static let blueText = Color(light: .init(hex: 0x0062CC), dark: .init(hex: 0x0A84FF))
    static let orange = Color(light: .init(hex: 0xFF9500), dark: .init(hex: 0xFF9F0A))
    static let orangeText = Color(light: .init(hex: 0xA85400), dark: .init(hex: 0xFFB340))
    static let green = Color(light: .init(hex: 0x34C759), dark: .init(hex: 0x30D158))
    static let greenText = Color(light: .init(hex: 0x1F7A38), dark: .init(hex: 0x5BE07A))
    static let redText = Color(light: .init(hex: 0xD70015), dark: .init(hex: 0xFF453A))
    static let starOff = Color(light: .init(hex: 0xD9D9DF), dark: .init(hex: 0x48484A))

    // 1.3 徽章
    static let badgeOrangeText = Color(light: .init(hex: 0xA85400), dark: .init(hex: 0xFFB340))
    static let badgeOrangeBg = Color(
        light: .init(r: 255, g: 149, b: 0, a: 0.16),
        dark: .init(r: 255, g: 159, b: 10, a: 0.18)
    )
    static let badgeGreenText = Color(light: .init(hex: 0x1F7A38), dark: .init(hex: 0x5BE07A))
    static let badgeGreenBg = Color(
        light: .init(r: 52, g: 199, b: 89, a: 0.16),
        dark: .init(r: 48, g: 209, b: 88, a: 0.18)
    )
    static let badgeBlueText = Color(light: .init(hex: 0x0062CC), dark: .init(hex: 0x7CBAFF))
    static let badgeBlueBg = Color(
        light: .init(r: 0, g: 122, b: 255, a: 0.12),
        dark: .init(r: 10, g: 132, b: 255, a: 0.26)
    )
    static let badgeGrayText = Color(light: .init(hex: 0x616168), dark: .init(hex: 0xD1D1D6))
    static let badgeGrayBg = Color(
        light: .init(r: 120, g: 120, b: 128, a: 0.14),
        dark: .init(r: 120, g: 120, b: 128, a: 0.32)
    )

    // 1.4 sheet 抬升一阶（深色面板比页面高一阶）
    static let sheetBg = Color(light: .init(hex: 0xF2F2F7), dark: .init(hex: 0x1C1C1E))
    static let sheetCard = Color(light: .init(hex: 0xFFFFFF), dark: .init(hex: 0x2C2C2E))
    static let sheetPress = Color(light: .init(hex: 0xEFEFF3), dark: .init(hex: 0x3A3A3C))
    static let sheetFill3 = Color(
        light: .init(r: 118, g: 118, b: 128, a: 0.12),
        dark: .init(r: 118, g: 118, b: 128, a: 0.32)
    )

    /// 分段控件选中段底色
    static let segOn = Color(light: .init(hex: 0xFFFFFF), dark: .init(hex: 0x636366))
}

// MARK: - 字体令牌（对应 tokens.md §2，全部固定 pt，不接 Dynamic Type）

enum RTFont {
    /// 34 / 700 / −0.5
    static let largeTitle = Font.system(size: 34, weight: .bold)
    /// 22 / 600 / −0.3
    static let statNumber = Font.system(size: 22, weight: .semibold)
    /// 17 / 600
    static let navTitle = Font.system(size: 17, weight: .semibold)
    /// 17 / 400，行标题、正文、表单值
    static let row = Font.system(size: 17)
    /// 17 / 500，媒体行标题、计数单位
    static let rowMedium = Font.system(size: 17, weight: .medium)
    /// 17 / 600，主按钮
    static let button = Font.system(size: 17, weight: .semibold)
    /// 17 / 400，次级按钮与行操作
    static let action = Font.system(size: 17)
    /// 17 / 500，次级按钮
    static let actionMedium = Font.system(size: 17, weight: .medium)
    /// 15 / 400，副标题、说明
    static let sub = Font.system(size: 15)
    /// 15 / 500
    static let subMedium = Font.system(size: 15, weight: .medium)
    /// 15 / 600，下次更新时间强调值
    static let subEmphasis = Font.system(size: 15, weight: .semibold)
    /// 13 / 500，分区标题 / 筛选 chip / 分段
    static let footnoteMedium = Font.system(size: 13, weight: .medium)
    /// 13 / 400
    static let footnote = Font.system(size: 13)
    /// 13 / 600，评分文字、进度说明里的数字
    static let footnoteSemibold = Font.system(size: 13, weight: .semibold)
    /// 14 / 400，空状态正文
    static let emptyBody = Font.system(size: 14)
    /// 12 / 400，表单提示 / 统计说明
    static let hint = Font.system(size: 12)
    /// 11 / 600，徽章
    static let badge = Font.system(size: 11, weight: .semibold)
    /// 10 / 500，Tab 标签
    static let tabLabel = Font.system(size: 10, weight: .medium)
    /// 44 / 700 / −1.2，大号集数
    static let hugeNumber = Font.system(size: 44, weight: .bold)
    /// 19 / 400，滚轮数字
    static let wheel = Font.system(size: 19)
    /// 19 / 500，滚轮居中项
    static let wheelSelected = Font.system(size: 19, weight: .medium)
}

// MARK: - 间距 / 尺寸 / 圆角令牌（对应 tokens.md §3–§5）

enum RTMetrics {
    /// 页面左右外边距
    static let screenMargin: CGFloat = 16
    /// 分区之间垂直间距
    static let sectionGap: CGFloat = 20
    /// 第一个分区距导航 10
    static let firstSectionGap: CGFloat = 10
    /// 分区标题到卡片
    static let sectionHeaderBottom: CGFloat = 7
    /// 普通行最小高
    static let rowMinHeight: CGFloat = 44
    /// 普通行上下内边距
    static let rowVPadding: CGFloat = 9
    /// 操作行 / 危险行最小高
    static let actionRowHeight: CGFloat = 48
    /// 行内元素间距
    static let rowSpacing: CGFloat = 10
    /// 分割线粗细
    static let hairline: CGFloat = 0.5
    /// 分组卡片 / 统计卡 / 进度卡圆角
    static let cardRadius: CGFloat = 10
    /// 徽章
    static let badgeHeight: CGFloat = 20
    static let badgeRadius: CGFloat = 6
    static let badgeHPadding: CGFloat = 7
    /// 进度条高度
    static let barSmall: CGFloat = 4
    static let barLarge: CGFloat = 6
    /// 分段控件
    static let segHeight: CGFloat = 32
    static let segRadius: CGFloat = 9
    static let segOnRadius: CGFloat = 7
    /// chip
    static let chipHeight: CGFloat = 30
    static let chipHPadding: CGFloat = 13
    /// 按钮
    static let buttonHeight: CGFloat = 50
    static let buttonRadius: CGFloat = 12
    static let compactButtonHeight: CGFloat = 40
    static let compactButtonRadius: CGFloat = 10
    /// 导航
    static let navHeight: CGFloat = 44
    static let navButtonSize: CGFloat = 44
    static let sheetNavHeight: CGFloat = 50
    /// sheet
    static let sheetBottomPadding: CGFloat = 28
    static let sheetContentBottom: CGFloat = 20
    static let sheetCornerRadius: CGFloat = 12
    /// 内容区最大宽度（iPad / 横屏居中）
    static let contentMaxWidth: CGFloat = 600
    /// 进度 sheet 高度
    static let progressSheetHeight: CGFloat = 340
    /// 大号集数点击区
    static let counterWidth: CGFloat = 108
    /// 步进按钮
    static let stepperSize: CGFloat = 44
}

// MARK: - 外观偏好 → 配色方案

extension AppearanceSettings {
    /// nil 表示跟随系统
    var colorScheme: ColorScheme? {
        followSystem ? nil : (darkMode ? .dark : .light)
    }
}
