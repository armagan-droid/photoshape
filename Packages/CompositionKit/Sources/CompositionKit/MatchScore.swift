import CoreGraphics
import FrameKit
import Foundation

/// How close the live shot is to the example, 0…1 (spec 08 Hikâye 3, FR-003): the ring around the shutter and the
/// notes under "Örnek ve seninki". Built from the same measurements and thresholds as `CompositionGuide`, so it
/// agrees with it: every part is measured in its own guidance threshold (1 = at the threshold), and a part exactly
/// at its threshold scores 0.85. The overall value is the weakest part's, so it is ≥ 0.85 exactly when no guidance
/// is shown and falls below as soon as any is (SC-002). Color is not a part: the app matches it itself.
public struct MatchScore: Equatable, Sendable {
    public enum Part: String, CaseIterable, Sendable {
        case angle, framing, pose, light
    }

    /// 0…1; 0 when there is no subject to compare.
    public let overall: Double
    /// Only the parts that could be measured.
    public let parts: [Part: Double]
    /// The part furthest from the example, when it is not good enough (below 0.85).
    public var weakest: Part? {
        guard let (part, value) = parts.min(by: { $0.value < $1.value }), value < Self.good else { return nil }
        return part
    }

    public static let good = 0.85
    public static let none = MatchScore(overall: 0, parts: [:])

    public init(overall: Double, parts: [Part: Double]) {
        self.overall = overall
        self.parts = parts
    }

    /// Score for a difference measured in thresholds: 1 at no difference, 0.85 at the threshold, falling smoothly.
    static func value(_ excess: CGFloat) -> Double {
        let x = Double(max(0, excess))
        return 1 / (1 + 0.176 * x * x)
    }

    public static func measure(live: Subject?, example: Subject, light: CompositionGuide.LightContext? = nil,
                               phoneDownward: Double? = nil, exampleAngle: ShotAngle? = nil,
                               thresholds t: CompositionGuide.Thresholds = .init()) -> MatchScore {
        guard let live, live.kind == example.kind || example.kind == .object else { return .none }
        var parts: [Part: Double] = [:]

        if let excess = angleExcess(downward: phoneDownward, example: exampleAngle) { parts[.angle] = value(excess) }

        let ratio = live.box.height / max(example.box.height, 0.01)
        let sizeExcess = ratio < 1 ? (1 - ratio) / (1 - t.size.lowerBound) : (ratio - 1) / (t.size.upperBound - 1)
        let dx = abs(live.box.midX - example.box.midX), dy = abs(live.box.midY - example.box.midY)
        parts[.framing] = value(max(sizeExcess, max(dx, dy) / t.offset))

        if example.kind == .person, let a = live.pose, let b = example.pose {
            let differences = CompositionGuide.poseDifferences(live: a, example: b, thresholds: t)
            if let worst = differences.map(\.score).max() { parts[.pose] = value(worst) }
        }

        if let light, light.live != nil || light.isDim {
            // Problems of the place (backlit, dim) weigh more than the side the light comes from.
            if CompositionGuide.lightProblem(light) != nil { parts[.light] = value(1.6) }
            else if CompositionGuide.lightDirection(light) != nil { parts[.light] = value(1.3) }
            else if light.example != nil { parts[.light] = 1 }
        }

        return MatchScore(overall: parts.values.min() ?? 0, parts: parts)
    }

    /// The phone's angle against the range the example wants (`PhoneTilt`), in thresholds of 15°: inside the range
    /// it grows toward 1 at the edge, outside it is past 1. Nil without motion data or a confident example angle.
    static func angleExcess(downward: Double?, example: ShotAngle?) -> CGFloat? {
        guard let a = downward, let example else { return nil }
        let step = 15.0
        // Distance inside (positive) or outside (negative) the nearest edge of the wanted range.
        let inside: Double
        switch example {
        case .topDown: inside = a - PhoneTilt.topDownAtLeast
        case .angled: inside = min(a - PhoneTilt.angledFrom, PhoneTilt.angledUpTo - a)
        case .eyeLevel: inside = PhoneTilt.eyeLevelUpTo - a
        }
        return CGFloat(inside >= 0 ? max(0, 1 - inside / step) : 1 - inside / step)
    }

    /// Short notes for the review (spec 08 Hikâye 4.1): parts that held, then the one that was furthest off.
    public var notes: [String] {
        var keys = Part.allCases.filter { (parts[$0] ?? 0) >= Self.good }.map { "match.\($0.rawValue).ok" }
        if let weakest { keys = Array(keys.prefix(2)) + ["match.\(weakest.rawValue).off"] }
        return Array(keys.prefix(3))
    }

    public static var allPhraseKeys: [String] {
        Part.allCases.flatMap { ["match.\($0.rawValue).ok", "match.\($0.rawValue).off"] }
    }
}
