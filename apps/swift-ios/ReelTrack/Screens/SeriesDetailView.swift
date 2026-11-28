import SwiftUI

/// 剧集详情（design-spec §3.8，19 个元素）
struct SeriesDetailView: View {
    let seriesID: String

    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var showActions = false
    @State private var showEdit = false
    @State private var showProgress = false
    @State private var showCompleteAlert = false
    @State private var showDeleteAlert = false

    init(seriesID: String) {
        self.seriesID = seriesID
    }

    private var series: Series? { store.series(id: seriesID) }

    var body: some View {
        Group {
            if let series {
                content(series)
            } else {
                ScrollView {
                    RTEmptyState(
                        systemImage: "tv",
                        title: "作品不存在",
                        message: "它可能已经被删除了。"
                    )
                    .padding(.bottom, 38)
                }
            }
        }
        .rtDetailChrome(series?.title ?? "剧集详情", back: "追剧")
        .toolbar {
            if series != nil {
                ToolbarItem(placement: .topBarTrailing) {
                    RTToolbarIconButton("ellipsis") { showActions = true }
                }
            }
        }
        .sheet(isPresented: $showProgress) {
            ProgressSheet(seriesID: seriesID)
        }
        .sheet(isPresented: $showEdit) {
            AddEditSheet(mode: .editSeries(seriesID), presetKind: series?.kind ?? .anime)
        }
        .confirmationDialog("", isPresented: $showActions, titleVisibility: .hidden) {
            Button("编辑信息") { showEdit = true }
            if series?.watch == .completed {
                Button("移回正在追") { store.moveSeriesToWatching(id: seriesID) }
            } else {
                Button("标记为已看完") { showCompleteAlert = true }
            }
            Button("删除作品", role: .destructive) { showDeleteAlert = true }
            Button("取消", role: .cancel) {}
        }
    }

    // MARK: - 内容

    private func content(_ series: Series) -> some View {
        ScrollView {
            VStack(spacing: 0) {
                // 基本信息
                RTSection("基本信息", topPadding: RTMetrics.firstSectionGap) {
                    RTCard {
                        RTRow("类型", value: series.kind.displayName, showsDivider: false)
                        RTRow("上映年份", value: "\(series.year)")
                        RTRow("作品更新状态", badge: RTBadge(release: series.release))
                    }
                }

                // 观看状态
                RTSection("观看状态") {
                    RTCard {
                        RTSegmented(SeriesWatch.segmentOptions, selection: watchBinding(for: series))
                            .rtSegmentedInCard()
                    }
                }

                // 观看进度
                RTSection("观看进度") {
                    RTProgressCard(
                        current: Binding(
                            get: { store.series(id: seriesID)?.current ?? series.current },
                            set: { store.setSeriesProgress(id: seriesID, to: $0) }
                        ),
                        total: series.total,
                        summary: series.detailProgressText,
                        onTapCount: { showProgress = true }
                    )
                    .padding(.horizontal, RTMetrics.screenMargin)
                }

                // 更新信息
                RTSection("更新信息") {
                    RTCard {
                        RTRow("更新状态", badge: RTBadge(release: series.release), showsDivider: false)
                        RTRow("总集数", value: "\(series.total) 集")

                        if series.release == .releasing {
                            // 详情页只读：更新时间合并为一行，改排期只能走「更多 → 编辑信息」
                            RTRow(
                                "更新时间",
                                value: "\(RTWeekday.name(series.weekday ?? 5)) · \(series.airTime ?? "20:00")"
                            )

                            RTRow(
                                "下次更新",
                                value: series.nextUpdateText() ?? "未设置",
                                valueStyle: .emphasized
                            )
                        }
                    }
                }

                // 操作行
                RTSection(nil) {
                    RTCard {
                        if series.watch == .completed {
                            RTActionRow("移回正在追", showsDivider: false) {
                                store.moveSeriesToWatching(id: seriesID)
                            }
                        } else {
                            RTActionRow("标记为已看完", showsDivider: false) {
                                showCompleteAlert = true
                            }
                        }
                    }
                    .alert("标记为已看完？", isPresented: $showCompleteAlert) {
                        Button("取消", role: .cancel) {}
                        Button("标记已完成") { store.markSeriesCompleted(id: seriesID) }
                    } message: {
                        Text("《\(series.title)》共 \(series.total) 集，确认后移到已看完，随时可以改回。")
                    }
                }

                // 危险行
                RTSection(nil) {
                    RTCard {
                        RTDangerRow("删除作品", showsDivider: false) {
                            showDeleteAlert = true
                        }
                    }
                    .alert("删除「\(series.title)」？", isPresented: $showDeleteAlert) {
                        Button("取消", role: .cancel) {}
                        Button("删除", role: .destructive) {
                            store.deleteSeries(id: seriesID)
                            dismiss()
                        }
                    } message: {
                        Text("观看进度与评分会一起删除，此操作无法撤销。")
                    }
                }
            }
            .padding(.bottom, 38)
            // 进度加满后的「标记为已看完？」（§8.5，与 Step 弹出的来源共用 store 的全局提示位）
            .alert(
                "标记为已看完？",
                isPresented: Binding(
                    get: { store.pendingCompletionPrompt == seriesID },
                    set: { if !$0 { store.clearCompletionPrompt() } }
                )
            ) {
                Button("取消", role: .cancel) { store.clearCompletionPrompt() }
                Button("标记已完成") { store.markSeriesCompleted(id: seriesID) }
            } message: {
                Text("《\(series.title)》共 \(series.total) 集，确认后移到已看完，随时可以改回。")
            }
        }
    }

    // MARK: - 绑定

    /// 选「已看完」先弹确认 alert，不直接写库。
    private func watchBinding(for series: Series) -> Binding<SeriesWatch> {
        Binding(
            get: { store.series(id: seriesID)?.watch ?? series.watch },
            set: { newValue in
                let current = store.series(id: seriesID)?.watch ?? series.watch
                if newValue == .completed, current != .completed {
                    showCompleteAlert = true
                } else {
                    store.setSeriesWatch(id: seriesID, watch: newValue)
                }
            }
        )
    }
}
