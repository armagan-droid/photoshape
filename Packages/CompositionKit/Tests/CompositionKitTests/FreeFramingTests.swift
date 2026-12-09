import CoreGraphics
import Foundation
import FrameKit
import Testing
@testable import CompositionKit

/// Spec 09: framing without an example, shown with marks.
@Suite("Spec 09: free framing marks")
struct FreeFramingTests {
    /// Gravity of an upright phone turned clockwise by `roll` degrees.
    static func upright(roll: Double) -> FreeFraming.Gravity {
        let r = roll * .pi / 180
        return .init(x: sin(r), y: -cos(r), z: 0)
    }

    /// Gravity of a phone lying screen up, tipped by `dx` (right edge down) and `dy` (top edge down) degrees.
    static func lying(dx: Double, dy: Double) -> FreeFraming.Gravity {
        let x = sin(dx * .pi / 180), y = sin(dy * .pi / 180)
        return .init(x: x, y: y, z: -(max(0, 1 - x * x - y * y)).squareRoot())
    }

    // MARK: - SC-001

    @Test func levelMarkFollowsTheLean() {
        for roll in [-9.0, -5, -2.5, 2.5, 5, 9] {
            let i = FreeFraming.instruction(gravity: Self.upright(roll: roll), subject: nil)
            #expect(i?.kind == "free.level", "roll \(roll)")
            guard case .level(let r) = i?.mark else { Issue.record("no level mark at \(roll)"); continue }
            #expect(abs(r - roll) < 0.01, "the mark leans the way the phone does")
        }
    }

    @Test func levelIsQuietWhenStraightOrClearlyIntended() {
        for roll in [0.0, 1, -1.9, 12, -25] {
            #expect(FreeFraming.instruction(gravity: Self.upright(roll: roll), subject: nil) == nil, "roll \(roll)")
        }
    }

    @Test func levelDoesNotFlickerAtTheThreshold() {
        // Hovering around 2°: once shown, it stays until under 1.5°; once gone, it comes back only past 2°.
        var showing: GuidanceInstruction?
        var changes = 0
        for roll in [2.4, 1.9, 2.1, 1.8, 2.2, 1.7, 1.2, 1.9, 1.6, 1.9] {
            let next = FreeFraming.instruction(gravity: Self.upright(roll: roll), subject: nil, showing: showing)
            if next?.kind != showing?.kind { changes += 1 }
            showing = next
        }
        #expect(changes == 2, "on at 2.4°, off at 1.2°")
    }

    @Test func flatMarkWhenLookingDown() {
        let i = FreeFraming.instruction(gravity: Self.lying(dx: 6, dy: -3), subject: nil)
        #expect(i?.kind == "free.flat")
        guard case .flat(let dx, let dy) = i?.mark else { Issue.record("no flat mark"); return }
        #expect(abs(dx - 6) < 0.1 && abs(dy + 3) < 0.1)
        #expect(FreeFraming.instruction(gravity: Self.lying(dx: 1, dy: 1), subject: nil) == nil, "flat enough")
    }

    @Test func noTiltMarksWithoutMotion() {
        #expect(FreeFraming.instruction(gravity: nil, subject: nil) == nil)
    }

    // MARK: - SC-002

