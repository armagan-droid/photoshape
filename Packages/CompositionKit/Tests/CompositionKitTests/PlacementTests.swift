import CoreGraphics
import Foundation
import FrameKit
import Testing
@testable import CompositionKit

/// Spec 10: where people stand and how high the phone is held.
@Suite("Spec 10: placing people")
struct PlacementTests {
    static func person(_ x: CGFloat, _ y: CGFloat, height: CGFloat = 0.6, facing: CGFloat = 0, feet: Bool = true,
                       hips: Bool = true) -> Subject {
        var pose = Poses.person(at: CGPoint(x: x, y: y), height: height)
        // Turning: the nose moves off the shoulders' middle (in shoulder widths).
        let width = abs(pose.joints[.leftShoulder]!.x - pose.joints[.rightShoulder]!.x)
        pose.joints[.nose]!.x += facing * width
        if !feet { pose.joints[.leftAnkle] = nil; pose.joints[.rightAnkle] = nil }
        if !hips { pose.joints[.leftHip] = nil; pose.joints[.rightHip] = nil; pose.joints[.root] = nil }
        return Poses.subject(pose)
    }

    static func spots(_ i: GuidanceInstruction?) -> ([GuidanceMark.Spot], Bool)? {
        if case .spots(let s, let suggested) = i?.mark { return (s, suggested) }
        return nil
    }

    // MARK: - Reading a person

    @Test func framingFollowsTheLowestVisibleJoint() {
        #expect(Placement.framing(Self.person(0.5, 0.5).pose!) == .full)
        #expect(Placement.framing(Self.person(0.5, 0.5, feet: false).pose!) == .half)
        #expect(Placement.framing(Self.person(0.5, 0.5, feet: false, hips: false).pose!) == .close)
    }

    @Test func facingFromTheSkeleton() {
        #expect(Placement.facing(Self.person(0.5, 0.5).pose!) == 0)
        #expect(Placement.facing(Self.person(0.5, 0.5, facing: 0.5).pose!) == 1, "nose toward image right")
        #expect(Placement.facing(Self.person(0.5, 0.5, facing: -0.5).pose!) == -1)
        var side = Self.person(0.5, 0.5, facing: 0.4).pose!
        side.joints[.leftShoulder]!.x = 0.5 + 0.02; side.joints[.rightShoulder]!.x = 0.5 - 0.02
        #expect(Placement.facing(side) == 2, "shoulders narrow: from the side")
    }

    // MARK: - SC-002: suggested spots (professional portrait rules)

    @Test func fullLengthFacingTheCameraGoesToTheNearestThird() {
        let (s, suggested) = Self.spots(Placement.suggestedSpots(live: [Self.person(0.3, 0.5)]))!
        #expect(suggested && s.count == 1)
        #expect(s[0].kind == .feet && abs(s[0].center.x - 1.0 / 3) < 1e-6 && abs(s[0].center.y - 0.94) < 1e-6)
        let right = Self.spots(Placement.suggestedSpots(live: [Self.person(0.6, 0.5)]))!.0
        #expect(abs(right[0].center.x - 2.0 / 3) < 1e-6)
    }

    @Test func lookingRoomIsLeftOnTheSideTheyFace() {
        let facingRight = Self.spots(Placement.suggestedSpots(live: [Self.person(0.5, 0.5, facing: 0.5)]))!.0
        #expect(abs(facingRight[0].center.x - 1.0 / 3) < 1e-6, "on the left third, room on the right")
        let facingLeft = Self.spots(Placement.suggestedSpots(live: [Self.person(0.5, 0.5, facing: -0.5, feet: false)]))!.0
        #expect(abs(facingLeft[0].center.x - 2.0 / 3) < 1e-6)
    }

    @Test func tightFramesCenterWithTheEyesOnTheUpperThird() {
        for live in [Self.person(0.7, 0.6, feet: false), Self.person(0.3, 0.6, height: 0.9, feet: false, hips: false)] {
            let s = Self.spots(Placement.suggestedSpots(live: [live]))!.0
            #expect(s[0].kind == .head)
            #expect(abs(s[0].center.x - 0.5) < 1e-6 && abs(s[0].center.y - 1.0 / 3) < 1e-6)
        }
    }

