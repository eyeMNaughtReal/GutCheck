import XCTest

/// Run on a dedicated simulator with the default (off) lookup permissions.
/// Exercise the draft only. No journal record is saved or removed.
final class JournalNavigationTests: XCTestCase {
    private let app = XCUIApplication()

    override func setUpWithError() throws {
        continueAfterFailure = false
        app.launch()
        let skip = app.buttons["Skip tour"]
        if skip.waitForExistence(timeout: 3) { skip.tap() }
        let log = app.tabBars.buttons["Log"]
        XCTAssertTrue(log.waitForExistence(timeout: 10))
        log.tap()
    }

    func testSymptomNeedsBothATypeAndARating() {
        app.buttons["Log digestive symptom"].firstMatch.tap()
        let save = app.buttons["Save"].firstMatch
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        let rating = app.buttons["wellness.rating.5"].firstMatch
        XCTAssertFalse(app.buttons["wellness.rating.0"].exists)
        rating.tap()
        XCTAssertFalse(save.isEnabled)
        app.buttons["Bloating"].firstMatch.tap()
        XCTAssertTrue(save.isEnabled)
        XCTAssertTrue(rating.isSelected)
        app.buttons["Cancel"].firstMatch.tap()
    }

    func testBowelFormHasExplicitExit() {
        app.buttons["Log bowel movement"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Bowel movement"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Remind Later"].exists)
        app.buttons["Cancel"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Log digestive symptom"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(app.navigationBars["Bowel movement"].exists)
    }

    func testManualFoodRequiresNameBeforeAddingToDraft() throws {
        app.buttons["Food and drink"].firstMatch.tap()
        app.buttons["mealBuilder.addFood.button"].firstMatch.tap()
        let field = app.descendants(matching: .any)["customFood.name"].firstMatch
        if !field.waitForExistence(timeout: 5) {
            try XCTSkipIf(app.navigationBars["Search Food"].exists, "Requires disabled online lookups")
            XCTFail("Manual entry is missing")
            return
        }
        let add = app.buttons["Add to Meal"].firstMatch
        XCTAssertFalse(add.isEnabled)
        field.tap()
        field.typeText("Test rice")
        app.swipeUp()
        XCTAssertTrue(add.isEnabled)
        add.tap()
        let save = app.buttons["mealBuilder.save.button"].firstMatch
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        XCTAssertTrue(save.isEnabled)
    }

    func testWaterIsAddedToTheDraftOnly() {
        app.buttons["Food and drink"].firstMatch.tap()
        app.buttons["Water"].firstMatch.tap()
        let add = app.buttons["Add water to meal"].firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 5))
        XCTAssertFalse(add.isEnabled)
        let field = app.textFields["water.amount"]
        field.tap()
        field.typeText("250")
        XCTAssertTrue(add.isEnabled)
        add.tap()
        let save = app.buttons["mealBuilder.save.button"].firstMatch
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        XCTAssertTrue(save.isEnabled)
        XCTAssertTrue(app.navigationBars["Food and drink"].exists)
    }

    func testWeeklyReviewOpensFromInsights() {
        app.tabBars.buttons["Insights"].tap()
        let report = app.buttons["Weekly report"].firstMatch
        XCTAssertTrue(report.waitForExistence(timeout: 5))
        report.tap()
        XCTAssertTrue(app.navigationBars["Weekly report"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Last seven days"].exists)
    }
}
