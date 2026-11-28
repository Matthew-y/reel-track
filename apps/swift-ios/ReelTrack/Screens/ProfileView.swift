import SwiftUI
import UniformTypeIdentifiers

/// 我的（refactor-ui.md §2.3 / §3）：观看统计 + 外观两个开关 + 设置组。
struct ProfileView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.colorScheme) private var colorScheme

    @State private var activeAlert: ProfileAlert?
    @State private var showTransferOptions = false
    @State private var showExporter = false
    @State private var showImporter = false
    @State private var exportDocument: BackupDocument?

    private struct ProfileAlert: Identifiable {
        let id = UUID()
        let title: String
        let message: String

        static func transfer(title: String, message: String) -> ProfileAlert {
            ProfileAlert(title: title, message: message)
        }

        static let about = ProfileAlert(
            title: "ReelTrack",
            message: "版本 1.0.0 · 数据仅保存在本机，无需账号，也不会上传观看记录。"
        )
    }

    /// 「深色模式」开关始终显示当前实际结果：跟随系统时就是系统当前外观。
    private var isDarkNow: Bool { colorScheme == .dark }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                RTSection("观看统计", topPadding: RTMetrics.firstSectionGap) {
                    RTCard {
                        RTRow("动漫已看完", value: "\(store.stats.animeCompleted)", showsDivider: false)
                        RTRow("美剧已看完", value: "\(store.stats.tvCompleted)")
                        RTRow("电影已看", value: "\(store.stats.movieSeen)")
                        RTRow("正在追", value: "\(store.stats.watching)")
                        RTRow("待看", value: "\(store.stats.planned)")
                    }
                }

                RTSection("外观") {
                    RTCard {
                        RTSwitchRow(
                            title: "跟随系统",
                            isOn: store.appearance.followSystem,
                            showsDivider: false
                        ) {
                            store.setFollowSystem(!store.appearance.followSystem)
                        }
                        RTSwitchRow(
                            title: "深色模式",
                            isOn: isDarkNow,
                            isEnabled: !store.appearance.followSystem
                        ) {
                            store.setDarkMode(!store.appearance.darkMode)
                        }
                    }
                    RTFootnote("跟随系统随 iOS 切换；关闭后可手动固定深浅。")
                }

                RTSection("设置") {
                    RTCard {
                        RTSwitchRow(
                            title: "更新提醒",
                            isOn: store.reminderEnabled,
                            showsDivider: false
                        ) {
                            store.setReminder(!store.reminderEnabled)
                        }
                        RTRow("数据导入与导出", showsChevron: true) {
                            showTransferOptions = true
                        }
                        RTRow("关于 ReelTrack", value: "1.0.0", showsChevron: true) {
                            activeAlert = .about
                        }
                    }
                }
            }
            .padding(.bottom, 22)
        }
        .rtRootChrome("我的")
        .confirmationDialog(
            "数据导入与导出",
            isPresented: $showTransferOptions,
            titleVisibility: .visible
        ) {
            Button("导出备份") { exportBackup() }
            Button("导入备份") { showImporter = true }
            Button("取消", role: .cancel) {}
        } message: {
            Text("导出为 JSON 备份文件；导入时按作品名称合并，不会覆盖已有进度。")
        }
        .fileExporter(
            isPresented: $showExporter,
            document: exportDocument,
            contentType: .json,
            defaultFilename: Self.backupFileName()
        ) { result in
            if case .failure(let error) = result {
                activeAlert = .transfer(title: "导出失败", message: error.localizedDescription)
            }
        }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json]) { result in
            handleImport(result)
        }
        .alert(
            activeAlert?.title ?? "",
            isPresented: Binding(
                get: { activeAlert != nil },
                set: { if !$0 { activeAlert = nil } }
            )
        ) {
            Button("好", role: .cancel) { activeAlert = nil }
        } message: {
            Text(activeAlert?.message ?? "")
        }
    }

    // MARK: - 导入 / 导出

    private func exportBackup() {
        do {
            exportDocument = BackupDocument(data: try store.makeBackupData())
            showExporter = true
        } catch {
            activeAlert = .transfer(title: "导出失败", message: error.localizedDescription)
        }
    }

    private func handleImport(_ result: Result<URL, Error>) {
        switch result {
        case .failure(let error):
            activeAlert = .transfer(title: "导入失败", message: error.localizedDescription)

        case .success(let url):
            // 文件来自「文件」App，需要显式申请安全作用域访问
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            do {
                let data = try Data(contentsOf: url)
                let summary = try store.importBackup(data)
                activeAlert = .transfer(title: "导入完成", message: Self.summaryText(summary))
            } catch {
                activeAlert = .transfer(title: "导入失败", message: error.localizedDescription)
            }
        }
    }

    private static func summaryText(_ summary: ImportSummary) -> String {
        guard summary.addedCount > 0 else {
            return summary.skippedCount > 0
                ? "没有新增作品，\(summary.skippedCount) 部作品已存在。"
                : "备份文件里没有作品。"
        }
        var text = "新增 \(summary.addedCount) 部作品"
        if summary.skippedCount > 0 {
            text += "，跳过 \(summary.skippedCount) 部已存在的作品"
        }
        return text + "。"
    }

    private static func backupFileName() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return "ReelTrack-Backup-\(formatter.string(from: Date()))"
    }
}
