import XCTest

/// Spec 09 SC-004: guidance is drawn over the preview, its sentence is for VoiceOver only.
@MainActor
final class MarkGuidanceUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    private func launch(_ arguments: [String], language: String = "en") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(\(language))", "-AppleLocale", language == "tr" ? "tr_TR" : "en_US",
                               "-DisableExampleSummary", "YES"] + arguments
        app.launch()
        return app
    }

    /// Without an example, a phone leaning 5° shows the level mark; its sentence is the VoiceOver label, not on screen.
    func testLevelMarkWithoutAnExample() {
        let app = launch(["-ResetReferences", "YES", "-ReferencePrompt", "NO", "-UITestPhoneRoll", "5"], language: "tr")
        let mark = app.descendants(matching: .any)["guidance"]
        XCTAssertTrue(mark.waitForExistence(timeout: 10))
        XCTAssertEqual(mark.value as? String, "free.level", "drawn as a mark")
        XCTAssertEqual(mark.label, "Telefonu düz tut")
        XCTAssertFalse(app.staticTexts["Telefonu düz tut"].exists, "no sentence on screen")
    }

    /// With an example the free-framing marks are gone; whatever the example's guidance is, it is drawn too.
    func testExampleReplacesFreeFraming() {
        let app = launch(["-ResetReferences", "YES", "-UITestReference", "02-coffee-break.jpg", "-UITestPhoneRoll", "5"])
        XCTAssertTrue(app.buttons["card.start"].waitForExistence(timeout: 10))
        app.buttons["card.start"].tap()
        XCTAssertTrue(app.buttons["shutter"].waitForExistence(timeout: 5))
        let mark = app.descendants(matching: .any)["guidance"]
        if mark.waitForExistence(timeout: 4) {
            let kind = mark.value as? String ?? ""
            XCTAssertFalse(kind.hasPrefix("free."), "free framing is off with an example: \(kind)")
            XCTAssertFalse(kind.isEmpty, "drawn as a mark, not written")
        }
    }
}
