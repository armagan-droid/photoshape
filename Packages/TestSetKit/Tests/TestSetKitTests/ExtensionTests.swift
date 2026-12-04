import Foundation
import Testing
@testable import TestSetKit

/// Spec 00 2026-12-04: pair types (SC-004), the `split` field (açık soru 5) and the screenshot set (açık soru 7).
@Suite("Spec 00 extensions: pair types, split, screenshots")
struct ExtensionTests {
    // MARK: - Pair types (T16, T17)

    @Test func pairsAreCountedByType() throws {
        let fx = try FixtureSet(); defer { fx.remove() }
        try fx.addFrame("E1", ["pair_id": "e"])                                   // exposure only
        try fx.addFrame("E2", ["pair_id": "e", "exposure": "under"])
        try fx.addFrame("C1", ["pair_id": "c"])                                   // composition only
        try fx.addFrame("C2", ["pair_id": "c", "composition": "bad", "composition_issue": "too_far"])
        try fx.addFrame("B1", ["pair_id": "b"])                                   // both
        try fx.addFrame("B2", ["pair_id": "b", "exposure": "over", "composition": "bad", "composition_issue": "tilted"])
        try fx.addFrame("S1", ["pair_id": "s", "exposure": "under"])              // single frame: not a pair

        let set = try TestSet.load(at: fx.root)
        let p = Quota.pairCounts(set.frames)
        #expect(p.exposure == 2 && p.composition == 2 && p.any == 3)
        let report = CoverageReport(set)
        #expect(report.quota("good_bad_pairs")?.actual == 3)
        #expect(report.quota("composition_pairs")?.actual == 2)
        #expect(report.quota("composition_pairs")?.required == 3)
        #expect(report.distribution["pairs"] == ["exposure": 2, "composition": 2])
    }

    // MARK: - split (T18)

    @Test func splitIsOptionalAndChecked() throws {
        let fx = try FixtureSet(); defer { fx.remove() }
        try fx.addFrame("T1", ["split": "train"])
        try fx.addFrame("T2", ["split": "test"])
        try fx.addFrame("T3")                                                     // older files: test
        try fx.addFrame("T4", ["split": "validation"])

        let set = try TestSet.load(at: fx.root)
        #expect(set.allFrames.map(\.id) == ["T1", "T2", "T3"])
        #expect(set.report.issues.contains { $0.field == "split" && $0.file == "T4.json" })
        // Measured frames leave training frames out; they are asked for explicitly.
        #expect(set.frames.map(\.id) == ["T2", "T3"])
        #expect(set.frames(where: { _ in true }).map(\.id) == ["T2", "T3"])
        #expect(set.trainingFrames.map(\.id) == ["T1"])
    }

    @Test func coverageCountsMeasuredFramesOnly() throws {
        let fx = try FixtureSet(); defer { fx.remove() }
        for i in 0..<3 { try fx.addFrame("D\(i)", ["light": ["dim"]]) }
        for i in 0..<4 { try fx.addFrame("X\(i)", ["light": ["dim"], "split": "train"]) }
        let report = CoverageReport(try TestSet.load(at: fx.root))
        #expect(report.frameCount == 3)
        #expect(report.quota("light_dim")?.actual == 3, "training frames do not fill quotas")
        #expect(report.distribution["split"] == ["test": 3, "train": 4])
    }

    // MARK: - Screenshot set (T19)

    static func screenshotLabels(_ id: String, _ overrides: [String: Any?] = [:]) -> [String: Any] {
        var dict: [String: Any] = ["id": id, "app": "instagram", "theme": "dark", "carousel": false,
                                   "photo_region": ["x": 0, "y": 0.2, "w": 1, "h": 0.46]]
        for (k, v) in overrides { if let v { dict[k] = v } else { dict.removeValue(forKey: k) } }
        return dict
    }

    @Test func screenshotsLoadApartFromFrames() throws {
        let fx = try FixtureSet(); defer { fx.remove() }
        try fx.addFrame("F1")
        try fx.addImage("S1.png", subdirectory: "screenshots")
        try fx.addLabels(Self.screenshotLabels("S1"), named: "S1.json", subdirectory: "screenshots")
        try fx.addImage("S2.png", subdirectory: "screenshots")
        try fx.addLabels(Self.screenshotLabels("S2", ["photo_region": ["x": 0.5, "y": 0, "w": 0.8, "h": 0.5]]),
                         named: "S2.json", subdirectory: "screenshots")
        try fx.addImage("S3.png", subdirectory: "screenshots")
        try fx.addImage("S4.png", subdirectory: "screenshots")
        try fx.addLabels(Self.screenshotLabels("S4", ["theme": nil, "camera_angle": "top_down"]), named: "S4.json", subdirectory: "screenshots")

        let set = try TestSet.load(at: fx.root)
        #expect(set.allFrames.map(\.id) == ["F1"])
        #expect(set.report.isValid, "screenshot labels are not checked as frame labels")
        #expect(set.report.unlabeled.isEmpty)

        let shots = try ScreenshotSet.load(testSetRoot: fx.root)
        #expect(shots.screenshots.map(\.id) == ["S1"])
        #expect(shots.screenshots.first?.labels.photoRegion == Region(x: 0, y: 0.2, w: 1, h: 0.46))
        #expect(shots.screenshots.first?.labels.theme == .dark)
        #expect(shots.unlabeled == ["screenshots/S3.png"])
        #expect(shots.issues.contains { $0.file == "screenshots/S2.json" && $0.field == "photo_region" })
        #expect(shots.issues.contains { $0.file == "screenshots/S4.json" && $0.field == "theme" })
        #expect(shots.issues.contains { $0.file == "screenshots/S4.json" && $0.field == "camera_angle" })
    }

    @Test func noScreenshotDirectoryIsEmpty() throws {
        let fx = try FixtureSet(); defer { fx.remove() }
        let shots = try ScreenshotSet.load(testSetRoot: fx.root)
        #expect(shots.screenshots.isEmpty && shots.issues.isEmpty && shots.unlabeled.isEmpty)
    }

    @Test func photoRegionIsWrittenWithoutTouchingOtherFields() throws {
        let fx = try FixtureSet(); defer { fx.remove() }
        try fx.addLabels(Self.screenshotLabels("S1", ["notes": "kendi gönderim"]), named: "S1.json")
        let url = fx.root.appendingPathComponent("S1.json")
        try LabelFile.setPhotoRegion(Region(x: 0, y: 0.1, w: 1, h: 0.5), at: url)
        let dict = try LabelFile.readDictionary(at: url)
        #expect(dict["notes"] as? String == "kendi gönderim")
        #expect(dict["app"] as? String == "instagram")
        #expect(LabelSchema.region(from: dict["photo_region"]!) == Region(x: 0, y: 0.1, w: 1, h: 0.5))
        let text = try String(contentsOf: url, encoding: .utf8)
        #expect(text.range(of: "\"id\"")!.lowerBound < text.range(of: "\"photo_region\"")!.lowerBound, "schema order")
    }
}