    @Test func standingRightIsQuiet() {
        // Feet 6 % up from the bottom on the right third; eyes on the upper third in the middle.
        #expect(Placement.suggestedSpots(live: [Self.person(2.0 / 3, 0.62)]) == nil)
        // Nose at y − 2.4u: with height 0.9 (u = 0.15), y = 1/3 + 0.36.
        #expect(Placement.suggestedSpots(live: [Self.person(0.5, 1.0 / 3 + 0.36, height: 0.9, feet: false)]) == nil)
    }

    @Test func tooTallForTheFrameGetsASmallerSpot() {
        // Feet at 0.94 but the head runs off the top: the spot shrinks, i.e. step back.
        let tall = Self.person(2.0 / 3, 0.94 - 3.2 * 0.95 / 6, height: 0.95)
        let s = Self.spots(Placement.suggestedSpots(live: [tall]))!.0
        let natural = Placement.shoulderWidth(tall.pose!) * Placement.Thresholds().feetWidth
        #expect(s[0].size.width < natural && !s[0].filled)
    }

    @Test func groupStandsTogetherInTheMiddle() {
        let group = [Self.person(0.15, 0.5, height: 0.4), Self.person(0.5, 0.45, height: 0.4), Self.person(0.85, 0.5, height: 0.4)]
        let (s, suggested) = Self.spots(Placement.suggestedSpots(live: group))!
        #expect(suggested && s.count == 3)
        #expect(abs(s[1].center.x - 0.5) < 1e-6, "centered")
        #expect(abs((s[1].center.x - s[0].center.x) - s[0].size.width) < 1e-6, "side by side, no gaps")
        #expect(s.allSatisfy { $0.center.y == 0.94 })
        #expect(s.first!.center.x - s.first!.size.width / 2 >= 0.05 - 1e-6)
    }

    @Test func groupTooWideShrinksTheSpots() {
        let group = (0..<6).map { Self.person(0.08 + CGFloat($0) * 0.17, 0.5, height: 0.6) }
        let s = Self.spots(Placement.suggestedSpots(live: group))!.0
        #expect(s.count == 6)
        #expect(s.last!.center.x + s.last!.size.width / 2 <= 0.95 + 1e-6)
        #expect(s.allSatisfy { !$0.filled }, "everyone is too big: step back")
    }

    @Test func atMostSixPeopleGetSpots() {
        let crowd = (0..<8).map { Self.person(0.06 + CGFloat($0) * 0.12, 0.5, height: 0.3) }
        #expect(Self.spots(Placement.suggestedSpots(live: crowd))!.0.count == 6)
    }

    // MARK: - SC-001: spots from the example

    @Test func exampleSpotIsWhereTheExamplePersonStands() {
        let example = [Self.person(0.7, 0.5)]
        let i = Placement.exampleSpots(live: [Self.person(0.3, 0.5)], example: example)
        let (s, suggested) = Self.spots(i)!
        #expect(!suggested && s.count == 1 && !s[0].filled)
        #expect(abs(s[0].center.x - 0.7) < 1e-6 && abs(s[0].center.y - (0.5 + 3.2 * 0.1)) < 1e-6, "at the example's feet")
        #expect(i?.kind == "place.spots" && i?.phraseKey == "guide.place.here")
        #expect(Placement.exampleSpots(live: [Self.person(0.7, 0.5)], example: example) == nil, "standing in it: ready")
    }

    @Test func spotSizeTellsTheDistance() {
        // Same feet, half the size: still not in place.
        let small = Self.person(0.7, 0.82 - 3.2 * 0.05, height: 0.3)
        #expect(Self.spots(Placement.exampleSpots(live: [small], example: [Self.person(0.7, 0.5)]))?.0.first?.filled == false)
    }

    @Test func halfLengthExampleGetsAHeadRing() {
        let s = Self.spots(Placement.exampleSpots(live: [], example: [Self.person(0.5, 0.5, feet: false)]))!.0
        #expect(s[0].kind == .head)
    }

    @Test func peopleAreMatchedLeftToRight() {
        let example = [Self.person(0.25, 0.5, height: 0.4), Self.person(0.75, 0.5, height: 0.4)]
        // The two people swapped sides: each still takes the spot on their side.
        let live = [Self.person(0.75, 0.5, height: 0.4), Self.person(0.25, 0.5, height: 0.4)]
        #expect(Placement.exampleSpots(live: live, example: example) == nil)
    }

