import SwiftUI

/// 剧集的「更多操作」流程（design-spec §3.18 / §3.16 / §3.17）：
/// 操作面板 →「标记为已看完」确认 →「删除作品」确认。
///
/// 首页与追剧共用同一份，避免同一操作在不同屏幕出现不同文案或漏分支。
struct SeriesActionsModifier: ViewModifier {
    @Environment(AppStore.self) private var store

    @Binding var target: Series?
    let onEdit: (Series) -> Void

    @State private var completeTarget: Series?
    @State private var deleteTarget: Series?

    func body(content: Content) -> some View {
        content
            .confirmationDialog(
                "",
                isPresented: Binding(
                    get: { target != nil },
                    set: { if !$0 { target = nil } }
                ),
                titleVisibility: .hidden
            ) {
                if let item = target {
                    Button("编辑信息") { onEdit(item) }
                    if item.watch == .completed {
                        Button("移回正在追") { store.moveSeriesToWatching(id: item.id) }
                    } else {
                        Button("标记为已看完") { completeTarget = item }
                    }
                    Button("删除作品", role: .destructive) { deleteTarget = item }
                }
                Button("取消", role: .cancel) {}
            }
            .alert(
                "标记为已看完？",
                isPresented: Binding(
                    get: { completeTarget != nil },
                    set: { if !$0 { completeTarget = nil } }
                ),
                presenting: completeTarget
            ) { item in
                Button("取消", role: .cancel) {}
                Button("标记已完成") { store.markSeriesCompleted(id: item.id) }
            } message: { item in
                Text("《\(item.title)》共 \(item.total) 集，确认后移到已看完，随时可以改回。")
            }
            .alert(
                "删除「\(deleteTarget?.title ?? "")」？",
                isPresented: Binding(
                    get: { deleteTarget != nil },
                    set: { if !$0 { deleteTarget = nil } }
                ),
                presenting: deleteTarget
            ) { item in
                Button("取消", role: .cancel) {}
                Button("删除", role: .destructive) { store.deleteSeries(id: item.id) }
            } message: { _ in
                Text("观看进度与评分会一起删除，此操作无法撤销。")
            }
    }
}

extension View {
    /// 给列表页挂上剧集「更多操作」的三段式流程。
    /// - Parameters:
    ///   - target: 当前点开更多操作的作品，nil 即关闭
    ///   - onEdit: 「编辑信息」的落点，由调用方决定弹哪个 sheet
    func seriesActions(target: Binding<Series?>, onEdit: @escaping (Series) -> Void) -> some View {
        modifier(SeriesActionsModifier(target: target, onEdit: onEdit))
    }
}
