import SwiftUI

/// 添加 / 编辑作品 sheet（design-spec §3.10 / §3.11）。
/// 一份代码两种模式：`mode` 决定标题与保存行为，`presetKind` 决定初始类型。
struct AddEditSheet: View {
    let mode: AddEditMode
    let presetKind: MediaKind

    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    // 草稿（切换类型时全部保留）
    @State private var kind: MediaKind
    @State private var title = ""
    @State private var yearText = ""
    @State private var note = ""
    @State private var totalText = ""
    @State private var currentText = ""
    @State private var watch: SeriesWatch = .planned
    @State private var release: ReleaseState = .releasing
    @State private var weekday = 5
    @State private var airTime = "20:00"
    @State private var runtimeText = ""
    @State private var rating: Double = 0
    @State private var showAirTime = false
    @State private var hasLoaded = false

    init(mode: AddEditMode = .add, presetKind: MediaKind = .anime) {
        self.mode = mode
        self.presetKind = presetKind
        _kind = State(initialValue: presetKind)
    }

    // MARK: - 派生

    private var navigationTitle: String { mode.isEditing ? "编辑作品" : "添加作品" }
    private var trailingTitle: String { mode.isEditing ? "保存" : "添加" }

    private var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSave: Bool { !trimmedTitle.isEmpty }

    /// 编辑模式不允许跨「剧集 ↔ 电影」改类型，只能改 动漫 / 美剧。
    private var kindSelection: Binding<MediaKind> {
        Binding(
            get: { kind },
            set: { newValue in
                if mode.isEditing {
                    switch mode {
                    case .editSeries:
                        guard newValue.isSeries else { return }
                    case .editMovie:
                        guard newValue == .movie else { return }
                    case .add:
                        break
                    }
                }
                kind = newValue
            }
        )
    }

    // MARK: - Body

