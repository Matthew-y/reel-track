import XCTest

/// 验证分段控件「点段内空白处也能切换」。
///
/// 缺陷复盘（实测 frame）：
/// - 选中段因为画了背景，命中框 = 整段（约 182 × 28）
/// - 未选中段没有背景，命中框只有文字本身（约 26 × 16）
/// 因此点在段内空白处不响应，必须点文字才行。
///
/// 测试用「选中段的右边界」当作两段的分界，往右偏 22 pt 点击：
/// 这个点稳稳落在右侧分段内部，又离它的文字约 58 pt，属于纯空白区。
final class SegmentedTapTests: XCTestCase {

    override func setUp() {
        continueAfterFailure = false
    }

    func testTappingBlankAreaInsideSegmentSwitches() {
        let app = XCUIApplication()
        app.launchArguments = ["-rtTab", "1"]   // 追剧 Tab
        app.launch()

        XCTAssertTrue(
            app.staticTexts["葬送的芙莉莲"].waitForExistence(timeout: 20),
            "追剧页没加载出动漫列表"
        )

        // ── 切到「美剧」：点它段内的空白处 ──
        let anime = app.buttons["动漫"]
        XCTAssertTrue(anime.exists)
        let animeSegment = anime.frame
        let blankInTvSegment = app.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: animeSegment.maxX + 22, dy: animeSegment.midY))
        blankInTvSegment.tap()

        XCTAssertTrue(
            app.staticTexts["最后生还者 第二季"].waitForExistence(timeout: 5),
            "点「美剧」段内的空白处没有切换（命中框仍只有文字）"
        )

        // 选中后它的命中框应当覆盖整段，而不是文字大小
        let tvSegment = app.buttons["美剧"].frame
        XCTAssertGreaterThan(
            tvSegment.width, 100,
            "「美剧」选中后命中框只有 \(tvSegment.width) pt 宽，没有覆盖整段"
        )

        // ── 切回「动漫」：点它段内的空白处 ──
        let blankInAnimeSegment = app.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: tvSegment.minX - 22, dy: tvSegment.midY))
        blankInAnimeSegment.tap()

        XCTAssertTrue(
            app.staticTexts["葬送的芙莉莲"].waitForExistence(timeout: 5),
            "点「动漫」段内的空白处没有切回"
        )
    }
}
