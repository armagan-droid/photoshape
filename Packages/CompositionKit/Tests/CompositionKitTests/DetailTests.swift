import CoreGraphics
import Foundation
import LookKit
import Testing
@testable import CompositionKit

/// Spec 11: the detailed reading (SC-001 synthetic, SC-002 camera data).
@Suite("Spec 11: detailed example reading")
struct DetailTests {
    /// A standing person, upright, with knees. `legs` = hip→ankle against neck→hip (≈1.6 at waist height).
    static func standing(x: CGFloat = 0.5, top: CGFloat = 0.1, torso: CGFloat = 0.25, legs: CGFloat = 1.65,
                         turn: CGFloat = 0, eyesY: CGFloat? = nil) -> BodyPose {
        let neck = CGPoint(x: x, y: top + torso * 0.35)
        let hipY = neck.y + torso, ankleY = hipY + torso * legs, kneeY = (hipY + ankleY) / 2
        let w = torso * 0.45
        var j: [Joint: CGPoint] = [
            .neck: neck, .nose: CGPoint(x: x + turn * w, y: neck.y - torso * 0.25),
            .leftEye: CGPoint(x: x + 0.15 * w, y: neck.y - torso * 0.3), .rightEye: CGPoint(x: x - 0.15 * w, y: neck.y - torso * 0.3),
            .leftShoulder: CGPoint(x: x + w / 2, y: neck.y), .rightShoulder: CGPoint(x: x - w / 2, y: neck.y),
            .root: CGPoint(x: x, y: hipY), .leftHip: CGPoint(x: x + w / 3, y: hipY), .rightHip: CGPoint(x: x - w / 3, y: hipY),
            .leftKnee: CGPoint(x: x + w / 3, y: kneeY), .rightKnee: CGPoint(x: x - w / 3, y: kneeY),
            .leftAnkle: CGPoint(x: x + w / 3, y: ankleY), .rightAnkle: CGPoint(x: x - w / 3, y: ankleY),
        ]
        if let eyesY { let dy = eyesY - j[.leftEye]!.y; for (k, v) in j { j[k] = CGPoint(x: v.x, y: v.y + dy) } }
        return BodyPose(joints: j)
    }

    static func sitting() -> BodyPose {
        var p = standing()
        let hip = p.joints[.leftHip]!
        // Thighs level toward the camera's right, shins down.
        p.joints[.leftKnee] = CGPoint(x: hip.x + 0.2, y: hip.y + 0.01); p.joints[.rightKnee] = CGPoint(x: hip.x + 0.18, y: hip.y + 0.01)
        p.joints[.leftAnkle] = CGPoint(x: hip.x + 0.2, y: hip.y + 0.2); p.joints[.rightAnkle] = CGPoint(x: hip.x + 0.18, y: hip.y + 0.2)
        return p
    }

    static let stats = ColorStats(colors: Array(repeating: SIMD3(0.47, 0.47, 0.47), count: 400))

    static func person(_ pose: BodyPose) -> Subject { Subject(kind: .person, box: pose.bounds!, pose: pose) }

    // MARK: - People

    @Test func standingAndSitting() {
        #expect(DetailReader.posture(Self.standing(), aspect: 0.75) == .standing)
        #expect(DetailReader.posture(Self.sitting(), aspect: 0.75) == .sitting)
        var noKnees = Self.standing()
        noKnees.joints[.leftKnee] = nil; noKnees.joints[.rightKnee] = nil
        #expect(DetailReader.posture(noKnees, aspect: 0.75) == nil, "unknown without knees")
    }

    @Test func cameraHeightFromLegLength() {
        #expect(DetailReader.shotHeight(Self.standing(legs: 2.0), aspect: 0.75) == .knee)
        #expect(DetailReader.shotHeight(Self.standing(legs: 1.7), aspect: 0.75) == .waist)
        #expect(DetailReader.shotHeight(Self.standing(legs: 1.45), aspect: 0.75) == .eye)
        #expect(DetailReader.shotHeight(Self.standing(legs: 1.1), aspect: 0.75) == .above)
        #expect(DetailReader.shotHeight(Self.standing(legs: 1.3), aspect: 0.75) == nil, "between classes: unread")
        #expect(DetailReader.shotHeight(Self.sitting(), aspect: 0.75) == nil, "only standing people")
        var half = Self.standing(legs: 2.0)
        half.joints[.leftAnkle] = nil; half.joints[.rightAnkle] = nil
        #expect(DetailReader.shotHeight(half, aspect: 0.75) == nil, "only whole bodies")
    }

