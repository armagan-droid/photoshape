import CoreGraphics
import Foundation
import ImageIO
import LookKit
import Testing
@testable import CompositionKit

/// The app's first-screen examples are real photos (spec 08 Hikâye 2). They are read the way the app reads an
/// example (ReferenceStore.add, without camera data) and checked only for what is plain to see in them.
/// One photo at a time: Vision needs a free concurrency thread while `SubjectDetector` makes others wait.
@Suite("Real example photos (spec 11 on the app's own examples)", .serialized)
struct RealExampleTests {
    static func read(_ name: String) throws -> ExampleReading {
        let catalog = try ExampleCatalog.bundled()
        let url = try #require(catalog.url(for: name))
        let source = try #require(CGImageSourceCreateWithURL(url as CFURL, nil))
        let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
        let profile = ReferenceProfile(sample: try #require(SceneSample(image: image)))
        let detection = SubjectDetector.detectAll(in: image)
        let found = DetailDetector.detect(in: image, subject: detection.main)
        let subject = found.animal ?? detection.main
        let light = LuminanceGrid(image: image).flatMap { LightAnalyzer.readExample($0, subject: subject?.box) }
        return ExampleReading(tone: profile.stats, isMonochrome: profile.isMonochrome, subject: subject, light: light,
                              angle: ShotAngleEstimator.estimate(in: image), people: detection.people,
                              measurements: ExampleMeasurements(stats: profile.stats), details: found.details,
                              aspect: Double(image.width) / Double(image.height))
    }

    static func keys(_ r: ExampleReading) -> Set<String> { Set(r.lines.flatMap(\.phraseKeys)) }

    @Test func coffeeIsACup() throws {
        #expect(Self.keys(try Self.read("01-latte.jpg")).contains("reading.name.cup"))
    }

    @Test func petsAreNamedAndAStudioIsNotTilted() throws {
        #expect(Self.keys(try Self.read("06-cat-by-window.jpg")).contains("reading.name.cat"))
        let dogs = Self.keys(try Self.read("07-three-dogs.jpg"))
        #expect(dogs.contains("reading.name.dog"))
        #expect(!dogs.contains("reading.tilt"), "a studio backdrop has no horizon")
    }

    @Test func personOnTheBeachAtSunset() throws {
        let keys = Self.keys(try Self.read("04-beach-sunset.jpg"))
        #expect(keys.isSuperset(of: ["reading.people.1", "reading.framing.full", "reading.lightType.golden"]), "\(keys.sorted())")
    }

    @Test func peopleFromBehind() throws {
        let walking = Self.keys(try Self.read("08-walking-full-body.jpg"))
        #expect(walking.isSuperset(of: ["reading.people.1", "reading.framing.full", "reading.posture.standing"]))
        #expect(!walking.contains("reading.tilt") && !walking.contains("reading.facing.front"))
        #expect(Self.keys(try Self.read("09-two-friends.jpg")).isSuperset(of: ["reading.people.2", "reading.framing.half"]))
        #expect(Self.keys(try Self.read("10-golden-hour.jpg")).isSuperset(of: ["reading.people.1", "reading.framing.full"]))
        #expect(Self.keys(try Self.read("11-sunset-silhouette.jpg")).isSuperset(of: ["reading.people.1", "reading.light.back"]))
    }

    @Test func aStreetWithParkedCarsIsNotACar() throws {
        #expect(!Self.keys(try Self.read("05-tree-lined-street.jpg")).contains("reading.name.car"))
    }

    @Test func everyExampleGetsACardWithSteps() throws {
        for name in try ExampleCatalog.bundled().names {
            let r = try Self.read(name)
            #expect(!r.lines.isEmpty && !r.steps.isEmpty && r.steps.count <= ExampleReading.maxSteps, "\(name)")
        }
    }
}
