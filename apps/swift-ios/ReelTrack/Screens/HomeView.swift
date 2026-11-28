import SwiftUI

/// 首页（design-spec §3.1）：正在观看 / 即将更新 / 待看 / 观看统计。
struct HomeView: View {
    @Environment(AppStore.self) private var store

    @State private var showSearch = false
    @State private var showAdd = false
    @State private var isPlannedExpanded = false
    @State private var actionTarget: Series?
    @State private var editTarget: Series?

    var body: some View {
        let watchingLimit = 3
        let plannedLimit = 3

        let watchingAll = store.watchingSeries
        let watching = Array(watchingAll.prefix(watchingLimit))
        let updates = store.upcomingUpdates
        let plannedAll = store.plannedSeries.map(PlannedItem.series)
            + store.plannedMovies.map(PlannedItem.movie)
        let planned = isPlannedExpanded ? plannedAll : Array(plannedAll.prefix(plannedLimit))
        let stats = store.stats

        ScrollView {
            VStack(spacing: 0) {
                RTSection("正在观看", topPadding: RTMetrics.firstSectionGap) {
                    RTCard {
                        if watching.isEmpty {
                            RTRow("没有正在观看的作品", showsDivider: false, titleStyle: .empty)
                        } else {
                            ForEach(Array(watching.enumerated()), id: \.element.id) { index, item in
                                RTMediaRow(
                                    title: item.title,
                                    subtitle: item.subtitle,
                                    badge: RTBadge(release: item.release),
                                    progress: item.progress,
                                    showsEllipsis: true,
                                    showsDivider: index > 0,
                                    onTap: { store.openSeries(item.id) },
                                    onMore: { actionTarget = item }
                                )
                            }

                            if watchingAll.count > watchingLimit {
                                RTRow(
                                    "查看全部正在观看",
                                    value: "\(watchingAll.count) 部",
                                    showsChevron: true
                                ) {
                                    store.switchTab(.series)
                                }
                            }
                        }
                    }
                }

                RTSection("即将更新") {
                    RTCard {
                        if updates.isEmpty {
                            RTRow("暂无更新计划", showsDivider: false, titleStyle: .empty)
                        } else {
                            ForEach(Array(updates.enumerated()), id: \.element.id) { index, update in
                                RTUpdateRow(
                                    title: update.series.title,
                                    episode: update.episodeText,
                                    time: update.timeText,
                                    showsDivider: index > 0,
                                    action: { store.openSeries(update.series.id) }
                                )
                            }
                        }
                    }
                }

                RTSection("待看") {
                    RTCard {
                        if plannedAll.isEmpty {
                            RTRow("待看列表为空", showsDivider: false, titleStyle: .empty)
                            plannedToggleRow(count: 0, showsDivider: true)
                        } else {
                            ForEach(Array(planned.enumerated()), id: \.element.id) { index, item in
                                plannedRow(item, showsDivider: index > 0)
                            }
                            plannedToggleRow(count: plannedAll.count, showsDivider: true)
                        }
                    }
                }

                RTSection("观看统计") {
                    RTStatCard([
                        RTStatItem("\(stats.watching)", "正在追"),
                        RTStatItem("\(stats.planned)", "待看"),
                        RTStatItem("\(stats.completed)", "已看完")
                    ])
                }
            }
            .padding(.bottom, 22)
        }
        .rtRootChrome("我的影视")
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                RTToolbarIconButton("magnifyingglass") { showSearch = true }
                RTToolbarIconButton("plus") { showAdd = true }
            }
        }
        .fullScreenCover(isPresented: $showSearch) {
            SearchView()
        }
        .sheet(isPresented: $showAdd) {
            AddEditSheet(mode: .add, presetKind: .anime)
        }
        .sheet(item: $editTarget) { item in
            AddEditSheet(mode: .editSeries(item.id), presetKind: item.kind)
        }
        .seriesActions(target: $actionTarget) { item in
            editTarget = item
        }
        .onChange(of: store.selectedTab) { _, tab in
            if tab != .home {
                isPlannedExpanded = false
            }
        }
    }

    // MARK: - 待看

    @ViewBuilder
    private func plannedRow(_ item: PlannedItem, showsDivider: Bool) -> some View {
        HomePlannedRow(
            title: item.title,
            subtitle: item.subtitle,
            showsDivider: showsDivider
        ) {
            switch item {
            case .series(let series):
                store.openSeries(series.id)
            case .movie(let movie):
                store.openMovie(movie.id)
            }
        }
    }

    @ViewBuilder
    private func plannedToggleRow(count: Int, showsDivider: Bool) -> some View {
        HomeDisclosureRow(
            title: isPlannedExpanded ? "收起" : "查看全部待看",
            value: "\(count) 部",
            systemImage: isPlannedExpanded ? "chevron.down" : "chevron.right",
            showsDivider: showsDivider
        ) {
            withAnimation(.easeOut(duration: 0.2)) {
                isPlannedExpanded.toggle()
            }
        }
    }
}

// MARK: - 待看条目（剧集在前、电影在后）

private enum PlannedItem: Identifiable {
    case series(Series)
    case movie(Movie)

    var id: String {
        switch self {
        case .series(let series): return "series-\(series.id)"
        case .movie(let movie): return "movie-\(movie.id)"
        }
    }

    var title: String {
        switch self {
        case .series(let series): return series.title
        case .movie(let movie): return movie.title
        }
    }

    /// 首页待看行副标题：「动漫 · 24 集」/「电影 · 166 分钟」
    var subtitle: String {
        switch self {
        case .series(let series): return "\(series.kind.displayName) · \(series.total) 集"
        case .movie(let movie): return "\(MediaKind.movie.displayName) · \(movie.runtime) 分钟"
        }
    }
}

// MARK: - 首页待看行（标题 + 副标题 + chevron）

private struct HomePlannedRow: View {
    let title: String
    let subtitle: String
    let showsDivider: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: RTMetrics.rowSpacing) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(RTFont.rowMedium)
                        .foregroundStyle(RTColor.label)
                        .lineLimit(1)
                    Text(subtitle)
                        .font(RTFont.sub)
                        .foregroundStyle(RTColor.label2)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                Image(systemName: "chevron.right")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(RTColor.label3)
            }
            .padding(.horizontal, RTMetrics.screenMargin)
            .padding(.vertical, 11)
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

// MARK: - 展开 / 收起行（chevron 可换方向）

private struct HomeDisclosureRow: View {
    let title: String
    let value: String
    let systemImage: String
    let showsDivider: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: RTMetrics.rowSpacing) {
                Text(title)
                    .font(RTFont.row)
                    .foregroundStyle(RTColor.label)
                    .lineLimit(1)

                Spacer(minLength: 8)

                Text(value)
                    .font(RTFont.row)
                    .foregroundStyle(RTColor.label2)
                    .monospacedDigit()
                    .lineLimit(1)

                Image(systemName: systemImage)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(RTColor.label3)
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
