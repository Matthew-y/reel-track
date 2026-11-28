import XCTest

/// 我的 → 数据导入与导出：确认入口能打开操作面板，两个动作都在。
/// （系统文件面板本身不在这里断言，避免依赖系统 UI 版本。）
final class DataTransferUITests: XCTestCase {

    override func setUp() {
        continueAfterFailure = false
    }

    func testTransferSheetOffersExportAndImport() {
        let app = XCUIApplication()
        app.launchArguments = ["-rtTab", "3"]   // 我的
        app.launch()

        let entry = app.buttons["数据导入与导出"]
        XCTAssertTrue(entry.waitForExistence(timeout: 20), "「我的」页没有数据导入与导出行")
        entry.tap()

        XCTAssertTrue(
            app.buttons["导出备份"].waitForExistence(timeout: 5),
            "操作面板没有「导出备份」"
        )
        XCTAssertTrue(app.buttons["导入备份"].exists, "操作面板没有「导入备份」")

        app.buttons["取消"].tap()
        XCTAssertFalse(app.buttons["导出备份"].exists, "取消后面板应该关闭")
    }
}
