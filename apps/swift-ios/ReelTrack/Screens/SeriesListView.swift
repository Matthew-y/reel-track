import SwiftUI

/// 追剧列表（design-spec §3.2 / §3.3）：动漫 / 美剧 + 更新状态筛选 + 三段分组。
struct SeriesListView: View {
    @Environment(AppStore.self) private var store

    @State private var kind: MediaKind = .anime
    @State private var filter: SeriesFilter = .all
    @State private var isCompletedExpanded = false

    @State private var activeSheet: SeriesSheet?
    @State private var actionTarget: Series?

    private var kindOptions: [RTSegmentedOption<MediaKind>] {
        MediaKind.seriesKinds.map { RTSegmentedOption($0.displayName, $0) }
    }

    var body: some View {
        let matches = store.series(in: kind, filter: filter)
        let watching = matches.filter { $0.watch == .watching }
        let planned = matches.filter { $0.watch == .planned }
        let completed = matches.filter { $0.watch == .completed }

        ScrollView {
            VStack(spacing: 0) {
                RTSegmented(kindOptions, selection: $kind)
                    .rtSegmentedStandalone()

                filterChips

                if matches.isEmpty {
                    RTEmptyState(
                        systemImage: "tv",
                        title: "没有符合条件的作品",
                        message: "换一个更新状态筛选，或添加新的\(kind.displayName)作品。",
                        actionTitle: "添加作品",
                        action: { activeSheet = .add }
                    )
                } else {
                    if !watching.isEmpty {
                        mediaSection(title: "正在观看 · \(watching.count)", items: watching)
                    }
                    if !planned.isEmpty {
                        mediaSection(title: "待看 · \(planned.count)", items: planned)
                    }
                    if !completed.isEmpty {
                        completedSection(items: completed)
                    }
                }
            }
            .padding(.bottom, 22)
        }
        .rtRootChrome("追剧")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                RTToolbarIconButton("plus") { activeSheet = .add }
            }
        }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .add:
                AddEditSheet(mode: .add, presetKind: kind)
            case .edit(let item):
                AddEditSheet(mode: .editSeries(item.id), presetKind: item.kind)
            }
        }
        .seriesActions(target: $actionTarget) { item in
            activeSheet = .edit(item)
        }
        .onChange(of: kind) { _, _ in
            isCompletedExpanded = false
        }
        .onChange(of: filter) { _, _ in
            isCompletedExpanded = false
        }
    }

    // MARK: - 筛选 chip

    private var filterChips: some View {
        HStack(spacing: 8) {
            ForEach(SeriesFilter.allCases) { item in
                RTChip(item.displayName, isSelected: filter == item) {
                    filter = item
                }
            }
        }
        .padding(.horizontal, RTMetrics.screenMargin)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - 分组

    @ViewBuilder
    private func mediaSection(title: String, items: [Series]) -> some View {
        RTSection(title) {
            RTCard {
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    seriesRow(item, showsDivider: index > 0)
                }
            }
        }
    }

    @ViewBuilder
    private func completedSection(items: [Series]) -> some View {
        RTSection {
            RTCard {
                SeriesDisclosureRow(
                    title: SeriesWatch.completed.displayName,
                    value: "\(items.count) 部",
                    systemImage: isCompletedExpanded ? "chevron.down" : "chevron.right",
                    showsDivider: false
                ) {
                    withAnimation(.easeOut(duration: 0.2)) {
                        isCompletedExpanded.toggle()
                    }
                }

                if isCompletedExpanded {
                    ForEach(Array(items.enumerated()), id: \.element.id) { _, item in
                        seriesRow(item, showsDivider: true)
                    }
                }
            }
        }
    }

    // MARK: - 媒体行

    @ViewBuilder
    private func seriesRow(_ item: Series, showsDivider: Bool) -> some View {
        RTMediaRow(
            title: item.title,
            subtitle: item.subtitle,
            badge: RTBadge(release: item.release),
            progress: item.watch == .planned ? nil : item.progress,
            updateText: item.watch == .watching ? item.updateBadgeText() : nil,
            showsEllipsis: true,
            showsDivider: showsDivider,
            onTap: { store.openSeries(item.id) },
            onMore: { actionTarget = item }
        )
    }
}

// MARK: - 添加 / 编辑 sheet

private enum SeriesSheet: Identifiable {
    case add
    case edit(Series)

    var id: String {
        switch self {
        case .add: return "add"
        case .edit(let item): return "edit-\(item.id)"
        }
    }
}

// MARK: - 已看完折叠行（chevron 可换方向）

private struct SeriesDisclosureRow: View {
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
