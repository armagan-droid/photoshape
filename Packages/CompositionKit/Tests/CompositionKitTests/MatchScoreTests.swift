import CoreGraphics
import Testing
@testable import CompositionKit

@Suite("Match score (spec 08 Hikâye 3, FR-003, SC-002, SC-003)")
struct MatchScoreTests {
    static let example = Poses.subject(Poses.person())

    static func moved(_ s: Subject, dx: CGFloat = 0, dy: CGFloat = 0, scale: CGFloat = 1) -> Subject {
        let b = s.box
        let h = b.height * scale, w = b.width * scale
        return Subject(kind: s.kind, box: CGRect(x: b.midX + dx - w / 2, y: b.midY + dy - h / 2, width: w, height: h), pose: nil)
    }

    @Test func noSubjectIsZero() {
        #expect(MatchScore.measure(live: nil, example: Self.example) == .none)
        let object = Subject(kind: .object, box: CGRect(x: 0.3, y: 0.3, width: 0.4, height: 0.4))
        #expect(MatchScore.measure(live: object, example: Self.example).overall == 0, "a person example needs a person")
    }

    @Test func sameShotIsFull() {
        let score = MatchScore.measure(live: Self.example, example: Self.example)
        #expect(score.overall > 0.999)
        #expect(score.weakest == nil)
        #expect(score.parts.keys.sorted { $0.rawValue < $1.rawValue } == [.framing, .pose])
    }

    @Test func valueIsPointEightFiveAtTheThreshold() {
        #expect(MatchScore.value(1) >= 0.85 && MatchScore.value(1) < 0.851)
        #expect(MatchScore.value(1.01) < 0.85)
        #expect(MatchScore.value(0) == 1)
    }

    /// SC-002: on a grid of synthetic shots, the score agrees with the guide everywhere.
    @Test func agreesWithTheGuide() {
        let object = Subject(kind: .object, box: CGRect(x: 0.35, y: 0.35, width: 0.3, height: 0.3))
        var checked = 0
        for example in [Self.example, object] {
            for dx in stride(from: -0.2, through: 0.2, by: 0.05) {
                for dy in stride(from: -0.15, through: 0.15, by: 0.05) {
                    for scale in [0.6, 0.8, 0.9, 1.0, 1.1, 1.3] {
                        var live = Self.moved(example, dx: dx, dy: dy, scale: scale)
                        if example.kind == .person { live = Subject(kind: .person, box: live.box, pose: example.pose) }
                        for (downward, angle) in [(nil, nil), (85.0, ShotAngle.topDown), (40.0, ShotAngle.topDown), (10.0, ShotAngle.eyeLevel)] as [(Double?, ShotAngle?)] {
                            let guide = CompositionGuide.instruction(live: live, example: example, phoneDownward: downward, exampleAngle: angle)
                            let score = MatchScore.measure(live: live, example: example, phoneDownward: downward, exampleAngle: angle)
                            if guide == nil {
                                #expect(score.overall >= MatchScore.good, "ready but \(score) dx \(dx) dy \(dy) scale \(scale)")
                            } else {
                                #expect(score.overall < MatchScore.good, "\(guide!.kind) but \(score)")
                            }
                            checked += 1
                        }
                    }
                }
            }
        }
        #expect(checked > 1000)
    }

    @Test func poseDifferencesLowerTheScore() {
        let live = Poses.subject(Poses.person(leftArm: 150))
        let score = MatchScore.measure(live: live, example: Self.example)
        #expect(score.weakest == .pose)
        #expect(CompositionGuide.instruction(live: live, example: Self.example)?.kind.hasPrefix("pose.") == true)
    }

    /// SC-003: walking toward the example's place and size never lowers the score.
    @Test func approachingNeverLowersTheScore() {
        var last = -1.0
        for step in 0...20 {
            let t = CGFloat(step) / 20
            let live = Self.moved(Self.example, dx: 0.3 * (1 - t), dy: -0.2 * (1 - t), scale: 0.5 + 0.5 * t)
            let score = MatchScore.measure(live: Subject(kind: .person, box: live.box, pose: Self.example.pose), example: Self.example)
            #expect(score.overall >= last - 1e-9, "step \(step)")
            last = score.overall
        }
        #expect(last > 0.999)
    }

    @Test func angleIsMeasuredAgainstTheWantedRange() {
        #expect(MatchScore.angleExcess(downward: 90, example: .topDown) == 0)
        #expect(MatchScore.angleExcess(downward: 60, example: .topDown) == 1)
        #expect(MatchScore.angleExcess(downward: 45, example: .topDown) == 2)
        #expect(MatchScore.angleExcess(downward: 45, example: .angled) == 0)
        #expect(MatchScore.angleExcess(downward: nil, example: .topDown) == nil)
        let score = MatchScore.measure(live: Self.example, example: Self.example, phoneDownward: 20, exampleAngle: .topDown)
        #expect(score.weakest == .angle)
    }

    @Test func notesNameWhatHeldAndTheWeakestPart() {
        let held = MatchScore(overall: 0.9, parts: [.angle: 0.95, .framing: 0.9, .pose: 0.88, .light: 1])
        #expect(held.notes == ["match.angle.ok", "match.framing.ok", "match.pose.ok"])
        let off = MatchScore(overall: 0.6, parts: [.angle: 0.95, .framing: 0.6, .light: 1])
        #expect(off.notes == ["match.angle.ok", "match.light.ok", "match.framing.off"])
        #expect(MatchScore.none.notes == [])
    }
}
