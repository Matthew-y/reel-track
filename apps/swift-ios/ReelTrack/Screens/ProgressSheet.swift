import SwiftUI

/// 编辑观看进度（design-spec §3.12，6 个元素）
/// 高度固定 340，由本视图自己声明 detent，调用方直接 `.sheet { ProgressSheet(seriesID:) }`。
struct ProgressSheet: View {
    let seriesID: String

    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    /// 草稿值：只在「保存」时写回 store。
    @State private var draft = 0

    init(seriesID: String) {
        self.seriesID = seriesID
    }

    private var series: Series? { store.series(id: seriesID) }

    var body: some View {
        VStack(spacing: 0) {
            // 自绘拖拽条（§2.16）：系统 grabber 会和标题重叠，这里自己画。
            Capsule().fill(RTColor.grabber)
                .frame(width: 36, height: 5)
                .padding(.top, 6)
                .padding(.bottom, 2)
                .allowsHitTesting(false)

            RTSheetHeader(title: "编辑观看进度", subtitle: series?.title)

            if let series {
                RTProgressCard(
                    current: Binding(
                        get: { draft },
                        set: { draft = $0 }
                    ),
                    total: series.total,
                    summary: draftSeries(series).sheetProgressText,
                    isEditable: true,
                    background: RTColor.sheetCard
                )
                .padding(.horizontal, RTMetrics.screenMargin)
                .padding(.top, 18)
            }

            Spacer(minLength: 0)

            HStack(spacing: 10) {
                RTSecondaryButton("取消", background: RTColor.sheetCard) { dismiss() }
                RTPrimaryButton("保存") { save() }
            }
            .padding(.horizontal, RTMetrics.screenMargin)
            .padding(.top, 14)
            .padding(.bottom, 2)
        }
        .frame(maxWidth: RTMetrics.contentMaxWidth)
        .frame(maxWidth: .infinity)
        .background(RTColor.sheetBg)
        .onAppear { draft = series?.current ?? 0 }
        .presentationDetents([.height(RTMetrics.progressSheetHeight)])
        .presentationDragIndicator(.hidden)
        .presentationCornerRadius(RTMetrics.sheetCornerRadius)
        .presentationBackground(RTColor.sheetBg)
    }

    /// 用草稿集数算「83% · 共 24 集」，复用模型派生逻辑。
    private func draftSeries(_ series: Series) -> Series {
        var value = series
        value.current = min(max(draft, 0), series.total)
        return value
    }

    private func save() {
        guard let series else {
            dismiss()
            return
        }
        // 写入集数；待看且 >0 自动转正在追；加满且未完成时写入 pendingCompletionPrompt，
        // 详情页的 alert 会在本 sheet 关闭后自动接住。
        store.setSeriesProgress(id: seriesID, to: min(max(draft, 0), series.total))
        dismiss()
    }
}
