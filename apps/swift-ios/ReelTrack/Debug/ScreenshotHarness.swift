#if DEBUG
import SwiftUI

/// 截图 / 自测专用：用启动参数直接打开深层页面，省去手工点击。
///
///     xcrun simctl launch booted com.reeltrack.app -rtRoute series:frieren
///     xcrun simctl launch booted com.reeltrack.app -rtSheet add
///
/// `-rtRoute`：`series:<id>` / `movie:<id>`
/// `-rtSheet`：`add` / `edit` / `progress` / `airTime` / `search`
///
/// 仅 DEBUG 编译，不影响正式行为。
struct ScreenshotHarness: ViewModifier {
    @Environment(AppStore.self) private var store

    @State private var sheet: SheetKind?
    @State private var showSearch = false
    @State private var didApply = false

    enum SheetKind: String, Identifiable {
        case add, edit, progress, airTime
        var id: String { rawValue }
    }

    func body(content: Content) -> some View {
        content
            .task {
                guard !didApply else { return }
                didApply = true
                // 等首个渲染周期结束再弹层，避免 sheet 被 NavigationStack 初始化吞掉
                try? await Task.sleep(nanoseconds: 300_000_000)
                applyRoute()
                // 切 Tab 会触发 resetPaths()，所以要等它跑完再写栈
                try? await Task.sleep(nanoseconds: 600_000_000)
                applyPath()
                applyAction()
                applyOverlay()
            }
            .sheet(item: $sheet) { kind in
                switch kind {
                case .add:
                    AddEditSheet(mode: .add, presetKind: .anime)
                case .edit:
                    AddEditSheet(mode: .editSeries("tlou"), presetKind: .tv)
                case .progress:
                    ProgressSheet(seriesID: "tlou")
                case .airTime:
                    NavigationStack {
                        AirTimeView(weekday: 5, airTime: "20:00") { _, _ in }
                    }
                }
            }
            .fullScreenCover(isPresented: $showSearch) {
                SearchView()
            }
    }

    private func applyRoute() {
        guard let raw = UserDefaults.standard.string(forKey: "rtRoute") else { return }
        switch raw.split(separator: ":", maxSplits: 1).first {
        case "series", "movie":
            store.selectedTab = .home
        default:
            break
        }
    }

    private func applyPath() {
        guard let raw = UserDefaults.standard.string(forKey: "rtRoute") else { return }
        let parts = raw.split(separator: ":", maxSplits: 1).map(String.init)
        switch parts.first {
        case "series":
            guard parts.count > 1 else { return }
            store.homePath = [.series(parts[1])]
        case "movie":
            guard parts.count > 1 else { return }
            store.homePath = [.movie(parts[1])]
        default:
            break
        }
    }

    private func applyAction() {
        guard let raw = UserDefaults.standard.string(forKey: "rtAction") else { return }
        let parts = raw.split(separator: ":", maxSplits: 1).map(String.init)
        guard parts.count > 1 else { return }
        switch parts[0] {
        case "complete":
            store.markSeriesCompleted(id: parts[1])
        case "watch":
            if let watch = SeriesWatch(rawValue: parts[1]) {
                store.setSeriesWatch(id: "frieren", watch: watch)
            }
        case "appearance":
            switch parts[1] {
            case "system":
                store.setFollowSystem(true)
            case "dark":
                store.setFollowSystem(false)
                store.setDarkMode(true)
            default:
                store.setFollowSystem(false)
                store.setDarkMode(false)
            }
        default:
            break
        }
    }

    private func applyOverlay() {
        guard let raw = UserDefaults.standard.string(forKey: "rtSheet") else { return }
        if raw == "search" {
            showSearch = true
        } else if let kind = SheetKind(rawValue: raw) {
            sheet = kind
        }
    }
}
#endif
