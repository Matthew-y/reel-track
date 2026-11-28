import SwiftUI

/// 电影详情（design-spec §3.9，14 个元素）
struct MovieDetailView: View {
    let movieID: String

    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var showActions = false
    @State private var showEdit = false
    @State private var showMarkAlert = false
    @State private var showDeleteAlert = false

    init(movieID: String) {
        self.movieID = movieID
    }

    private var movie: Movie? { store.movie(id: movieID) }

    var body: some View {
        Group {
            if let movie {
                content(movie)
            } else {
                ScrollView {
                    RTEmptyState(
                        systemImage: "film",
                        title: "电影不存在",
                        message: "它可能已经被删除了。"
                    )
                    .padding(.bottom, 38)
                }
            }
        }
        .rtDetailChrome(movie?.title ?? "电影详情", back: "电影")
        .toolbar {
            if movie != nil {
                ToolbarItem(placement: .topBarTrailing) {
                    RTToolbarIconButton("ellipsis") { showActions = true }
                }
            }
        }
        .sheet(isPresented: $showEdit) {
            AddEditSheet(mode: .editMovie(movieID), presetKind: .movie)
        }
        .confirmationDialog("", isPresented: $showActions, titleVisibility: .hidden) {
            Button("编辑信息") { showEdit = true }
            if movie?.watch == .seen {
                Button("移回待看") { store.setMovieWatch(id: movieID, watch: .planned) }
            } else {
                Button("标记为已看") { showMarkAlert = true }
            }
            Button("删除电影", role: .destructive) { showDeleteAlert = true }
            Button("取消", role: .cancel) {}
        }
    }

    // MARK: - 内容

    private func content(_ movie: Movie) -> some View {
        ScrollView {
            VStack(spacing: 0) {
                // 基本信息
                RTSection("基本信息", topPadding: RTMetrics.firstSectionGap) {
                    RTCard {
                        RTRow("类型", value: "电影", showsDivider: false)
                        RTRow("上映年份", value: "\(movie.year)")
                        RTRow("片长", value: "\(movie.runtime) 分钟")
                    }
                }

                // 个人评分
                RTSection("个人评分") {
                    RTCard {
                        HStack(spacing: RTMetrics.rowSpacing) {
                            RTStarInput(
                                rating: Binding(
                                    get: { store.movie(id: movieID)?.rating ?? movie.rating },
                                    set: { store.setMovieRating(id: movieID, rating: $0) }
                                ),
                                size: 22
                            )

                            Spacer(minLength: 8)

                            Text(movie.ratingWithUnit)
                                .font(RTFont.row)
                                .foregroundStyle(RTColor.label2)
                                .monospacedDigit()
                                .lineLimit(1)
                        }
                        .padding(.horizontal, RTMetrics.screenMargin)
                        .padding(.vertical, 12)
                    }
                }

                // 观看状态
                RTSection("观看状态") {
                    RTCard {
                        RTRow("状态", badge: RTBadge(movieWatch: movie.watch), showsDivider: false)
                    }
                }

                // 操作行
                RTSection(nil) {
                    RTCard {
                        if movie.watch == .seen {
                            RTActionRow("移回待看", showsDivider: false) {
                                store.setMovieWatch(id: movieID, watch: .planned)
                            }
                        } else {
                            RTActionRow("标记为已看", showsDivider: false) {
                                showMarkAlert = true
                            }
                        }
                    }
                    .alert("标记为已看？", isPresented: $showMarkAlert) {
                        Button("取消", role: .cancel) {}
                        Button("标记已看") { store.setMovieWatch(id: movieID, watch: .seen) }
                    } message: {
                        Text("《\(movie.title)》会从待看移到已看，之后可以补上评分。")
                    }
                }

                // 危险行
                RTSection(nil) {
                    RTCard {
                        RTDangerRow("删除电影", showsDivider: false) {
                            showDeleteAlert = true
                        }
                    }
                    .alert("删除「\(movie.title)」？", isPresented: $showDeleteAlert) {
                        Button("取消", role: .cancel) {}
                        Button("删除", role: .destructive) {
                            store.deleteMovie(id: movieID)
                            dismiss()
                        }
                    } message: {
                        Text("观看进度与评分会一起删除，此操作无法撤销。")
                    }
                }
            }
            .padding(.bottom, 38)
        }
    }
}
