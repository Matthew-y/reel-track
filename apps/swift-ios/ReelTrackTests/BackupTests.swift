import XCTest
@testable import ReelTrack

@MainActor
final class BackupTests: XCTestCase {
    private var suiteName = ""
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        suiteName = "reeltrack.tests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        super.tearDown()
    }

    private func encode(_ backup: BackupFile) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(backup)
    }

    private func decode(_ data: Data) throws -> BackupFile {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(BackupFile.self, from: data)
    }

    // MARK: - 导出

    func testExportedBackupContainsAllLibraryData() throws {
        let store = AppStore(defaults: defaults)
        let data = try store.makeBackupData()
        let backup = try decode(data)

        XCTAssertEqual(backup.app, "ReelTrack")
        XCTAssertEqual(backup.version, BackupFile.currentVersion)
        XCTAssertEqual(backup.series.count, store.series.count)
        XCTAssertEqual(backup.movies.count, store.movies.count)
        XCTAssertEqual(backup.series.map(\.title), store.series.map(\.title))
    }

    // MARK: - 导入

    func testImportAddsNewItemsAndSkipsExistingOnes() throws {
        let store = AppStore(defaults: defaults)
        let existing = try XCTUnwrap(store.series.first { $0.id == "frieren" })
        let seriesCountBefore = store.series.count
        let movieCountBefore = store.movies.count

        // 同名但进度不同：必须整条跳过，不能覆盖
        var duplicate = existing
        duplicate.current = 0
        duplicate.watch = .planned

        let newSeries = Series(kind: .tv, title: "测试新剧", total: 10, current: 3, watch: .watching)
        let newMovie = Movie(title: "测试电影", year: 2020, runtime: 100, watch: .seen, rating: 4.5)

        let data = try encode(BackupFile(series: [duplicate, newSeries], movies: [newMovie]))
        let summary = try store.importBackup(data)

        XCTAssertEqual(summary.addedSeries, 1)
        XCTAssertEqual(summary.skippedSeries, 1)
        XCTAssertEqual(summary.addedMovies, 1)
        XCTAssertEqual(summary.skippedMovies, 0)

        let kept = try XCTUnwrap(store.series.first { $0.id == "frieren" })
        XCTAssertEqual(kept.current, existing.current, "已存在的作品进度被覆盖了")
        XCTAssertEqual(kept.watch, existing.watch)
        XCTAssertEqual(store.series.count, seriesCountBefore + 1)
        XCTAssertEqual(store.movies.count, movieCountBefore + 1)
        XCTAssertTrue(store.series.contains { $0.title == "测试新剧" })
        XCTAssertTrue(store.movies.contains { $0.title == "测试电影" })
    }

    func testImportIgnoresMatchedTitleCaseAndWhitespace() throws {
        let store = AppStore(defaults: defaults)
        let existing = try XCTUnwrap(store.series.first { $0.id == "frieren" })

        var lookalike = existing
        lookalike.id = "other-id"
        lookalike.title = "  \(existing.title.uppercased())  "

        let summary = try store.importBackup(try encode(BackupFile(series: [lookalike], movies: [])))
        XCTAssertEqual(summary.addedSeries, 0)
        XCTAssertEqual(summary.skippedSeries, 1)
    }

    func testImportingSameFileTwiceIsIdempotent() throws {
        let store = AppStore(defaults: defaults)
        let payload = try store.makeBackupData()

        let first = try store.importBackup(payload)
        XCTAssertEqual(first.addedCount, 0, "导入自己刚导出的备份不应该新增")

        let fresh = AppStore(defaults: defaults)
        let second = try fresh.importBackup(payload)
        XCTAssertEqual(second.addedCount, 0)
    }

    func testImportIntoEmptyLibraryAddsEverything() throws {
        let source = AppStore(defaults: defaults)
        let payload = try source.makeBackupData()

        let otherSuite = "reeltrack.tests.empty.\(UUID().uuidString)"
        let otherDefaults = UserDefaults(suiteName: otherSuite)!
        defer { otherDefaults.removePersistentDomain(forName: otherSuite) }

        let target = AppStore(defaults: otherDefaults)
        target.resetToSeed()
        // 清空：删除全部作品后再导入
        for item in target.series { target.deleteSeries(id: item.id) }
        for item in target.movies { target.deleteMovie(id: item.id) }
        XCTAssertTrue(target.series.isEmpty)

        let summary = try target.importBackup(payload)
        XCTAssertEqual(summary.addedCount, source.series.count + source.movies.count)
        XCTAssertEqual(summary.skippedCount, 0)
    }

    func testImportNormalizesImportedValues() throws {
        let store = AppStore(defaults: defaults)
        var weird = Series(title: "  怪数据  ", total: -3, current: 99, watch: .completed, release: .releasing)
        weird.weekday = 3
        weird.airTime = "21:00"
        var weirdMovie = Movie(title: "怪电影", runtime: -10, rating: 9.7)

        let summary = try store.importBackup(try encode(BackupFile(series: [weird], movies: [weirdMovie])))
        XCTAssertEqual(summary.addedCount, 2)

        let importedSeries = try XCTUnwrap(store.series.first { $0.title == "怪数据" })
        XCTAssertEqual(importedSeries.title, "怪数据", "标题的两侧空白没有清理")
        XCTAssertGreaterThanOrEqual(importedSeries.total, 1)
        XCTAssertLessThanOrEqual(importedSeries.current, importedSeries.total)
        // 已看完的作品不应保留更新排期
        XCTAssertEqual(importedSeries.release, .finished)
        XCTAssertNil(importedSeries.weekday)
        XCTAssertNil(importedSeries.airTime)

        let importedMovie = try XCTUnwrap(store.movies.first { $0.title == "怪电影" })
        XCTAssertEqual(importedMovie.rating, 5.0)
        XCTAssertGreaterThanOrEqual(importedMovie.runtime, 0)
    }

    // MARK: - 异常输入

    func testImportRejectsNonBackupFile() {
        let store = AppStore(defaults: defaults)
        XCTAssertThrowsError(try store.importBackup(Data("not json".utf8)))
        XCTAssertThrowsError(try store.importBackup(Data("{}".utf8)))
    }

    func testImportRejectsEmptyBackup() throws {
        let store = AppStore(defaults: defaults)
        XCTAssertThrowsError(try store.importBackup(try encode(BackupFile(series: [], movies: [])))) { error in
            XCTAssertEqual(error as? BackupError, .empty)
        }
    }

    func testImportRejectsNewerVersion() throws {
        let store = AppStore(defaults: defaults)
        var backup = BackupFile(series: [Series(title: "未来作品")], movies: [])
        backup.version = BackupFile.currentVersion + 1
        XCTAssertThrowsError(try store.importBackup(try encode(backup)))
    }
}
