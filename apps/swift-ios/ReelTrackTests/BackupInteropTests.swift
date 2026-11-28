import XCTest
@testable import ReelTrack

/// 跨端互读：读 Flutter 版共用的那份 fixture。
///
/// `shared/fixtures/backup-v1.json` 由 `scripts/gen-backup-fixture.sh`
/// 用本工程的 `makeBackupData()` 真实导出，Flutter 侧的
/// `test/cross_interop_test.dart` 读的是同一个文件。
@MainActor
final class BackupInteropTests: XCTestCase {
    private var suiteName = ""
    private var defaults: UserDefaults!

    /// 用 #filePath 反推仓库根：编译期常量，不受测试运行目录影响
    private var fixtureURL: URL {
        URL(fileURLWithPath: #filePath)          // apps/swift-ios/ReelTrackTests/BackupInteropTests.swift
            .deletingLastPathComponent()          // ReelTrackTests
            .deletingLastPathComponent()          // swift-ios
            .deletingLastPathComponent()          // apps
            .deletingLastPathComponent()          // 仓库根
            .appendingPathComponent("shared/fixtures/backup-v1.json")
    }

    override func setUp() {
        super.setUp()
        suiteName = "reeltrack.interop.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        super.tearDown()
    }

    private func loadFixture() throws -> BackupFile {
        let url = fixtureURL
        XCTAssertTrue(
            FileManager.default.fileExists(atPath: url.path),
            "缺少共享 fixture：\(url.path)；先跑 scripts/gen-backup-fixture.sh"
        )
        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(BackupFile.self, from: data)
    }

    private func emptyStore() -> AppStore {
        let store = AppStore(defaults: defaults)
        for item in store.series { store.deleteSeries(id: item.id) }
        for item in store.movies { store.deleteMovie(id: item.id) }
        return store
    }

    // MARK: - 共享文件本身

    func testSharedFixtureDecodesWithFullLibrary() throws {
        let backup = try loadFixture()

        XCTAssertEqual(backup.app, "ReelTrack")
        XCTAssertEqual(backup.version, BackupFile.currentVersion)
        XCTAssertEqual(backup.series.count, 11)
        XCTAssertEqual(backup.movies.count, 7)
    }

    func testSharedFixtureKeepsScheduleFields() throws {
        let backup = try loadFixture()

        let frieren = try XCTUnwrap(backup.series.first { $0.title == "葬送的芙莉莲" })
        XCTAssertEqual(frieren.kind, .anime)
        XCTAssertEqual(frieren.current, 12)
        XCTAssertEqual(frieren.total, 28)
        XCTAssertEqual(frieren.weekday, 5)
        XCTAssertEqual(frieren.airTime, "20:00")

        // 已完结的作品不该带排期
        let jujutsu = try XCTUnwrap(backup.series.first { $0.title == "咒术回战 第二季" })
        XCTAssertEqual(jujutsu.release, .finished)
        XCTAssertNil(jujutsu.weekday)
        XCTAssertNil(jujutsu.airTime)

        let dune = try XCTUnwrap(backup.movies.first { $0.title == "沙丘：第二部" })
        XCTAssertEqual(dune.runtime, 166)
        XCTAssertEqual(dune.watch, .planned)
    }

    // MARK: - 导入行为（空库回灌 + 幂等）

    func testImportSharedFixtureIntoEmptyLibrary() throws {
        let data = try Data(contentsOf: fixtureURL)
        let store = emptyStore()
        XCTAssertEqual(store.series.count, 0)

        let summary = try store.importBackup(data)

        XCTAssertEqual(summary.addedCount, 18)
        XCTAssertEqual(summary.skippedCount, 0)
        XCTAssertEqual(store.series.count, 11)
        XCTAssertEqual(store.movies.count, 7)

        let frieren = try XCTUnwrap(store.series.first { $0.title == "葬送的芙莉莲" })
        XCTAssertEqual(frieren.current, 12)
        XCTAssertEqual(frieren.airTime, "20:00")
        XCTAssertEqual(frieren.weekday, 5)
    }

    func testImportSharedFixtureTwiceIsIdempotent() throws {
        let data = try Data(contentsOf: fixtureURL)
        let store = emptyStore()
        _ = try store.importBackup(data)

        let again = try store.importBackup(data)

        XCTAssertEqual(again.addedCount, 0)
        XCTAssertEqual(again.skippedCount, 18)
        XCTAssertEqual(store.series.count, 11)
        XCTAssertEqual(store.movies.count, 7)
    }
}
