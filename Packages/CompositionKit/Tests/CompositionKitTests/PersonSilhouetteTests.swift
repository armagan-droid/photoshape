import CoreGraphics
import Foundation
import ImageIO
import LookKit
import Testing
import UniformTypeIdentifiers
@testable import CompositionKit

// One photo at a time: Vision needs a free concurrency thread while `SubjectDetector` makes others wait.
@Suite("Person silhouette (spec 04 Taslak, Constitution 2.6.0)", .serialized)
struct PersonSilhouetteTests {
    static let w = 100, h = 100
    /// 255 inside the rectangles, 0 elsewhere.
    static func grid(_ rects: [CGRect]) -> [UInt8] {
        (0..<(w * h)).map { i in rects.contains { $0.contains(CGPoint(x: i % w, y: i / w)) } ? 255 : 0 }
    }
    static func combine(_ person: [CGRect], _ front: [CGRect]?) -> PersonSilhouette.Mask {
        PersonSilhouette.combine(person: grid(person), foreground: front.map(grid), width: w, height: h)
    }
    static let body = CGRect(x: 30, y: 20, width: 30, height: 70)

    @Test func aCupInTheForegroundStaysOut() {
        let m = Self.combine([Self.body], [Self.body, CGRect(x: 75, y: 70, width: 15, height: 20)])
        #expect(m.pixels == Self.grid([Self.body]).map { $0 > 0 })
    }

    @Test func aForegroundWithoutThePersonIsNotUsed() {
        let m = Self.combine([Self.body], [CGRect(x: 70, y: 60, width: 25, height: 30)])
        #expect(m.pixels == Self.grid([Self.body]).map { $0 > 0 })
        #expect(Self.combine([Self.body], nil) == m)
    }

    @Test func backgroundPeopleAreDroppedButAFriendStays() {
        let friend = CGRect(x: 65, y: 30, width: 20, height: 60), far = CGRect(x: 5, y: 5, width: 5, height: 12)
        #expect(Self.combine([Self.body, friend, far], nil).pixels == Self.grid([Self.body, friend]).map { $0 > 0 })
    }

    @Test func pinholesCloseButTheGapUnderAnArmStays() {
        var m = PersonSilhouette.Mask(width: Self.w, height: Self.h, pixels: Self.grid([Self.body]).map { $0 > 0 })
        m.pixels[50 * Self.w + 40] = false
        for y in 40..<50 { for x in 32..<36 { m.pixels[y * Self.w + x] = false } }
        let c = PersonSilhouette.cleaned(m)
        #expect(c.pixels[50 * Self.w + 40])
        #expect(!c.pixels[45 * Self.w + 34])
    }

    @Test func withoutAFaceOnlyOneTallShapeCounts() {
        func ok(_ rects: [CGRect]) -> Bool { PersonSilhouette.looksLikeOnePerson(Self.combine(rects, nil)) }
        #expect(ok([Self.body]))
        #expect(!ok([Self.body, CGRect(x: 70, y: 20, width: 25, height: 70)]), "two arms over a table")
        #expect(!ok([CGRect(x: 30, y: 0, width: 30, height: 70)]), "an arm from the top")
        #expect(!ok([CGRect(x: 10, y: 60, width: 60, height: 40)]), "a low, wide shape")
    }

    /// A ball lit from the upper left; nearer is larger in the depth.
    @Test func reliefIsLitFromTheUpperLeft() throws {
        let n = 100
        func d(_ i: Int) -> Float { let x = Float(i % n - 50) / 45, y = Float(i / n - 50) / 45; return max(0, 1 - x * x - y * y).squareRoot() }
        let depth = (0..<(n * n)).map(d)
        let ball = PersonSilhouette.Mask(width: n, height: n, pixels: depth.map { $0 > 0 })
        let lit = try #require(PersonRelief.lit(depth: depth, mask: ball))
        #expect(lit[30 * n + 30] > lit[70 * n + 70] + 0.3)
        #expect(lit[0] == 0, "nothing outside the person")
        #expect(PersonRelief.lit(depth: [Float](repeating: 0.5, count: n * n), mask: ball) == nil, "flat: the plain fill is used")
    }

