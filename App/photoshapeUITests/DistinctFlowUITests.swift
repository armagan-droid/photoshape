import XCTest

/// Spec 08: the app's own examples, a picture from the share menu, the match ring and "Örnek ve seninki".
@MainActor
final class DistinctFlowUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    private func launch(_ arguments: [String], language: String = "en") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(\(language))", "-AppleLocale", language == "tr" ? "tr_TR" : "en_US",
                               "-DisableExampleSummary", "YES"] + arguments
        app.launch()
        return app
    }

    private func allowPhotosIfAsked() {
        let alert = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch
        guard alert.waitForExistence(timeout: 2) else { return }
        let allow = alert.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Allow' OR label CONTAINS[c] 'İzin'"))
            .allElementsBoundByIndex.last(where: { !$0.label.localizedCaseInsensitiveContains("Don") && !$0.label.contains("Verme") })
        (allow ?? alert.buttons.element(boundBy: alert.buttons.count - 1)).tap()
    }

    /// Hikâye 2: the first screen offers the app's examples; one tap adds it and opens its card, even with the quota full.
    func testFirstScreenOffersTheAppsExamples() {
        let app = launch(["-ResetReferences", "YES", "-Paywall", "YES", "-UITestQuotaUsed", "3"], language: "tr")
        XCTAssertTrue(app.staticTexts["Ya da bunlarla dene"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.descendants(matching: .any)["referencePrompt"].staticTexts.matching(
            NSPredicate(format: "label CONTAINS 'Paylaş'")).firstMatch.exists, "the share menu is mentioned")
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'sample.'")).count, 12,
                       "the twelve licensed photos are offered")
        app.buttons["sample.01-latte.jpg"].tap()
        XCTAssertTrue(app.buttons["card.start"].waitForExistence(timeout: 10), "the example was added and its card opened")
        XCTAssertFalse(app.buttons["paywall.restore"].exists, "the app's examples do not count in the quota")
    }

    /// Hikâye 2.4: the camera leads back to the first screen; leaving it keeps the example, and picking the same
    /// example again makes no copy.
    func testCameraLeadsBackToTheFirstScreen() {
        let app = launch(["-ResetReferences", "YES"], language: "tr")
        XCTAssertTrue(app.buttons["skipReference"].waitForExistence(timeout: 10))
        app.buttons["skipReference"].tap()
        XCTAssertTrue(app.buttons["homeButton"].waitForExistence(timeout: 5), "without an example")
        app.buttons["homeButton"].tap()

        let latte = app.buttons["sample.01-latte.jpg"]
        XCTAssertTrue(latte.waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons["skipReference"].label, "Örneksiz çek")
        latte.tap()
        XCTAssertTrue(app.buttons["card.start"].waitForExistence(timeout: 10))
        app.buttons["card.start"].tap()
        XCTAssertTrue(app.buttons["card.start"].waitForNonExistence(timeout: 5))

        app.buttons["homeButton"].tap()
        XCTAssertTrue(latte.waitForExistence(timeout: 5), "with an example")
        XCTAssertEqual(app.buttons["skipReference"].label, "Kameraya dön")
        app.buttons["skipReference"].tap()
        XCTAssertTrue(app.buttons["shutter"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["referenceChip"].label.contains("Örneğine göre"), "the example is still there")

        app.buttons["homeButton"].tap()
        XCTAssertTrue(latte.waitForExistence(timeout: 5))
        latte.tap()
        XCTAssertTrue(app.buttons["card.start"].waitForExistence(timeout: 10))
        app.buttons["card.start"].tap()
        XCTAssertTrue(app.buttons["card.start"].waitForNonExistence(timeout: 5))
        app.buttons["referencesButton"].tap()
        XCTAssertTrue(app.buttons["newReference"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons.matching(identifier: "reference.item").count, 1, "no copy")
    }

    /// Hikâye 1: a picture left by the share extension becomes the example when the app opens.
    func testSharedPictureBecomesTheExample() {
        let app = launch(["-ResetReferences", "YES", "-UITestSharedSample", "02-coffee-break.jpg"])
        XCTAssertTrue(app.buttons["card.start"].waitForExistence(timeout: 10), "the shared picture opened its card")
        app.buttons["card.start"].tap()
        XCTAssertTrue(app.buttons["referenceChip"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["referenceChip"].label.contains("example"))
    }

    /// Hikâye 3 and 4: the shutter tells the match; the review shows the example and the photo side by side with notes.
    func testMatchRingAndExampleBesideThePhoto() {
        let app = launch(["-ResetReferences", "YES", "-UITestReference", "02-coffee-break.jpg", "-UITestMatch", "0.91"])
        XCTAssertTrue(app.buttons["card.start"].waitForExistence(timeout: 10))
        app.buttons["card.start"].tap()
        let shutter = app.buttons["shutter"]
        XCTAssertTrue(shutter.waitForExistence(timeout: 5))
        let shows91 = NSPredicate(format: "value CONTAINS '91'")
        expectation(for: shows91, evaluatedWith: shutter)
        waitForExpectations(timeout: 10)
        shutter.tap()
        allowPhotosIfAsked()
        XCTAssertTrue(app.buttons["lastPhoto"].waitForExistence(timeout: 10))
        app.buttons["lastPhoto"].tap()

        XCTAssertTrue(app.descendants(matching: .any)["reviewExample"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)["reviewImage"].exists)
        XCTAssertTrue(app.staticTexts["reviewMatch"].label.contains("91"))
        let notes = app.descendants(matching: .any)["reviewNotes"]
        XCTAssertTrue(notes.exists)
        XCTAssertTrue(notes.label.contains("Angle held"), notes.label)
        XCTAssertTrue(app.buttons["share"].exists, "sharing still offers the photo")
    }

    /// Without an example the review is the photo alone and the shutter has no match.
    func testNoExampleNoComparison() {
        let app = launch(["-ResetReferences", "YES", "-ReferencePrompt", "NO"])
        let shutter = app.buttons["shutter"]
        XCTAssertTrue(shutter.waitForExistence(timeout: 10))
        XCTAssertFalse((shutter.value as? String ?? "").contains("%"))
        shutter.tap()
        allowPhotosIfAsked()
        XCTAssertTrue(app.buttons["lastPhoto"].waitForExistence(timeout: 10))
        app.buttons["lastPhoto"].tap()
        XCTAssertTrue(app.images["reviewImage"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.descendants(matching: .any)["reviewExample"].exists)
    }
}