    @Test func gazeFromTheFace() {
        let face = ExampleDetails.Face(box: CGRect(x: 0.45, y: 0.05, width: 0.1, height: 0.12), yaw: 0.05)
        #expect(DetailReader.gaze(face: face, pose: Self.standing()) == .camera)
        let turned = ExampleDetails.Face(box: face.box, yaw: 0.6)
        #expect(DetailReader.gaze(face: turned, pose: Self.standing(turn: 0.6)) == .right)
        #expect(DetailReader.gaze(face: turned, pose: Self.standing(turn: -0.6)) == .left)
    }

    @Test func eyesOnTheUpperThird() {
        #expect(DetailReader.eyes(Self.standing(eyesY: 0.34)) == .upperThird)
        #expect(DetailReader.eyes(Self.standing(eyesY: 0.5)) == .middle)
        #expect(DetailReader.eyes(Self.standing(eyesY: 0.2)) == nil)
    }

    // MARK: - SC-002: lens and distance

    @Test func lensFromTheFocalLength() {
        #expect(DetailReader.lens(ExampleSettings(iso: 50, focalLength: 2.2, focalLength35: 13)) == .wide)
        #expect(DetailReader.lens(ExampleSettings(iso: 50, focalLength: 6.8, focalLength35: 24)) == .normal)
        #expect(DetailReader.lens(ExampleSettings(iso: 50, focalLength: 9, focalLength35: 48)) == .close)
        #expect(DetailReader.lens(ExampleSettings(iso: 50, focalLength: 85, focalLength35: 85)) == .close, "a camera's 85 mm: the nearest button")
        #expect(DetailReader.lens(ExampleSettings(iso: 50, focalLength35: 23, isFrontCamera: true)) == nil, "front camera")
        #expect(DetailReader.lens(nil) == nil, "screenshot")
        #expect(DetailReader.lens(ExampleSettings(iso: 50)) == nil, "no 35 mm value")
    }

    @Test func distanceInSteps() throws {
        // Eyes to ankles over half of a 3:4 frame with a 26 mm lens: 1.5 / (0.5 · 2 · 0.666) ≈ 2.25 m ≈ 3 steps.
        var pose = Self.standing(torso: 0.17, legs: 1.6)
        let eyes = try #require(Placement.eyes(pose)), feet = try #require(Placement.feet(pose))
        let scale = 0.5 / (feet.y - eyes.y)
        for (k, v) in pose.joints { pose.joints[k] = CGPoint(x: v.x, y: 0.1 + (v.y - eyes.y) * scale) }
        let settings = ExampleSettings(iso: 50, focalLength: 6.8, focalLength35: 26)
        let m = try #require(DetailReader.distance(person: Self.person(pose), settings: settings, aspect: 0.75))
        #expect(abs(m - 2.25) < 0.05, "\(m)")
        #expect(DetailReader.steps(m) == .steps(3))
        #expect(DetailReader.distance(person: Self.person(pose), settings: nil, aspect: 0.75) == nil, "no camera data")
        #expect(DetailReader.steps(0.5) == .veryClose && DetailReader.steps(10) == .far && DetailReader.steps(0.8) == .steps(1))
    }

    // MARK: - Light, tilt, name

    @Test func lightType() {
        let soft = LightQuality.soft
        func type(_ labels: [String: Double], kelvin: Double? = nil, source: LightSource? = nil, quality: LightQuality? = nil,
                  flash: Bool = false, light: LightReading? = nil) -> DetailReader.LightType? {
            var m = ExampleMeasurements(stats: Self.stats)
            m.colorTemperature = kelvin
            m.contrastStops = 4
            return DetailReader.lightType(details: ExampleDetails(labels: labels), settings: ExampleSettings(iso: 100, flashFired: flash),
                                          measurements: m, tone: Self.stats, light: light, source: source, quality: quality)
        }
        #expect(type([:], flash: true) == .flash)
        #expect(type(["sunset_sunrise": 0.8]) == .golden)
        #expect(type(["outdoor": 0.9], kelvin: 3500, source: .back) == .golden)
        #expect(type(["interior_room": 0.7], source: .left, light: LightReading(subjectToBackground: 1.4, sideBalance: -0.3)) == .window)
        #expect(type(["outdoor": 0.9], kelvin: 6500, quality: soft) == .overcast)
        #expect(type(["outdoor": 0.9], kelvin: 5200, source: .front) == nil, "no clear kind: nothing said")
    }

