import SwiftUI

/// 更新时间设置（design-spec §3.13，18 个元素）
/// 本视图不自带 NavigationStack：作为 fullScreenCover 用时由调用方包一层
/// `NavigationStack { AirTimeView(...) }`；在添加 / 编辑 sheet 内用 push 进入。
struct AirTimeView: View {
    let weekday: Int
    let airTime: String
    let onDone: (Int, String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var draftWeekday: Int
    @State private var hour: Int
    @State private var minute: Int

    init(
        weekday: Int = 5,
        airTime: String = "20:00",
        onDone: @escaping (Int, String) -> Void
    ) {
        self.weekday = weekday
        self.airTime = airTime
        self.onDone = onDone

        let comps = airTime.split(separator: ":").compactMap { Int($0) }
        let h = comps.first ?? 20
        let m = comps.count > 1 ? comps[1] : 0
        _draftWeekday = State(initialValue: (1...7).contains(weekday) ? weekday : 5)
        _hour = State(initialValue: min(max(h, 0), 23))
        _minute = State(initialValue: min(max((m / 5) * 5, 0), 55))
    }

    /// 滚轮里的草稿时间，"HH:mm"
    private var draftTime: String {
        RTWeekday.timeText(hour: hour, minute: minute)
    }

    /// 下次更新预览：复用 Series.nextUpdateText 的推算（今天时间已过则顺延一周）。
    private var nextUpdatePreview: String {
        let draft = Series(
            kind: .anime,
            title: "",
            year: 2000,
            total: 1,
            current: 0,
            watch: .watching,
            release: .releasing,
            weekday: draftWeekday,
            airTime: draftTime
        )
        return draft.nextUpdateText() ?? ""
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // 星期
                RTSection("星期", topPadding: RTMetrics.firstSectionGap) {
                    RTCard {
                        ForEach(Array(RTWeekday.names.enumerated()), id: \.offset) { index, name in
                            RTSelectRow(
                                name,
                                isSelected: draftWeekday == index + 1,
                                showsDivider: index > 0
                            ) {
                                draftWeekday = index + 1
                            }
                        }
                    }
                }

                // 时间
                RTSection("时间") {
                    RTTimeWheel(hour: $hour, minute: $minute)
                        .padding(.bottom, 10)
                }

                // 下次更新（随滚轮与星期实时联动）
                RTSection(nil, topPadding: 0) {
                    RTCard {
                        RTRow("下次更新", value: nextUpdatePreview, showsDivider: false)
                    }
                }

                // 表单提示
                RTHint("已完结的作品不显示下次更新时间。")
            }
            .padding(.bottom, 38)
        }
        .background(RTColor.bgGrouped.ignoresSafeArea())
        .navigationTitle("更新时间")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("取消") { dismiss() }
                    .font(RTFont.action)
                    .foregroundStyle(RTColor.blueText)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("完成") {
                    onDone(draftWeekday, draftTime)
                    dismiss()
                }
                .font(RTFont.navTitle)
                .foregroundStyle(RTColor.blueText)
            }
        }
        .toolbarBackground(RTColor.navBg, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
    }
}
