import XCTest

final class ElasticMotionShowcaseUITests: XCTestCase {
    @MainActor
    func testAllElasticAndLiquidAnimations() {
        let app = XCUIApplication()
        app.launch()

        // 1. Home + Elastic Segmented Bar (Pattern 6)
        let tabMedia = app.buttons["seg_tab_3"]
        XCTAssertTrue(tabMedia.waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 0.6)
        tabMedia.tap()
        Thread.sleep(forTimeInterval: 0.6)
        app.buttons["seg_tab_0"].tap()
        Thread.sleep(forTimeInterval: 0.5)

        // 2. Open Elastic Arch Sheet (Pattern 1)
        app.buttons["dock_add_btn"].tap()
        let demoFill = app.buttons["demo_fill_btn"]
        XCTAssertTrue(demoFill.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 0.7)

        // 3. Trigger Realtime Text Detection -> Particle Flight -> Pill (Pattern 2 & 3)
        demoFill.tap()
        let reminderPill = app.buttons["reminder_pill_btn"]
        XCTAssertTrue(reminderPill.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1.6) // wait for 550ms debounce + 700ms animation

        // 4. Liquid Cancel Open & Close in iOS 26 Glass mode (Pattern 4A)
        let closeBtn = app.buttons["liquid_close_btn"]
        XCTAssertTrue(closeBtn.waitForExistence(timeout: 2))
        let collapsedFrame = closeBtn.frame
        closeBtn.tap()
        Thread.sleep(forTimeInterval: 0.9)
        let discardBtn = app.buttons["liquid_discard_btn"]
        let saveBtn = app.buttons["liquid_save_btn"]
        XCTAssertTrue(discardBtn.exists)
        XCTAssertTrue(saveBtn.exists)
        // Guard against GlassEffectContainer swallowing child button accessibility bounds
        XCTAssertLessThan(abs(closeBtn.frame.width - collapsedFrame.width), 5.0)
        XCTAssertLessThan(closeBtn.frame.maxX, discardBtn.frame.minX)

        closeBtn.tap()
        Thread.sleep(forTimeInterval: 0.7)

        // 5. Commit memo -> Send Launch + Jelly Toast (Pattern 2 + 9)
        app.buttons["composer_send_btn"].tap()
        Thread.sleep(forTimeInterval: 0.9)

        // 6. Switch to Elastic Lab (Patterns 4B, 5, 7, 8, 9)
        app.buttons["dock_lab"].tap()
        Thread.sleep(forTimeInterval: 0.5)

        // Switch picker to Canvas Metaball
        let canvasSegment = app.buttons["Canvas Metaball"]
        if canvasSegment.waitForExistence(timeout: 2) {
            canvasSegment.tap()
            Thread.sleep(forTimeInterval: 0.3)
        }

        let labClose = app.buttons["liquid_close_btn"]
        XCTAssertTrue(labClose.waitForExistence(timeout: 2))
        labClose.tap()
        Thread.sleep(forTimeInterval: 0.9)
        XCTAssertTrue(app.buttons["liquid_discard_btn"].exists)
        labClose.tap()
        Thread.sleep(forTimeInterval: 0.6)

        // Pattern 6 inside Lab
        let labTab3 = app.buttons["きらきら"]
        if labTab3.waitForExistence(timeout: 2) {
            labTab3.tap()
            Thread.sleep(forTimeInterval: 0.5)
        }

        // Sparkle Pop Toggle (Pattern 8)
        let heartToggle = app.buttons["lab_heart_toggle"]
        XCTAssertTrue(heartToggle.waitForExistence(timeout: 2))
        heartToggle.tap()
        Thread.sleep(forTimeInterval: 0.6)

        // Rubber-band card drag (Pattern 7)
        let rubberCard = app.otherElements["lab_rubber_card"]
        XCTAssertTrue(rubberCard.waitForExistence(timeout: 2))
        let start = rubberCard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let end = rubberCard.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 1.5))
        start.press(forDuration: 0.05, thenDragTo: end)
        Thread.sleep(forTimeInterval: 0.6)

        // Jelly Toast (Pattern 9)
        app.buttons["lab_toast_btn"].tap()
        Thread.sleep(forTimeInterval: 0.8)
    }
}
