import SwiftUI

/// 搜索（design-spec §3.14）。由首页 fullScreenCover 打开，不使用系统导航标题。
struct SearchView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var query = ""
    /// 搜索页自己的导航栈：进详情用 push，返回时关键词与结果保留（§3.14）。
    @State private var path: [Route] = []
    @FocusState private var isFocused: Bool

    private var animeResults: [Series] {
        store.series.filter { $0.kind == .anime && $0.title.contains(query) }
    }

    private var tvResults: [Series] {
        store.series.filter { $0.kind == .tv && $0.title.contains(query) }
    }

    private var movieResults: [Movie] {
        store.movies.filter { $0.title.contains(query) }
    }

    private var hasResults: Bool {
        !animeResults.isEmpty || !tvResults.isEmpty || !movieResults.isEmpty
    }

    var body: some View {
        NavigationStack(path: $path) {
            VStack(spacing: 0) {
                searchBar
                    .padding(.horizontal, RTMetrics.screenMargin)
                    .padding(.top, 6)
                    .padding(.bottom, 10)
                    .background(RTColor.navBg.ignoresSafeArea(edges: .top))

                content
            }
            .background(RTColor.bgGrouped.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .series(let id):
                    SeriesDetailView(seriesID: id)
                case .movie(let id):
                    MovieDetailView(movieID: id)
                }
            }
            .task {
                try? await Task.sleep(nanoseconds: 300_000_000)
                isFocused = true
            }
        }
    }

    // MARK: - 搜索栏（§2.20）

    private var searchBar: some View {
        HStack(spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 16))
                    .foregroundStyle(RTColor.label2)

                TextField("", text: $query, prompt: Text("搜索作品").foregroundStyle(RTColor.label2))
                    .font(RTFont.row)
                    .foregroundStyle(RTColor.label)
                    .focused($isFocused)
                    .submitLabel(.search)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)

                if !query.isEmpty {
                    Button {
                        query = ""
                        isFocused = true
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 15))
                            .foregroundStyle(RTColor.label2)
                            .padding(8)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .padding(-8)
                }
            }
            .padding(.horizontal, 8)
            .frame(height: 36)
            .background(RTColor.fill3, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            Button("取消") {
                query = ""
                dismiss()
            }
            .font(RTFont.action)
            .foregroundStyle(RTColor.blueText)
            .padding(.vertical, 8)
            .contentShape(Rectangle())
        }
    }

    // MARK: - 内容区

    @ViewBuilder
    private var content: some View {
        if query.isEmpty {
            VStack(spacing: 0) {
                Text("输入作品名称，搜索动漫、美剧与电影。")
                    .font(RTFont.emptyBody)
                    .foregroundStyle(RTColor.label2)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 44)
                    .padding(.horizontal, 34)
                Spacer(minLength: 0)
            }
        } else if !hasResults {
            ScrollView {
                RTEmptyState(
                    systemImage: "magnifyingglass",
                    title: "没有找到相关作品",
                    message: "换个关键词，或直接添加这部作品。"
                )
            }
            .scrollDismissesKeyboard(.immediately)
        } else {
            ScrollView {
                VStack(spacing: 0) {
                    if !animeResults.isEmpty {
                        seriesGroup("动漫", animeResults, topPadding: RTMetrics.firstSectionGap)
                    }
                    if !tvResults.isEmpty {
                        seriesGroup(
                            "美剧",
                            tvResults,
                            topPadding: animeResults.isEmpty ? RTMetrics.firstSectionGap : RTMetrics.sectionGap
                        )
                    }
                    if !movieResults.isEmpty {
                        let isFirst = animeResults.isEmpty && tvResults.isEmpty
                        movieGroup(
                            "电影",
                            movieResults,
                            topPadding: isFirst ? RTMetrics.firstSectionGap : RTMetrics.sectionGap
                        )
                    }
                }
                .padding(.bottom, 22)
            }
            .scrollDismissesKeyboard(.immediately)
        }
    }

    // MARK: - 结果分组

    private func seriesGroup(_ name: String, _ items: [Series], topPadding: CGFloat) -> some View {
        RTSection("\(name) · \(items.count)", topPadding: topPadding) {
            RTCard {
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    SearchResultRow(
                        title: item.title,
                        subtitle: "\(item.year) · \(item.total) 集",
                        showsDivider: index > 0
                    ) {
                        path.append(.series(item.id))
                    }
                }
            }
        }
    }

    private func movieGroup(_ name: String, _ items: [Movie], topPadding: CGFloat) -> some View {
        RTSection("\(name) · \(items.count)", topPadding: topPadding) {
            RTCard {
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    SearchResultRow(
                        title: item.title,
                        subtitle: "\(item.year) · \(item.runtime) 分钟",
                        showsDivider: index > 0
                    ) {
                        path.append(.movie(item.id))
                    }
                }
            }
        }
    }
}

// MARK: - 结果行（标题 17/500 + 副标 15 + chevron）

private struct SearchResultRow: View {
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
                        .monospacedDigit()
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