    var body: some View {
        RTSheetScaffold(
            title: navigationTitle,
            trailingTitle: trailingTitle,
            trailingEnabled: canSave,
            onTrailing: { save() }
        ) {
            // #5 类型分段
            RTSegmented(MediaKind.segmentOptions, selection: kindSelection)
                .rtSegmentedStandalone()

            // #6–#9 基本信息
            RTSection("基本信息") {
                RTCard(background: RTColor.sheetCard) {
                    RTFormRow("名称", text: $title, placeholder: "必填", showsDivider: false)
                    RTFormRow("上映年份", text: $yearText, placeholder: "2024", keyboard: .numberPad)
                    RTFormRow("备注", text: $note, placeholder: "可选")
                }
            }

            // #10 名称必填提示
            RTHint("名称是必填项，填写后右上角「\(trailingTitle)」才可用。")

            if kind.isSeries {
                seriesFields
                trailingHint("更新状态选择「已完结」后，不需要再设置更新时间。")
            } else {
                movieFields
                trailingHint("电影没有集数与更新信息，不记录观看进度。")
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(RTMetrics.sheetCornerRadius)
        .onAppear(perform: loadIfNeeded)
    }

    // MARK: - 剧集字段（#11–#21）

    private var seriesFields: some View {
        VStack(spacing: 0) {
            RTSection("剧集信息") {
                RTCard(background: RTColor.sheetCard) {
                    RTFormRow("总集数", text: $totalText, placeholder: "24", keyboard: .numberPad, showsDivider: false)
                    RTFormRow("当前观看集数", text: $currentText, placeholder: "0", keyboard: .numberPad)

                    fieldLabel("观看状态")
                    RTSegmented(SeriesWatch.segmentOptions, selection: $watch)
                        .rtSegmentedInCard()
                        .onChange(of: watch) { _, newValue in
                            // 已看完的剧集不会再更新，更新状态同步切换为已完结
                            if newValue == .completed { release = .finished }
                        }

                    fieldLabel("作品更新状态")
                    RTSegmented(ReleaseState.segmentOptions, selection: $release)
                        .rtSegmentedInCard()
                }
            }

            // #18–#20 更新设置：星期与时间合并成一行，点一次进设置页（refactor-ui.md §4）
            if release == .releasing {
                RTSection("更新设置") {
                    RTCard(background: RTColor.sheetCard) {
                        RTRow(
                            "更新时间",
                            value: "\(RTWeekday.name(weekday)) · \(airTime)",
                            showsChevron: true,
                            showsDivider: false
                        ) {
                            showAirTime = true
                        }
                    }
                    .navigationDestination(isPresented: $showAirTime) {
                        AirTimeView(weekday: weekday, airTime: airTime) { newWeekday, newTime in
                            weekday = newWeekday
                            airTime = newTime
                        }
                    }
                }
            }
        }
    }

    // MARK: - 电影字段（替代 #11–#20）

    private var movieFields: some View {
        RTSection("电影信息") {
            RTCard(background: RTColor.sheetCard) {
                RTFormRow(
                    "片长（分钟）",
                    text: $runtimeText,
                    placeholder: "120",
                    keyboard: .numberPad,
                    showsDivider: false
                )

                HStack(spacing: RTMetrics.rowSpacing) {
                    Text("个人评分")
                        .font(RTFont.row)
                        .foregroundStyle(RTColor.label)
                    Spacer(minLength: 8)
                    RTStarInput(rating: $rating, size: 20)
                }
                .padding(.horizontal, RTMetrics.screenMargin)
                .frame(minHeight: RTMetrics.rowMinHeight)
                .overlay(alignment: .top) {
                    RTHairline().padding(.leading, RTMetrics.screenMargin)
                }
            }
        }
    }

    // MARK: - 小组件

    /// 字段标签：13 pt / label2，margin 14 / 16 / 6
    private func fieldLabel(_ text: String) -> some View {
        Text(text)
            .font(RTFont.footnote)
            .foregroundStyle(RTColor.label2)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, RTMetrics.screenMargin)
            .padding(.top, 14)
            .padding(.bottom, 6)
    }

    /// 末尾提示：12 / 17，上 18
    private func trailingHint(_ text: String) -> some View {
        RTHint(text)
            .padding(.top, 11)
    }

    // MARK: - 预填

    private func loadIfNeeded() {
        guard !hasLoaded else { return }
        hasLoaded = true

        switch mode {
        case .add:
            kind = presetKind

        case .editSeries(let id):
            guard let item = store.series(id: id) else { return }
            kind = item.kind
            title = item.title
            yearText = "\(item.year)"
            note = item.note
            totalText = "\(item.total)"
            currentText = "\(item.current)"
            watch = item.watch
            release = item.release
            weekday = item.weekday ?? 5
            airTime = item.airTime ?? "20:00"

        case .editMovie(let id):
            guard let item = store.movie(id: id) else { return }
            kind = .movie
            title = item.title
            yearText = item.year > 0 ? "\(item.year)" : ""
            runtimeText = item.runtime > 0 ? "\(item.runtime)" : ""
            rating = item.rating
        }
    }

    // MARK: - 保存

    private func save() {
        guard canSave else { return }

        let year = resolvedYear
        let seriesKind = kind.isSeries ? kind : .anime
        let total = max(1, intValue(totalText) ?? 1)
        let current = min(max(intValue(currentText) ?? 0, 0), total)
        // 状态不变式：已看完 → 集数置满；待看 → 归零（与 §3.8 详情分段、addSeries 一致）
        let resolvedCurrent: Int
        switch watch {
        case .completed: resolvedCurrent = total
        case .planned: resolvedCurrent = 0
        case .watching: resolvedCurrent = current
        }
        let runtime = max(0, intValue(runtimeText) ?? 0)
        let scheduleWeekday: Int? = release == .releasing ? weekday : nil
        let scheduleTime: String? = release == .releasing ? airTime : nil

        switch mode {
        case .add:
            if kind == .movie {
                let id = store.addMovie(title: trimmedTitle, year: year, runtime: runtime, rating: rating)
                store.openMovie(id)
            } else {
                let id = store.addSeries(
                    kind: seriesKind,
                    title: trimmedTitle,
                    year: year,
                    total: total,
                    current: resolvedCurrent,
                    watch: watch,
                    release: release,
                    weekday: scheduleWeekday,
                    airTime: scheduleTime,
                    note: note
                )
                store.openSeries(id)
            }
            dismiss()

        case .editSeries(let id):
            let existingKind = store.series(id: id)?.kind ?? seriesKind
            let item = Series(
                id: id,
                kind: kind.isSeries ? kind : existingKind,
                title: trimmedTitle,
                year: year,
                total: total,
                current: resolvedCurrent,
                watch: watch,
                release: release,
                weekday: scheduleWeekday,
                airTime: scheduleTime,
                note: note
            )
            store.updateSeries(item)
            dismiss()

        case .editMovie(let id):
            let existingWatch = store.movie(id: id)?.watch ?? .planned
            let item = Movie(
                id: id,
                title: trimmedTitle,
                year: year,
                runtime: runtime,
                watch: existingWatch,
                rating: rating
            )
            store.updateMovie(item)
            dismiss()
        }
    }

    /// 年份空 / 非法 → 当前年份
    private var resolvedYear: Int {
        intValue(yearText) ?? Calendar.current.component(.year, from: Date())
    }

    private func intValue(_ text: String) -> Int? {
        Int(text.trimmingCharacters(in: .whitespacesAndNewlines))
    }
}