    @Test func missingPersonLeavesASpotEmpty() {
        let example = [Self.person(0.2, 0.5, height: 0.4), Self.person(0.5, 0.5, height: 0.4), Self.person(0.8, 0.5, height: 0.4)]
        let i = Placement.exampleSpots(live: [Self.person(0.8, 0.5, height: 0.4)], example: example)
        #expect(i?.phraseKey == "guide.place.missing")
        #expect(Self.spots(i)!.0.map(\.filled) == [false, false, true], "the one person takes the nearest spot")
    }

    @Test func backgroundPeopleAreNotCounted() {
        let near = Self.person(0.7, 0.5)
        let passer = Self.person(0.2, 0.3, height: 0.15)
        #expect(SubjectDetector.foreground([near, passer]).count == 1)
    }

    @Test func noSpotsForACrowdedExample() {
        let crowd = (0..<7).map { Self.person(0.07 + CGFloat($0) * 0.14, 0.5, height: 0.3) }
        #expect(Placement.exampleSpots(live: [], example: crowd) == nil)
    }

    @Test func turnLikeTheExample() {
        let i = Placement.exampleSpots(live: [Self.person(0.7, 0.5)], example: [Self.person(0.7, 0.5, facing: 0.5)])
        #expect(i?.phraseKey == "guide.place.turn")
        let s = Self.spots(i)!.0
        #expect(s[0].facing == 1 && s[0].liveFacing == 0 && !s[0].filled)
    }

    @Test func filledSpotDoesNotFlicker() {
        let example = [Self.person(0.7, 0.5)]
        let filled = GuidanceMark.spots([.init(center: CGPoint(x: 0.7, y: 0.82), size: CGSize(width: 0.25, height: 0.08), kind: .feet, filled: true),
                                         .init(center: .zero, size: .zero, kind: .feet)], suggested: false)
        // Just outside the spot: empty when it was empty, still filled when it was filled.
        let edge = Self.person(0.7 + 0.14, 0.5)
        #expect(Self.spots(Placement.exampleSpots(live: [edge], example: example))?.0.first?.filled == false)
        #expect(Placement.exampleSpots(live: [edge], example: example, previous: filled) == nil)
    }

    @Test func exampleSpotsReplaceSizeAndPlaceHints() {
        let example = Self.person(0.7, 0.5)
        let live = Self.person(0.3, 0.5, height: 0.3)
        let people = CompositionGuide.PeopleContext(live: [live], example: [example])
        #expect(CompositionGuide.instruction(live: live, example: example, people: people)?.kind == "place.spots")
        #expect(CompositionGuide.instruction(live: live, example: example)?.kind == "frame.closer", "without people: as before")
        // In place: the pose comes next.
        let armUp = Poses.subject(Poses.person(at: CGPoint(x: 0.7, y: 0.5), height: 0.6, leftArm: 170))
        let inPlace = CompositionGuide.PeopleContext(live: [armUp], example: [example])
        #expect(CompositionGuide.instruction(live: armUp, example: example, people: inPlace)?.kind == "pose.leftArm.down")
    }

    @Test func placeSentencesAreListed() {
        for key in Placement.allPhraseKeys {
            #expect(CompositionGuide.allPhraseKeys.contains(key) && FreeFraming.allPhraseKeys.contains(key))
        }
    }
}

/// Spec 10 "Doğru açı": the phone's height from the horizon line.
@Suite("Spec 10: phone height")
struct PhoneHeightTests {
    static func pitched(_ degrees: Double) -> FreeFraming.Gravity {
        let r = degrees * .pi / 180
        return .init(x: 0, y: -cos(r), z: -sin(r))
    }

    /// The pitch that puts the horizon at `y` with a 60° field of view.
    static func pitch(horizonAt y: Double) -> Double { atan((0.5 - y) * 2 * tan(30 * .pi / 180)) * 180 / .pi }

    @Test func horizonLine() {
        #expect(abs(Placement.horizon(pitch: 0, verticalFOV: 60) - 0.5) < 1e-9)
        #expect(abs(Placement.horizon(pitch: 10, verticalFOV: 60) - (0.5 - tan(10 * .pi / 180) / (2 * tan(30 * .pi / 180)))) < 1e-9)
        #expect(Placement.horizon(pitch: 10, verticalFOV: 60) < 0.5, "looking down: the horizon moves up")
        #expect(abs(Placement.pitch(Self.pitched(20))! - 20) < 1e-9)
    }

