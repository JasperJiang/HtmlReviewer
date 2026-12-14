import XCTest

final class ReaderTests: XCTestCase {
    @MainActor
    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    @MainActor
    func testReader() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        XCUIDevice.shared.orientation = .portrait
        app.launchEnvironment["REVIEW_SAMPLE"] = "Sample.html"
        app.launch()
        let expand = app.buttons["全屏"]
        let collapse = app.buttons["退出全屏"]
        let filter = app.webViews.buttons["查看秋季"]
        XCTAssertTrue(filter.waitForExistence(timeout: 20), app.debugDescription)
        XCTAssertTrue(app.buttons["刷新"].wait(for: \.isEnabled, toEqual: true, timeout: 15))
        XCTAssertTrue(filter.wait(for: \.isHittable, toEqual: true, timeout: 10))
        capture("Preview")
        filter.tap()
        let selected = app.webViews.buttons["已选秋季"]
        XCTAssertTrue(selected.waitForExistence(timeout: 10), app.debugDescription)
        print("PREVIEW SIZE", app.frame)
        let center = expand.frame
        expand.tap()
        XCTAssertTrue(collapse.waitForExistence(timeout: 5))
        XCTAssertEqual(collapse.frame.midX, center.midX, accuracy: 2)
        XCTAssertEqual(collapse.frame.midY, center.midY, accuracy: 2)
        XCTAssertTrue(selected.exists)
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        XCTAssertTrue(collapse.wait(for: \.isHittable, toEqual: true, timeout: 6), app.debugDescription)
        capture("Landscape")
        collapse.tap()
        XCTAssertTrue(expand.waitForExistence(timeout: 5))
        XCTAssertTrue(selected.exists)
        XCUIDevice.shared.orientation = .portrait
        XCTAssertTrue(app.buttons["刷新"].wait(for: \.isHittable, toEqual: true, timeout: 6))
        app.buttons["刷新"].tap()
        XCTAssertTrue(filter.waitForExistence(timeout: 5))
        app.webViews.links["年度路线"].tap()
        let back = app.buttons["后退"]
        let forward = app.buttons["前进"]
        XCTAssertTrue(back.wait(for: \.isEnabled, toEqual: true, timeout: 5), app.debugDescription)
        back.tap()
        XCTAssertTrue(forward.wait(for: \.isEnabled, toEqual: true, timeout: 5))
        forward.tap()
        back.tap()
        app.buttons["搜索"].tap()
        XCTAssertTrue(app.searchFields.firstMatch.waitForExistence(timeout: 4) || app.textFields.firstMatch.exists, app.debugDescription)
        app.launch()
        XCTAssertTrue(expand.waitForExistence(timeout: 10))
        XCTAssertTrue(filter.waitForExistence(timeout: 15))
        app.buttons["关闭"].tap()
        XCTAssertTrue(app.staticTexts["HTML Reviewer"].waitForExistence(timeout: 5))
        capture("Home")
    }

    @MainActor
    func testShare() {
        let app = XCUIApplication()
        app.launchEnvironment["REVIEW_SAMPLE"] = "Sample.html"
        app.launch()
        let share = app.buttons["分享"]
        XCTAssertTrue(share.waitForExistence(timeout: 15))
        let filter = app.webViews.buttons["查看秋季"]
        XCTAssertTrue(filter.wait(for: \.isHittable, toEqual: true, timeout: 25))
        filter.tap()
        XCTAssertTrue(app.webViews.buttons["已选秋季"].waitForExistence(timeout: 8))
        share.tap()
        XCTAssertTrue(app.otherElements["ActivityListView"].waitForExistence(timeout: 8) || app.sheets.firstMatch.exists, app.debugDescription)
        capture("Share")
        let target = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "HTML Reviewer")).firstMatch
        XCTAssertTrue(target.waitForExistence(timeout: 6), app.debugDescription)
        target.tap()
        XCTAssertTrue(app.webViews.buttons["查看秋季"].waitForExistence(timeout: 15), app.debugDescription)
        XCTAssertTrue(app.webViews.buttons["查看秋季"].firstMatch.wait(for: \.isHittable, toEqual: true, timeout: 10))
        capture("Extension")
    }
}