    @Test func faceLightAndTilt() {
        #expect(DetailReader.faceLight(ExampleDetails(faceBalance: -0.2)) == .left)
        #expect(DetailReader.faceLight(ExampleDetails(faceBalance: 0.2)) == .right)
        #expect(DetailReader.faceLight(ExampleDetails(faceBalance: 0.6)) == .deep)
        #expect(DetailReader.faceLight(ExampleDetails(faceBalance: 0.05)) == nil)
        #expect(DetailReader.tilted(ExampleDetails(horizonAngle: 14, labels: ["outdoor": 0.8])))
        #expect(!DetailReader.tilted(ExampleDetails(horizonAngle: 14)), "no horizon indoors or in a studio")
        #expect(!DetailReader.tilted(ExampleDetails(horizonAngle: -5.1, labels: ["outdoor": 0.7])), "a straight road photo")
        #expect(!DetailReader.tilted(ExampleDetails(horizonAngle: 2, labels: ["outdoor": 0.8])), "a hand's accidental lean")
        #expect(!DetailReader.tilted(ExampleDetails()))
    }

    @Test func nameOnlyFromTheListAndSpecificWins() {
        #expect(DetailReader.name(ExampleDetails(labels: ["food": 0.9, "dessert": 0.6])) == .dessert)
        #expect(DetailReader.name(ExampleDetails(labels: ["coffee": 0.4])) == .cup)
        #expect(DetailReader.name(ExampleDetails(subjectLabels: ["cup": 0.7])) == .cup, "the subject's own box counts")
        #expect(DetailReader.name(ExampleDetails(labels: ["food": 0.4])) == nil, "a general name needs more confidence")
        #expect(DetailReader.name(ExampleDetails(labels: ["coffee": 0.2])) == nil, "unsure: no name rather than a wrong one")
        #expect(DetailReader.name(nil) == nil)
        #expect(DetailReader.name(ExampleDetails(labels: ["car": 0.7, "outdoor": 0.9]), hasSubject: false) == nil,
                "without a subject a thing in the frame is not named")
        #expect(DetailReader.name(ExampleDetails(labels: ["ocean": 0.7, "cup": 0.6]), hasSubject: false) == .sea)
    }

    // MARK: - Gray-grid measurements

    @Test func blurredBackgroundAndFaceSide() throws {
        // Stripes everywhere: hard-edged inside the box (sharp), smooth outside (blurred); a plain table says nothing.
        let w = 160, h = 200
        let box = CGRect(x: 0.3, y: 0.3, width: 0.4, height: 0.4)
        func grid(outside: (Int) -> Double) -> LuminanceGrid {
            var values = [Double](repeating: 0.5, count: w * h)
            for y in 0..<h { for x in 0..<w {
                let p = CGPoint(x: (CGFloat(x) + 0.5) / CGFloat(w), y: (CGFloat(y) + 0.5) / CGFloat(h))
                values[y * w + x] = box.contains(p) ? ((x / 8) % 2 == 0 ? 0.2 : 0.8) : outside(x)
            } }
            return LuminanceGrid(width: w, height: h, values: values)
        }
        let soft = grid { 0.5 + 0.3 * sin(Double($0) * .pi / 8) }
        let s = try #require(DetailReader.sharpness(soft, inside: box))
        #expect(DetailReader.backgroundBlurred(ExampleDetails(subjectSharpness: s.inside, backgroundSharpness: s.outside)), "\(s)")
        let crisp = try #require(DetailReader.sharpness(grid { ($0 / 8) % 2 == 0 ? 0.2 : 0.8 }, inside: box))
        #expect(!DetailReader.backgroundBlurred(ExampleDetails(subjectSharpness: crisp.inside, backgroundSharpness: crisp.outside)), "\(crisp)")
        #expect(DetailReader.sharpness(grid { 0.4 + Double($0) / Double(w) * 0.2 }, inside: box) == nil, "a plain gradient: nothing said")

        // Face: left half dark, right half bright.
        var face = [Double](repeating: 0.5, count: w * h)
        for y in 0..<h { for x in 0..<w { face[y * w + x] = x < w / 2 ? 0.2 : 0.7 } }

        let b = try #require(DetailReader.faceBalance(LuminanceGrid(width: w, height: h, values: face), face: CGRect(x: 0.25, y: 0.2, width: 0.5, height: 0.4)))
        #expect(b > 0.4)
    }

    // MARK: - The card (spec 11 Hikâye 1, 3; FR-001, FR-002)

    static func keys(_ r: ExampleReading, _ topic: ExampleReading.Topic) -> [String] {
        r.lines.first { $0.topic == topic }?.phraseKeys ?? []
    }

    @Test func personExampleReadsInFullAndStepsGoInDoingOrder() throws {
        let pose = Self.standing(x: 0.3, top: 0.12, torso: 0.17, legs: 1.7, turn: 0.6)
        let person = Self.person(pose)
        let settings = ExampleSettings(iso: 50, focalLength: 9, focalLength35: 48)
        let face = ExampleDetails.Face(box: CGRect(x: 0.27, y: 0.08, width: 0.06, height: 0.05), yaw: 0.6)
        let details = ExampleDetails(faces: [face], aspect: 0.75)
        let r = ExampleReading(tone: Self.stats, isMonochrome: false, subject: person, light: nil, angle: nil,
                               people: [person], settings: settings, details: details, currentLens: "normal")
        let subject = Self.keys(r, .subject)
        #expect(subject.prefix(3) == ["reading.people.1", "reading.framing.full", "reading.posture.standing"], "\(subject)")
        #expect(subject.contains("reading.facing.half") && subject.contains("reading.gaze.right"))
        let camera = Self.keys(r, .camera)
        #expect(camera.first == "reading.lens.close")
        #expect(camera.contains("reading.height.waist"))
        #expect(camera.contains { $0.hasPrefix("reading.distance.") })
        #expect(r.steps.first == "step.lens.close")
        #expect(r.steps.count <= ExampleReading.maxSteps)
        let order = ["step.lens", "step.distance", "step.height", "step.facing", "step.place"]
        let positions = order.compactMap { prefix in r.steps.firstIndex { $0.hasPrefix(prefix) } }
        #expect(positions == positions.sorted() && positions.count == order.count, "\(r.steps)")
        #expect(r.lens == .close && r.distanceMeters != nil)
    }

    @Test func switchedLensIsSaidAndNotAsked() {
        let r = ExampleReading(tone: Self.stats, isMonochrome: false, subject: nil, light: nil, angle: nil,
                               settings: ExampleSettings(iso: 50, focalLength: 9, focalLength35: 48), currentLens: "close")
        #expect(Self.keys(r, .camera) == ["reading.lens.switched.close"])
        #expect(!r.steps.contains { $0.hasPrefix("step.lens") })
    }

    @Test func cafeExampleNamesTheSubject() {
        let cup = Subject(kind: .object, box: CGRect(x: 0.6, y: 0.62, width: 0.3, height: 0.3))
        let r = ExampleReading(tone: Self.stats, isMonochrome: false, subject: cup, light: nil,
                               angle: ShotAngleEstimate(angle: .topDown, confidence: 0.9),
                               details: ExampleDetails(labels: ["coffee": 0.8]))
        #expect(Self.keys(r, .subject) == ["reading.name.cup", "reading.subject.at.right"])
        #expect(r.steps == ["step.angle.topDown", "step.place.right.cup"])
        let unsure = ExampleReading(tone: Self.stats, isMonochrome: false, subject: cup, light: nil, angle: nil,
                                    details: ExampleDetails(labels: ["coffee": 0.1]))
        #expect(Self.keys(unsure, .subject) == ["reading.subject.at.right"])
        #expect(unsure.steps == ["step.place.right"])
    }

    @Test func faceSideReplacesTheSubjectSide() {
        let person = Self.person(Self.standing())
        let light = LightReading(subjectToBackground: 1, sideBalance: 0.3)
        let r = ExampleReading(tone: Self.stats, isMonochrome: false, subject: person, light: light, angle: nil,
                               details: ExampleDetails(faceBalance: -0.25))
        #expect(Self.keys(r, .light) == ["reading.face.left"])
        #expect(r.steps.contains("step.light.left") && !r.steps.contains("step.light.right"))
    }

    /// Real portraits (2026-12-23): Vision finds the face but no skeleton, and saliency calls the person an object.
    @Test func closePortraitWithoutASkeletonIsAPerson() {
        let object = Subject(kind: .object, box: CGRect(x: 0, y: 0, width: 1, height: 1))
        func read(_ face: ExampleDetails.Face) -> ExampleReading {
            ExampleReading(tone: Self.stats, isMonochrome: false, subject: object, light: nil, angle: nil,
                           details: ExampleDetails(faces: [face], faceBalance: -0.25))
        }
        let away = read(.init(box: CGRect(x: 0.3, y: 0.2, width: 0.4, height: 0.3), yaw: -0.74))
        #expect(Self.keys(away, .subject) == ["reading.people.1", "reading.framing.close", "reading.gaze.left", "reading.subject.at.center"])
        #expect(away.steps.contains("step.gaze.left") && !away.steps.contains("step.size.fills"))
        #expect(Self.keys(away, .light) == ["reading.face.left"])
        #expect(Self.keys(read(.init(box: CGRect(x: 0.3, y: 0.2, width: 0.4, height: 0.3), yaw: 0.1)), .subject).contains("reading.gaze.camera"))
        let behindTheCup = read(.init(box: CGRect(x: 0.3, y: 0.1, width: 0.08, height: 0.07), yaw: 0))
        #expect(Self.keys(behindTheCup, .subject).first == "reading.subject.object.fills", "a small face is not the subject")
    }

    @Test func personSeenFromBehindDoesNotFaceTheCamera() {
        let person = Self.person(Self.standing())
        let r = ExampleReading(tone: Self.stats, isMonochrome: false, subject: person, light: nil, angle: nil, details: ExampleDetails())
        #expect(!Self.keys(r, .subject).contains { $0.hasPrefix("reading.facing") || $0.hasPrefix("reading.gaze") })
    }

    @Test func friendSeenOnlyByTheFaceIsCounted() {
        let person = Self.person(Self.standing(x: 0.3, top: 0.12, torso: 0.2))
        let nose = person.pose!.joints[.nose]!
        func face(_ x: CGFloat, _ h: CGFloat) -> ExampleDetails.Face {
            .init(box: CGRect(x: x - h / 2, y: nose.y - h / 2, width: h, height: h), yaw: 0.5)
        }
        func first(_ faces: [ExampleDetails.Face]) -> String? {
            Self.keys(ExampleReading(tone: Self.stats, isMonochrome: false, subject: person, light: nil, angle: nil,
                                     people: [person], details: ExampleDetails(faces: faces)), .subject).first
        }
        #expect(first([face(nose.x, 0.1)]) == "reading.people.1", "their own face is not a second person")
        #expect(first([face(nose.x, 0.1), face(0.7, 0.08)]) == "reading.people.2")
        #expect(first([face(0.7, 0.12), face(nose.x, 0.1)]) == "reading.people.2", "the larger face may be the other's")
        #expect(first([face(nose.x, 0.1), face(0.7, 0.03)]) == "reading.people.1", "a passer-by in the background")
    }

    @Test func groupIsCountedAndAtMostFiveStepsEverywhere() {
        let group = [0.2, 0.4, 0.6].map { Self.person(Self.standing(x: $0, torso: 0.15)) }
        let r = ExampleReading(tone: Self.stats, isMonochrome: false, subject: group[1], light: nil, angle: nil, people: group)
        #expect(Self.keys(r, .subject).first == "reading.people.3")
        #expect(Self.keys(r, .subject).contains("reading.posture.group.standing"))
        // Everything at once still gives five steps, every key listed (SC-001).
        let pose = Self.standing(x: 0.3, legs: 2.0, turn: 0.6)
        let all = ExampleReading(tone: Self.stats, isMonochrome: false, subject: Self.person(pose),
                                 light: LightReading(subjectToBackground: 0.4, sideBalance: 0, shadowDepth: 2.5, edgeSharpness: 0.4),
                                 angle: nil, people: [Self.person(pose)],
                                 settings: ExampleSettings(iso: 50, focalLength: 9, focalLength35: 48),
                                 details: ExampleDetails(horizonAngle: 12, labels: ["sunset_sunrise": 0.9], subjectSharpness: 0.5,
                                                         backgroundSharpness: 0.1, aspect: 0.75))
        #expect(all.steps.count == ExampleReading.maxSteps, "\(all.steps)")
        let listed = Set(ExampleReading.allPhraseKeys)
        for key in all.lines.flatMap(\.phraseKeys) + all.steps + r.lines.flatMap(\.phraseKeys) + r.steps {
            #expect(listed.contains(key), "\(key)")
        }
    }

    // MARK: - Summary (spec 11 "Konunun adı")

    @Test func summaryMayUseTheCardsNameOnly() {
        let named = ExampleSummaryInput(language: "tr", facts: ["name.cup", "subject.at.right", "tone.balanced"])
        #expect(SummaryChecker.isAcceptable("Fincan karenin sağında duruyor.", input: named))
        #expect(!SummaryChecker.isAcceptable("Tabak sağda duruyor.", input: named), "another name")
        let unnamed = ExampleSummaryInput(language: "tr", facts: ["subject.at.right", "tone.balanced"])
        #expect(!SummaryChecker.isAcceptable("Fincan sağda duruyor.", input: unnamed))
        #expect(named.instructions.contains("only with the word a fact gives"))
        #expect(ExampleSummaryInput(language: "en", facts: ["distance.3"]).prompt.contains("three"))
    }
}