    static func read(_ name: String, longSide: Int? = nil) async throws -> PersonSilhouette.Mask? {
        let url = try #require(try ExampleCatalog.bundled().url(for: name))
        let source = try #require(CGImageSourceCreateWithURL(url as CFURL, nil))
        let options = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: longSide ?? 1024] as CFDictionary
        let image = try #require(CGImageSourceCreateThumbnailAtIndex(source, 0, options))
        let detection = SubjectDetector.detectAll(in: image)
        let found = DetailDetector.detect(in: image, subject: detection.main)
        let known = DetailReader.showsPerson(subject: found.animal ?? detection.main, details: found.details)
        let shape = await PersonSilhouette.shape(in: image, personKnown: known)
        let mask = shape?.mask
        if shape != nil { #expect(shape?.relief != nil, "the depth model ships with the package") }
        // Look at the drawings: SILHOUETTE_OUT=<folder> swift test --filter PersonSilhouette
        if let out = ProcessInfo.processInfo.environment["SILHOUETTE_OUT"], let mask,
           let drawing = PersonSilhouette.drawing(mask, relief: shape?.relief, line: CGColor(red: 1, green: 0.706, blue: 0.42, alpha: 1)),
           let ctx = CGContext(data: nil, width: drawing.width, height: drawing.height, bitsPerComponent: 8, bytesPerRow: 0,
                               space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) {
            let all = CGRect(x: 0, y: 0, width: drawing.width, height: drawing.height)
            ctx.draw(image, in: all)
            ctx.setFillColor(CGColor(gray: 0.2, alpha: 0.5)); ctx.fill(all)
            ctx.draw(drawing, in: all)
            let file = URL(fileURLWithPath: out).appendingPathComponent("\(name)-\(longSide ?? 1024).png")
            if let picture = ctx.makeImage(), let d = CGImageDestinationCreateWithURL(file as CFURL, UTType.png.identifier as CFString, 1, nil) {
                CGImageDestinationAddImage(d, picture, nil); CGImageDestinationFinalize(d)
            }
        }
        return mask
    }

    /// One whole shape per person or group: the head is not cut off the body.
    @Test(arguments: ["04-beach-sunset.jpg", "08-walking-full-body.jpg", "09-two-friends.jpg", "10-golden-hour.jpg", "11-sunset-silhouette.jpg", "12-hat-by-window.jpg"])
    func peopleInRealPhotosAreWhole(_ name: String) async throws {
        let mask = try #require(try await Self.read(name))
        #expect(PersonSilhouette.regions(of: true, in: mask).count <= (name.hasPrefix("09") ? 2 : 1))
        #expect(PersonSilhouette.drawing(mask, line: CGColor(red: 1, green: 0.7, blue: 0.3, alpha: 1)) != nil)
        // Examples saved earlier have only the small picture: it must give nearly the same shape.
        let small = try #require(try await Self.read(name, longSide: 300))
        #expect(abs(small.coverage - mask.coverage) < 0.25 * mask.coverage, "\(small.coverage) vs \(mask.coverage)")
    }

    @Test(arguments: ["01-latte.jpg", "02-window-breakfast.jpg", "03-table-from-above.jpg", "05-tree-lined-street.jpg", "06-cat-by-window.jpg", "07-three-dogs.jpg"])
    func noShapeWithoutAPerson(_ name: String) async throws {
        #expect(try await Self.read(name) == nil)
    }

    /// Spec 10: the ground gives the camera height; in this suite because it uses the same model and queue.
    @Test(arguments: [("08-walking-full-body.jpg", 0.44), ("04-beach-sunset.jpg", 0.39), ("01-latte.jpg", nil), ("03-table-from-above.jpg", nil),
                      ("06-cat-by-window.jpg", nil), ("07-three-dogs.jpg", nil), ("12-hat-by-window.jpg", nil)] as [(String, Double?)])
    func theHorizonInRealPhotos(_ name: String, _ seen: Double?) async throws {
        let url = try #require(try ExampleCatalog.bundled().url(for: name))
        let source = try #require(CGImageSourceCreateWithURL(url as CFURL, nil))
        let read = await ExampleHorizon.read(try #require(CGImageSourceCreateImageAtIndex(source, 0, nil)))
        if let seen { #expect(abs(try #require(read) - seen) < 0.08) } else { #expect(read == nil) }
    }
}
