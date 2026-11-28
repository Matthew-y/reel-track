import SwiftUI

/// 电影列表（design-spec §3.4 / §3.5 / §3.15）：待看 / 已看。
struct MovieListView: View {
    @Environment(AppStore.self) private var store

    @State private var filter: MovieFilter = .planned

    @State private var activeSheet: MovieSheet?
    @State private var actionTarget: Movie?
    @State private var completeTarget: Movie?
    @State private var deleteTarget: Movie?

    var body: some View {
        let items = store.movies(in: filter)

        ScrollView {
            VStack(spacing: 0) {
                RTSegmented(MovieFilter.segmentOptions, selection: $filter)
                    .rtSegmentedStandalone()

                if items.isEmpty {
                    emptyState
                } else {
                    RTSection("\(filter.displayName) · \(items.count) 部") {
                        RTCard {
                            ForEach(Array(items.enumerated()), id: \.element.id) { index, movie in
                                RTMediaRow(
                                    title: movie.title,
                                    subtitle: movie.subtitle,
                                    rating: movie.rating > 0 ? movie.rating : nil,
                                    showsEllipsis: true,
                                    showsDivider: index > 0,
                                    onTap: { store.openMovie(movie.id) },
                                    onMore: { actionTarget = movie }
                                )
                            }
                        }
                    }
                }
            }
            .padding(.bottom, 22)
        }
        .rtRootChrome("电影")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                RTToolbarIconButton("plus") { activeSheet = .add }
            }
        }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .add:
                AddEditSheet(mode: .add, presetKind: .movie)
            case .edit(let item):
                AddEditSheet(mode: .editMovie(item.id), presetKind: .movie)
            }
        }
        .confirmationDialog(
            "",
            isPresented: Binding(
                get: { actionTarget != nil },
                set: { if !$0 { actionTarget = nil } }
            ),
            titleVisibility: .hidden
        ) {
            if let target = actionTarget {
                Button("编辑信息") { activeSheet = .edit(target) }
                if target.watch == .seen {
                    Button("移回待看") { store.setMovieWatch(id: target.id, watch: .planned) }
                } else {
                    Button("标记为已看") { completeTarget = target }
                }
                Button("删除电影", role: .destructive) { deleteTarget = target }
            }
            Button("取消", role: .cancel) {}
        }
        .alert(
            "标记为已看？",
            isPresented: Binding(
                get: { completeTarget != nil },
                set: { if !$0 { completeTarget = nil } }
            ),
            presenting: completeTarget
        ) { target in
            Button("取消", role: .cancel) {}
            Button("标记已看") { store.setMovieWatch(id: target.id, watch: .seen) }
        } message: { target in
            Text("《\(target.title)》会从待看移到已看，之后可以补上评分。")
        }
        .alert(
            "删除「\(deleteTarget?.title ?? "")」？",
            isPresented: Binding(
                get: { deleteTarget != nil },
                set: { if !$0 { deleteTarget = nil } }
            ),
            presenting: deleteTarget
        ) { target in
            Button("取消", role: .cancel) {}
            Button("删除", role: .destructive) { store.deleteMovie(id: target.id) }
        } message: { _ in
            Text("观看进度与评分会一起删除，此操作无法撤销。")
        }
    }

    // MARK: - 空状态（§3.15）

    @ViewBuilder
    private var emptyState: some View {
        switch filter {
        case .planned:
            RTEmptyState(
                systemImage: "film",
                title: "待看电影是空的",
                message: "把想看的电影加进来，看完后会自动移到已看。",
                actionTitle: "添加电影",
                action: { activeSheet = .add }
            )
        case .seen:
            RTEmptyState(
                systemImage: "film",
                title: "还没有已看电影",
                message: "标记为已看的电影会出现在这里，并可以补上评分。",
                actionTitle: "添加电影",
                action: { activeSheet = .add }
            )
        }
    }
}

// MARK: - 添加 / 编辑 sheet

private enum MovieSheet: Identifiable {
    case add
    case edit(Movie)

    var id: String {
        switch self {
        case .add: return "add"
        case .edit(let item): return "edit-\(item.id)"
        }
    }
}