    @Test func fullLengthFromEyeLevelSaysLower() {
        let p = PlacementTests.person(0.5, 0.5)
        // Camera at the person's eyes (nose at y 0.26): too high for full length, which wants the hips.
        let i = Placement.heightInstruction(person: p, gravity: Self.pitched(Self.pitch(horizonAt: 0.26)), verticalFOV: 60)
        #expect(i?.kind == "place.height" && i?.phraseKey == "guide.height.lower" && i?.direction == .down)
        guard case .height(_, let top, let bottom, let current, let target) = i?.mark else { Issue.record("no height mark"); return }
        #expect(abs(current - 0.26) < 1e-6 && abs(target - 0.56) < 1e-6)
        #expect(top < current && bottom > target)
        #expect(Placement.heightInstruction(person: p, gravity: Self.pitched(Self.pitch(horizonAt: 0.56)), verticalFOV: 60) == nil,
                "at the hips: right")
    }

    @Test func closePortraitAtEyeLevelIsRight() {
        let p = PlacementTests.person(0.5, 0.7, height: 0.9, feet: false, hips: false)
        let eyes = 0.7 - 2.4 * 0.15
        #expect(Placement.heightInstruction(person: p, gravity: Self.pitched(Self.pitch(horizonAt: eyes)), verticalFOV: 60) == nil)
        let low = Placement.heightInstruction(person: p, gravity: Self.pitched(Self.pitch(horizonAt: 0.9)), verticalFOV: 60)
        #expect(low?.phraseKey == "guide.height.raise")
    }

    @Test func halfLengthWantsTheChest() {
        let pose = PlacementTests.person(0.5, 0.5, feet: false).pose!
        let neck = pose.joints[.neck]!.y, root = pose.joints[.root]!.y
        #expect(abs(Placement.targetHeight(pose, .half)! - (neck + (root - neck) * 0.35)) < 1e-9)
    }

    @Test func heightDoesNotFlicker() {
        let p = PlacementTests.person(0.5, 0.5)
        // 6 % of the person's height above the hips: not shown from nothing, held once shown.
        let y = 0.56 - 0.06 * (0.82 - (0.5 - 0.24 - 0.12 * 5.6 * 0.1))
        let g = Self.pitched(Self.pitch(horizonAt: y))
        #expect(Placement.heightInstruction(person: p, gravity: g, verticalFOV: 60) == nil)
        #expect(Placement.heightInstruction(person: p, gravity: g, verticalFOV: 60, showing: "place.height") != nil)
    }

    @Test func nothingWithoutMotionOrFieldOfViewOrWhenLookingStraightDown() {
        let p = PlacementTests.person(0.5, 0.5)
        #expect(Placement.heightInstruction(person: p, gravity: nil, verticalFOV: 60) == nil)
        #expect(Placement.heightInstruction(person: p, gravity: Self.pitched(15), verticalFOV: nil) == nil)
        #expect(Placement.heightInstruction(person: p, gravity: Self.pitched(80), verticalFOV: 60) == nil)
    }

    @Test func comesBeforeSpotsWithoutAnExample() {
        let p = PlacementTests.person(0.3, 0.5)
        let i = FreeFraming.instruction(gravity: Self.pitched(Self.pitch(horizonAt: 0.26)), subject: p, people: [p], verticalFOV: 60)
        #expect(i?.kind == "place.height")
        let right = FreeFraming.instruction(gravity: Self.pitched(Self.pitch(horizonAt: 0.56)), subject: p, people: [p], verticalFOV: 60)
        #expect(right?.kind == "place.spots")
    }

    @Test func onlyForEyeLevelExamples() {
        let p = PlacementTests.person(0.5, 0.5)
        let people = CompositionGuide.PeopleContext(live: [p], example: [p], gravity: Self.pitched(Self.pitch(horizonAt: 0.26)), verticalFOV: 60)
        let level = CompositionGuide.instruction(live: p, example: p, phoneDownward: 15, exampleAngle: .eyeLevel, people: people)
        #expect(level?.kind == "place.height")
        let unknown = CompositionGuide.instruction(live: p, example: p, phoneDownward: 15, exampleAngle: nil, people: people)
        #expect(unknown == nil)
    }
}
