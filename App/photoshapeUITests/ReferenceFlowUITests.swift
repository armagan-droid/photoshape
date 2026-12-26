import XCTest

/// Spec 05 step 1 in the simulator: start from an example photo, the camera follows it.
/// The system photo picker cannot be driven reliably, so tests add a bundled sample with `-UITestReference`.
@MainActor
final class ReferenceFlowUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    private func launch(_ arguments: [String], language: String = "en") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(\(language))", "-AppleLocale", language == "tr" ? "tr_TR" : "en_US"] + arguments
        // The simulator may borrow the Mac's language model; tests stay the same with or without it (SC-020).
        if !arguments.contains("-UITestSummary") { app.launchArguments += ["-DisableExampleSummary", "YES"] }
        app.launch()
        return app
    }

    /// Every pick opens the example card (spec 05 Hikâye 7.1); start shooting closes it.
    private func closeCard(_ app: XCUIApplication) {
        XCTAssertTrue(app.buttons["card.start"].waitForExistence(timeout: 10), "card opens after picking an example")
        app.buttons["card.start"].tap()
        XCTAssertTrue(app.buttons["card.start"].waitForNonExistence(timeout: 5))
    }

    /// "Ayrıntılar" may sit under the fixed buttons at the card's first size: grow the card, then open it.
    private func openDetails(_ app: XCUIApplication) {
        app.swipeUp()
        let details = app.buttons["card.details"]
        if !details.isHittable { app.swipeUp() }
        details.tap()
        // A tap while the card is still growing can miss; try once more only when nothing opened.
        if !app.descendants(matching: .any)["settings"].waitForExistence(timeout: 3) { details.tap() }
        app.swipeUp()
    }

    private func previewBrightness(_ app: XCUIApplication) -> Double {
        let image = app.descendants(matching: .any)["preview"].screenshot().image
        guard let cg = image.cgImage else { return 0 }
        let w = 30, h = 40
        var px = [UInt8](repeating: 0, count: w * h * 4)
        let ctx = CGContext(data: &px, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
        var sum = 0.0
        for i in stride(from: 0, to: px.count, by: 4) { sum += Double(px[i]) + Double(px[i + 1]) + Double(px[i + 2]) }
        return sum / Double(w * h * 3)
    }

    func testFirstLaunchAsksForAnExampleAndCanSkip() {
        let app = launch(["-ResetReferences", "YES"], language: "tr")
        XCTAssertTrue(app.staticTexts["Nasıl bir fotoğraf çekmek istiyorsun?"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["pickReference"].exists)
        app.buttons["skipReference"].tap()
        XCTAssertTrue(app.buttons["shutter"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["referenceChip"].label.contains("Örnek seç"))
    }

    func testDarkExampleMakesThePreviewDarkerAndIsRemembered() {
        var app = launch(["-ResetReferences", "YES", "-ReferencePrompt", "NO"])
        XCTAssertTrue(app.buttons["shutter"].waitForExistence(timeout: 10))
        sleep(2)
        let plain = previewBrightness(app)
        app.terminate()

        app = launch(["-UITestReference", "03-moody-table.jpg"])
        XCTAssertTrue(app.buttons["shutter"].waitForExistence(timeout: 10))
        closeCard(app)
        XCTAssertTrue(app.buttons["referenceChip"].label.contains("example"))
        sleep(4) // a few matching rounds
        let matched = previewBrightness(app)
        XCTAssertLessThan(matched, plain - 8, "preview follows the darker example (plain \(plain), matched \(matched))")
        app.terminate()

        // Next launch opens straight into the camera with the same example (Hikâye 0.2), without the card (7.1).
        app = launch([])
        XCTAssertTrue(app.buttons["shutter"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["pickReference"].exists)
        sleep(1)
        XCTAssertFalse(app.buttons["card.start"].exists, "the card does not open at launch")
        XCTAssertTrue(app.buttons["referenceChip"].label.contains("example"))
    }

    /// Icon → card → Örneklerim → pick → card again → shoot without an example (spec 05 Hikâye 0.2, 7.1, 7.2).
    func testExamplesSheetCanSwitchToNoExample() {
        let app = launch(["-ResetReferences", "YES", "-UITestReference", "01-morning-light.jpg"])
        XCTAssertTrue(app.buttons["referenceChip"].waitForExistence(timeout: 10))
        closeCard(app)
        app.buttons["referenceChip"].tap()
        XCTAssertTrue(app.buttons["card.change"].waitForExistence(timeout: 5), "the icon reopens the card")
        app.buttons["card.change"].tap()
        XCTAssertTrue(app.buttons["newReference"].waitForExistence(timeout: 5))
        XCTAssertGreaterThanOrEqual(app.buttons.matching(identifier: "reference.item").count, 1)
        app.buttons.matching(identifier: "reference.item").firstMatch.tap()
        XCTAssertTrue(app.buttons["card.none"].waitForExistence(timeout: 5), "picking from the list opens the card")
        app.buttons["card.none"].tap()
        XCTAssertTrue(app.buttons["shutter"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["referenceChip"].label.contains("Choose"))
    }

    /// Spec 11 SC-006: a telephoto example switches the camera to Close and the card says so; a later manual
    /// choice is left alone and the card then asks for the lens.
    func testCameraFollowsTheExamplesLens() {
        let app = launch(["-ResetReferences", "YES", "-UITestReference", "03-moody-table.jpg",
                          "-UITestReferenceCameraData", "YES", "-UITestReferenceFocal35", "48"], language: "tr")
        XCTAssertTrue(app.staticTexts["Bu fotoğraf nasıl çekilmiş?"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.descendants(matching: .any)["card.line.camera"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)["card.line.camera"].label.contains("Kamera Yakın lense geçti"))
        XCTAssertFalse(lensStep(app).exists)
        closeCard(app)
        XCTAssertTrue(app.buttons["lens.close"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["lens.close"].isSelected, "the camera switched to the example's lens")
        app.buttons["lens.normal"].tap()
        XCTAssertTrue(app.buttons["lens.normal"].isSelected)
        app.buttons["referenceChip"].tap()
        XCTAssertTrue(lensStep(app).waitForExistence(timeout: 5), "the card asks; the camera is left alone")
        closeCard(app)
        XCTAssertTrue(app.buttons["lens.normal"].isSelected)
    }

    private func lensStep(_ app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: "card.step")
            .matching(NSPredicate(format: "label CONTAINS %@", "Yakın lense geç")).firstMatch
    }

    /// The card reads the example in plain sentences, in Turkish too, and hides the camera sentences (Hikâye 7).
    func testCardShowsTheReadingAndSteps() {
        let app = launch(["-ResetReferences", "YES", "-UITestReference", "03-moody-table.jpg"], language: "tr")
        XCTAssertTrue(app.staticTexts["Bu fotoğraf nasıl çekilmiş?"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Böyle çek"].exists)
        // Brightness and color can always be read; lines that cannot be read are absent, not empty.
        XCTAssertTrue(app.descendants(matching: .any)["card.line.tone"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["card.line.color"].exists)
        XCTAssertGreaterThanOrEqual(app.descendants(matching: .any).matching(identifier: "card.step").count, 1)
        XCTAssertLessThanOrEqual(app.descendants(matching: .any).matching(identifier: "card.step").count, 5) // spec 11 FR-002
        XCTAssertFalse(app.descendants(matching: .any)["status"].exists)
        XCTAssertTrue(app.buttons["Çekime başla"].exists)
        // Without a summary the lines are open; the buttons are reachable without scrolling (spec 05 "Yerleşim").
        XCTAssertTrue(app.buttons["card.start"].isHittable)
        XCTAssertTrue(app.buttons["card.change"].isHittable)
        XCTAssertTrue(app.buttons["card.details"].exists)
    }

    /// Spec 05 "Yerleşim" 1–2: the example sits in the preview's corner; Örneklerim is one tap from the shutter row.
    func testExampleCornerAndExamplesButton() {
        let app = launch(["-ResetReferences", "YES", "-UITestReference", "01-morning-light.jpg"])
        closeCard(app)
        let corner = app.buttons["referenceChip"], preview = app.descendants(matching: .any)["preview"]
        XCTAssertTrue(corner.waitForExistence(timeout: 5))
        XCTAssertTrue(preview.frame.contains(CGPoint(x: corner.frame.midX, y: corner.frame.midY)), "inside the preview")
        XCTAssertLessThan(corner.frame.midX, preview.frame.midX)
        XCTAssertLessThan(corner.frame.midY, preview.frame.midY)
        app.buttons["referencesButton"].tap()
        XCTAssertTrue(app.buttons["newReference"].waitForExistence(timeout: 5), "Örneklerim in one tap")
        app.buttons["noReference"].tap()
        XCTAssertTrue(app.buttons["referenceChip"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["referenceChip"].label.contains("Choose"))
    }

    /// Spec 07b / spec 05 Hikâye 5: with the paywall on and 3 examples added in the last 7 days, adding a fourth
    /// opens the paywall (prices from StoreKit, lifetime offered, restore); closing it returns, nothing is locked.
    func testFourthExampleOpensThePaywall() {
        let app = launch(["-ResetReferences", "YES", "-ReferencePrompt", "NO", "-Paywall", "YES", "-UITestQuotaUsed", "3"])
        let chip = app.buttons["referenceChip"]
        XCTAssertTrue(chip.waitForExistence(timeout: 10))
        chip.tap()
        let add = app.buttons["newReference"]
        XCTAssertTrue(add.waitForExistence(timeout: 5))
        add.tap()
        XCTAssertTrue(app.buttons["paywall.restore"].waitForExistence(timeout: 5), "the paywall opened")
        XCTAssertTrue(app.descendants(matching: .any)["paywall.noSubscription"].exists)
        XCTAssertTrue(app.buttons["paywall.restore"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["paywall.nextSlot"].exists)
        // Prices come from StoreKit. Xcode applies the scheme's StoreKit configuration; command-line runs may not,
        // and then the paywall waits or offers to try again — it never shows made-up prices.
        let lifetime = app.buttons["paywall.product.lifetime"]
        if lifetime.waitForExistence(timeout: 8) {
            XCTAssertTrue(lifetime.label.contains("39.99"), lifetime.label)
            XCTAssertTrue(app.buttons["paywall.product.yearly"].exists)
        } else {
            XCTAssertTrue(app.buttons["Try again"].exists || app.activityIndicators.count > 0, "loading or retry, no fake price")
        }
        app.buttons["paywall.close"].tap()
        XCTAssertTrue(app.buttons["noReference"].waitForExistence(timeout: 5), "back to Örneklerim")
    }

    /// With room left in the quota, adding works and counts (no paywall).
    func testExampleWithinTheQuotaIsAdded() {
        let app = launch(["-ResetReferences", "YES", "-Paywall", "YES", "-ResetQuota", "YES", "-UITestReference", "02-coffee-break.jpg"])
        XCTAssertTrue(app.buttons["card.start"].waitForExistence(timeout: 10), "the example was added and its card opened")
        XCTAssertFalse(app.descendants(matching: .any)["paywall"].exists)
    }

    /// Hikâye 9: a summary that passes the check is shown at the top, marked as written with Apple Intelligence;
    /// one that fails it (digits) is not shown, and the card is otherwise unchanged.
    func testCardShowsACheckedSummaryOnly() {
        var app = launch(["-ResetReferences", "YES", "-UITestReference", "03-moody-table.jpg",
                          "-UITestSummary", "Bu fotoğrafta sahne sade ve konu açıkça görülüyor."], language: "tr")
        let summary = app.descendants(matching: .any)["card.summary.text"]
        XCTAssertTrue(summary.waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Kısaca"].exists)
        XCTAssertTrue(app.staticTexts["Apple Intelligence ile yazıldı"].exists)
        // The summary tells the lines, so they wait under "Ayrıntılar" (spec 05 "Yerleşim" 5).
        XCTAssertFalse(app.descendants(matching: .any)["card.line.tone"].exists)
        app.swipeUp() // the card's large size: "Ayrıntılar" is above the fixed buttons
        app.buttons["card.details"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["card.line.tone"].waitForExistence(timeout: 3))
        app.terminate()

        app = launch(["-ResetReferences", "YES", "-UITestReference", "03-moody-table.jpg",
                      "-UITestSummary", "Bu fotoğraf ISO 64 ile çekilmiş."], language: "tr")
        XCTAssertTrue(app.buttons["card.start"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.descendants(matching: .any)["card.line.tone"].exists)
        XCTAssertFalse(app.descendants(matching: .any)["card.summary"].waitForExistence(timeout: 3))
    }

    /// Hikâye 8: a photo with camera data shows its shutter speed and ISO; one without shows only the estimates.
    func testCardShowsTheExampleSettings() {
        var app = launch(["-ResetReferences", "YES", "-UITestReference", "02-coffee-break.jpg", "-UITestReferenceCameraData", "YES"], language: "tr")
        XCTAssertTrue(app.buttons["card.start"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.descendants(matching: .any)["settings"].exists, "details start closed")
        openDetails(app)
        let shutter = app.descendants(matching: .any)["settings.shutter"]
        XCTAssertTrue(shutter.waitForExistence(timeout: 5))
        XCTAssertTrue(shutter.label.contains("1/125 sn"), shutter.label)
        XCTAssertTrue(app.descendants(matching: .any)["settings.iso"].label.contains("ISO 64"))
        XCTAssertTrue(app.descendants(matching: .any)["settings.brightness"].label.contains("EV"))
        XCTAssertFalse(app.descendants(matching: .any)["settings.noCameraData"].exists)
        app.terminate()

        app = launch(["-ResetReferences", "YES", "-UITestReference", "02-coffee-break.jpg"], language: "tr")
        XCTAssertTrue(app.buttons["card.start"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.descendants(matching: .any)["settings"].exists, "details start closed")
        openDetails(app)
        XCTAssertTrue(app.descendants(matching: .any)["settings.noCameraData"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.descendants(matching: .any)["settings.shutter"].exists, "no made-up shutter speed")
        XCTAssertTrue(app.descendants(matching: .any)["settings.brightness"].exists)
    }

    func testCaptureWithAnExample() {
        let app = launch(["-ResetReferences", "YES", "-UITestReference", "02-coffee-break.jpg"])
        XCTAssertTrue(app.buttons["shutter"].waitForExistence(timeout: 10))
        closeCard(app)
        XCTAssertTrue(app.descendants(matching: .any)["ghost"].waitForExistence(timeout: 5), "example outline over the live view")
        sleep(2)
        app.buttons["shutter"].tap()
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        if springboard.alerts.firstMatch.waitForExistence(timeout: 2) {
            springboard.alerts.firstMatch.buttons.element(boundBy: springboard.alerts.firstMatch.buttons.count - 1).tap()
        }
        XCTAssertTrue(app.buttons["lastPhoto"].waitForExistence(timeout: 10))
        app.buttons["lastPhoto"].tap()
        XCTAssertTrue(app.images["reviewImage"].waitForExistence(timeout: 5))
    }
}