    static func object(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> Subject {
        Subject(kind: .object, box: CGRect(x: x, y: y, width: w, height: h))
    }

    @Test func cutAtOneEdgeIsMarkedOnThatEdge() {
        let i = FreeFraming.instruction(gravity: Self.upright(roll: 0), subject: Self.object(0.6, 0.3, 0.5, 0.4))
        #expect(i?.kind == "free.cut" && i?.phraseKey == "guide.farther")
        guard case .edge(let side, let from, let to) = i?.mark else { Issue.record("no edge mark"); return }
        #expect(side == .right)
        #expect(abs(from - 0.3) < 1e-6 && abs(to - 0.7) < 1e-6, "span along the cut edge")
    }

    @Test func cornerCutNamesTheEdgeRunFurthestPast() {
        let i = FreeFraming.instruction(gravity: nil, subject: Self.object(-0.2, 0.7, 0.5, 0.35))
        guard case .edge(let side, _, _) = i?.mark else { Issue.record("no edge mark"); return }
        #expect(side == .left)
    }

    @Test func fillingTheFrameIsNotACut() {
        #expect(FreeFraming.instruction(gravity: nil, subject: Self.object(0, 0.2, 1, 0.5)) == nil, "left and right")
        #expect(FreeFraming.instruction(gravity: nil, subject: Self.object(0.2, -0.1, 0.5, 1.2)) == nil, "top and bottom")
    }

    @Test func smallObjectGetsBracketsAtAReadableSize() {
        let i = FreeFraming.instruction(gravity: nil, subject: Self.object(0.45, 0.45, 0.15, 0.2))
        #expect(i?.kind == "free.small" && i?.phraseKey == "guide.closer")
        guard case .size(let target) = i?.mark else { Issue.record("no size mark"); return }
        #expect(abs(target.width * target.height - 0.20) < 0.001)
        #expect(abs(target.midX - 0.525) < 1e-6 && abs(target.midY - 0.55) < 1e-6, "around the subject")
        #expect(FreeFraming.instruction(gravity: nil, subject: Self.object(0.3, 0.3, 0.3, 0.3)) == nil, "big enough")
    }

    @Test func smallPersonGetsNoSizeBrackets() {
        // A small person is a wide shot on purpose; spec 10 may suggest where to stand, but never "closer".
        let pose = Poses.person(at: CGPoint(x: 0.5, y: 0.5), height: 0.2)
        let i = FreeFraming.instruction(gravity: nil, subject: Poses.subject(pose))
        #expect(i?.kind != "free.small")
    }

    @Test func levelComesBeforeTheSubject() {
        let i = FreeFraming.instruction(gravity: Self.upright(roll: 5), subject: Self.object(0.6, 0.3, 0.5, 0.4))
        #expect(i?.kind == "free.level")
    }

    // MARK: - Hikâye 5

    @Test func kneeOnTheBottomEdgeIsMarkedWithASafeCut() {
        // A tall person whose knees sit on the bottom edge.
        var pose = Poses.person(at: CGPoint(x: 0.5, y: 0.5), height: 0.9)
        let hip = pose.joints[.leftHip]!
        pose.joints[.leftKnee] = CGPoint(x: hip.x, y: 0.99)
        pose.joints[.leftAnkle] = nil; pose.joints[.rightAnkle] = nil
        let i = FreeFraming.jointInstruction(pose, .init())
        #expect(i?.kind == "free.joint")
        guard case .joint(let side, let at, let safe) = i?.mark else { Issue.record("no joint mark"); return }
        #expect(side == .bottom)
        #expect(abs(at - Double(hip.x)) < 1e-6)
        #expect(abs(safe - Double((0.99 + hip.y) / 2)) < 1e-6, "halfway between knee and hip")
        // Where people stand (spec 10) comes before the cut.
        #expect(FreeFraming.instruction(gravity: nil, subject: Poses.subject(pose))?.kind == "place.spots")
    }

    @Test func wellPlacedWholePersonIsNotMarked() {
        // Full length on the right third, feet 6 % above the bottom (spec 10).
        let pose = Poses.person(at: CGPoint(x: 2.0 / 3, y: 0.62), height: 0.6)
        #expect(FreeFraming.instruction(gravity: nil, subject: Poses.subject(pose)) == nil)
    }
}

/// Spec 09 SC-005: with an example, every instruction carries a mark.
@Suite("Spec 09: marks with an example")
struct ExampleMarkTests {
    @Test func framingInstructionsCarryMarks() {
        let example = Poses.subject(Poses.person(at: CGPoint(x: 0.5, y: 0.5), height: 0.6))
        let small = Poses.subject(Poses.person(at: CGPoint(x: 0.5, y: 0.5), height: 0.3))
        let closer = CompositionGuide.instruction(live: small, example: example)
        #expect(closer?.kind == "frame.closer")
        guard case .size(let target) = closer?.mark else { Issue.record("no size mark"); return }
        #expect(abs(target.height - example.box.height) < 1e-6 && abs(target.midX - small.box.midX) < 1e-6)

        let right = Poses.subject(Poses.person(at: CGPoint(x: 0.7, y: 0.5), height: 0.6))
        let pan = CompositionGuide.instruction(live: right, example: example)
        #expect(pan?.kind == "frame.panRight")
        guard case .move(let from, let to) = pan?.mark else { Issue.record("no move mark"); return }
        #expect(from.x > to.x, "the dot goes toward the example's place")

        let missing = CompositionGuide.instruction(live: nil, example: example)
        guard case .target(let box) = missing?.mark else { Issue.record("no target mark"); return }
        #expect(box == example.box)
    }

    @Test func poseMarkPointsWhereTheExampleLimbIs() {
        let example = Poses.subject(Poses.person(leftArm: 160))
        let live = Poses.subject(Poses.person(leftArm: 20))
        let i = CompositionGuide.instruction(live: live, example: example)
        #expect(i?.kind == "pose.leftArm.up")
        guard case .limb(let from, let to) = i?.mark else { Issue.record("no limb mark"); return }
        #expect(from == live.pose!.joints[.leftWrist]!)
        let expected = example.pose!.joints[.leftWrist]!
        #expect(abs(to.x - expected.x) < 1e-6 && abs(to.y - expected.y) < 1e-6, "same body, same place")
        #expect(to.y < from.y, "up")
    }

    @Test func angleAndLightCarryMarks() {
        let tilt = PhoneTilt.instruction(downward: 30, example: .topDown)
        #expect(tilt?.mark == .pitch(delta: 30), "look 30° further down to reach the top-down range")
        let upright = PhoneTilt.instruction(downward: 60, example: .eyeLevel)
        #expect(upright?.mark == .pitch(delta: -20))
        let dim = CompositionGuide.lightProblem(.init(live: nil, example: nil, isDim: true))
        #expect(dim?.mark == .light(.dim))
    }

    @Test func everyExampleInstructionKindHasAMark() {
        // All sentences the guide can say, except pose parts whose joints are missing, have a drawing.
        let example = Poses.subject(Poses.person(leftArm: 160))
        let cases: [GuidanceInstruction?] = [
            CompositionGuide.instruction(live: nil, example: example),
            CompositionGuide.instruction(live: Poses.subject(Poses.person(height: 0.3)), example: Poses.subject(Poses.person())),
            CompositionGuide.instruction(live: Poses.subject(Poses.person(height: 0.9)), example: Poses.subject(Poses.person())),
            CompositionGuide.instruction(live: Poses.subject(Poses.person(at: CGPoint(x: 0.3, y: 0.5))), example: Poses.subject(Poses.person())),
            CompositionGuide.instruction(live: Poses.subject(Poses.person(at: CGPoint(x: 0.5, y: 0.65))), example: Poses.subject(Poses.person())),
            CompositionGuide.instruction(live: Poses.subject(Poses.person()), example: example),
        ]
        for i in cases {
            #expect(i != nil && i?.mark != nil, "\(i?.kind ?? "nil")")
        }
    }
}
