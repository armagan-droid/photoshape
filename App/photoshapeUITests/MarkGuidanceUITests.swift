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

    /// Spec 10 SC-006: without an example, a person gets a suggested place to stand; its sentence is for VoiceOver.
    func testSuggestedSpotWithoutAnExample() {
        let app = launch(["-ResetReferences", "YES", "-ReferencePrompt", "NO", "-UITestPhoneRoll", "0",
                          "-UITestPeople", "0.3,0.5,0.6"], language: "tr")
        let mark = app.descendants(matching: .any)["guidance"]
        XCTAssertTrue(mark.waitForExistence(timeout: 10))
        XCTAssertEqual(mark.value as? String, "place.spots")
        XCTAssertEqual(mark.label, "Kişi işaretli yere geçsin")
        XCTAssertFalse(app.staticTexts["Kişi işaretli yere geçsin"].exists, "no sentence on screen")
    }

    /// Spec 10 SC-006: the phone held at eye level for a full-length shot is told to go lower.
    func testPhoneHeightWithoutAnExample() {
        // Upright phone: the horizon is the frame's middle, at the person's chest; full length wants the hips.
        let app = launch(["-ResetReferences", "YES", "-ReferencePrompt", "NO", "-UITestPhoneRoll", "0",
                          "-UITestFieldOfView", "60", "-UITestPeople", "0.5,0.75,0.6"])
        let mark = app.descendants(matching: .any)["guidance"]
        XCTAssertTrue(mark.waitForExistence(timeout: 10))
        XCTAssertEqual(mark.value as? String, "place.height")
        XCTAssertEqual(mark.label, "Hold the phone lower")
    }

    /// Spec 10: the example was shot from below the hips, the phone is at the chest: lower, whatever the portrait rules say.
    func testPhoneHeightFromTheExample() {
        let app = launch(["-ResetReferences", "YES", "-UITestReference", "01-morning-light.jpg", "-UITestPhoneRoll", "0",
                          "-UITestFieldOfView", "60", "-UITestExamplePeople", "0.5,0.5,0.6", "-UITestExampleHorizon", "0.7",
                          "-UITestPeople", "0.5,0.6,0.6"], language: "tr")
        XCTAssertTrue(app.buttons["card.start"].waitForExistence(timeout: 10))
        app.buttons["card.start"].tap()
        let mark = app.descendants(matching: .any)["guidance"]
        XCTAssertTrue(mark.waitForExistence(timeout: 10))
        XCTAssertEqual(mark.value as? String, "place.height")
        XCTAssertEqual(mark.label, "Telefonu biraz indir")
    }

    /// Spec 10 SC-006: two people in the example, two spots.
    func testTwoSpotsFromATwoPersonExample() {
        let app = launch(["-ResetReferences", "YES", "-UITestReference", "02-coffee-break.jpg",
                          "-UITestExamplePeople", "0.3,0.5,0.5;0.7,0.5,0.5", "-UITestPeople", "0.5,0.5,0.3"])
        XCTAssertTrue(app.buttons["card.start"].waitForExistence(timeout: 10))
        app.buttons["card.start"].tap()
        let mark = app.descendants(matching: .any)["guidance"]
        XCTAssertTrue(mark.waitForExistence(timeout: 10))
        XCTAssertEqual(mark.value as? String, "place.spots")
        XCTAssertEqual(mark.label, "Someone is missing", "one person for two spots")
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
