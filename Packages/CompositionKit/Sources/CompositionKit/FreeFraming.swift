import CoreGraphics
import FrameKit
import Foundation

/// Framing without an example (spec 09): only mistakes that are mistakes in every photo, each shown as a mark.
/// Pure and deterministic; the input is the gravity vector and the live subject in output-frame coordinates.
public enum FreeFraming {
    public struct Thresholds: Sendable {
        /// Sideways lean shown between these (degrees). Past the upper one the lean is taken as intended.
        public var level: ClosedRange<Double> = 2...10
        /// Off flat when looking down, shown between these (degrees).
        public var flat: ClosedRange<Double> = 2...20
        /// Once a level/flat mark is up, it stays until the phone is this close (no flicker at the threshold).
        public var settled: Double = 1.5
        /// A box edge this close to the frame edge touches it.
        public var edgeTouch: CGFloat = 0.01
        /// An object smaller than this share of the frame is lost in it; the brackets open to `targetArea`.
        public var smallArea: CGFloat = 0.06
        public var targetArea: CGFloat = 0.20
        /// A joint this close to a frame edge (share of the frame) is being cut through.
        public var jointBand: CGFloat = 0.03
        public init() {}
    }

    public struct Gravity: Sendable, Hashable {
        public var x, y, z: Double
        public init(x: Double, y: Double, z: Double) { self.x = x; self.y = y; self.z = z }
    }

    /// - Parameters:
    ///   - showing: the instruction on screen now, so a mark is held until the mistake is really gone.
    ///   - people: every person in the frame (spec 10); the main subject alone when empty.
    ///   - verticalFOV: the output frame's vertical field of view, degrees, for the phone-height mark (spec 10).
    ///   - includeJoints: the person-cut mark (Hikâye 5, P2).
    public static func instruction(gravity: Gravity?, subject: Subject?, showing: GuidanceInstruction? = nil,
                                   people: [Subject] = [], verticalFOV: Double? = nil, includeJoints: Bool = true,
                                   thresholds t: Thresholds = .init(), placement: Placement.Thresholds = .init()) -> GuidanceInstruction? {
        if let g = gravity, let tilt = tiltInstruction(g, showing: showing?.kind, t) { return tilt }
        guard let subject else { return nil }
        switch subject.kind {
        case .object:
            if let edge = edgeInstruction(subject.box, t) { return edge }
            return sizeInstruction(subject.box, t)
        case .person:
            // Spec 10: the phone's height, then where people stand (suggestions), then cuts at joints.
            if let height = Placement.heightInstruction(person: subject, gravity: gravity, verticalFOV: verticalFOV,
                                                        showing: showing?.kind, thresholds: placement) { return height }
            if let spots = Placement.suggestedSpots(live: people.isEmpty ? [subject] : people, previous: showing?.mark,
                                                    thresholds: placement) { return spots }
            guard includeJoints, let pose = subject.pose else { return nil }
            return jointInstruction(pose, t)
        }
    }

    /// Every sentence a mark here can be read with (VoiceOver; checked against the String Catalog).
    public static let allPhraseKeys = ["guide.free.level", "guide.free.flat", "guide.farther", "guide.closer", "guide.free.joint"]
        + Placement.allPhraseKeys

    // MARK: - Hikâye 1, 2

    static func tiltInstruction(_ g: Gravity, showing: String?, _ t: Thresholds) -> GuidanceInstruction? {
        let downward = PhoneTilt.downwardAngle(gravityX: g.x, y: g.y, z: g.z)
        if let d = downward, d >= 90 - t.flat.upperBound, let off = PhoneTilt.flatOffset(gravityX: g.x, y: g.y, z: g.z) {
            let size = hypot(off.dx, off.dy)
            let lower = showing == "free.flat" ? t.settled : t.flat.lowerBound
            guard size > lower, size <= t.flat.upperBound else { return nil }
            return GuidanceInstruction(kind: "free.flat", priority: 0, phraseKey: "guide.free.flat", mark: .flat(dx: off.dx, dy: off.dy))
        }
        guard let roll = PhoneTilt.roll(gravityX: g.x, y: g.y, z: g.z) else { return nil }
        let lower = showing == "free.level" ? t.settled : t.level.lowerBound
        guard abs(roll) > lower, abs(roll) <= t.level.upperBound else { return nil }
        return GuidanceInstruction(kind: "free.level", priority: 0, phraseKey: "guide.free.level", mark: .level(roll: roll))
    }

    // MARK: - Hikâye 3, 4

    static func edgeInstruction(_ box: CGRect, _ t: Thresholds) -> GuidanceInstruction? {
        let left = box.minX <= t.edgeTouch, right = box.maxX >= 1 - t.edgeTouch
        let top = box.minY <= t.edgeTouch, bottom = box.maxY >= 1 - t.edgeTouch
        // Touching two opposite edges is a close-up that fills the frame on purpose (Hikâye 3.2).
        guard !(left && right), !(top && bottom) else { return nil }
        let clampX = (Double(max(0, box.minX)), Double(min(1, box.maxX)))
        let clampY = (Double(max(0, box.minY)), Double(min(1, box.maxY)))
        // Where several edges touch (a corner), the one the subject runs furthest past is named.
        let candidates: [(GuidanceMark.Side, CGFloat, (Double, Double))] = [
            (.left, left ? -box.minX : -.infinity, clampY), (.right, right ? box.maxX - 1 : -.infinity, clampY),
            (.top, top ? -box.minY : -.infinity, clampX), (.bottom, bottom ? box.maxY - 1 : -.infinity, clampX),
        ]
        guard let cut = candidates.filter({ $0.1 > -.infinity }).max(by: { $0.1 < $1.1 }) else { return nil }
        return GuidanceInstruction(kind: "free.cut", direction: .farther, priority: 1, phraseKey: "guide.farther",
                                   mark: .edge(cut.0, from: cut.2.0, to: cut.2.1))
    }

    static func sizeInstruction(_ box: CGRect, _ t: Thresholds) -> GuidanceInstruction? {
        let area = box.width * box.height
        guard area > 0, area < t.smallArea else { return nil }
        let grow = (t.targetArea / area).squareRoot()
        var w = box.width * grow, h = box.height * grow
        // Keep the brackets inside the frame.
        let fit = min(1, 1 / max(w, h)); w *= fit; h *= fit
        let x = min(max(box.midX - w / 2, 0), 1 - w), y = min(max(box.midY - h / 2, 0), 1 - h)
        return GuidanceInstruction(kind: "free.small", direction: .closer, priority: 2, phraseKey: "guide.closer",
                                   mark: .size(target: CGRect(x: x, y: y, width: w, height: h)))
    }

    // MARK: - Hikâye 5

    /// Joints a frame should not cut through, each with the joint toward the body (the safe cut is halfway).
    static let cutJoints: [(joint: Joint, inward: Joint)] = [
        (.leftKnee, .leftHip), (.rightKnee, .rightHip), (.leftAnkle, .leftKnee), (.rightAnkle, .rightKnee),
        (.leftElbow, .leftShoulder), (.rightElbow, .rightShoulder), (.leftWrist, .leftElbow), (.rightWrist, .rightElbow),
    ]

    static func jointInstruction(_ pose: BodyPose, _ t: Thresholds) -> GuidanceInstruction? {
        var best: (distance: CGFloat, mark: GuidanceMark)?
        for (joint, inward) in cutJoints {
            guard let p = pose.joints[joint], let q = pose.joints[inward] else { continue }
            // The top edge is left out: cutting above the head can be right in a close portrait (Hikâye 5.3).
            let edges: [(GuidanceMark.Side, CGFloat, Double, Double)] = [
                (.bottom, abs(1 - p.y), Double(p.x), Double((p.y + q.y) / 2)),
                (.left, abs(p.x), Double(p.y), Double((p.x + q.x) / 2)),
                (.right, abs(1 - p.x), Double(p.y), Double((p.x + q.x) / 2)),
            ]
            for (side, distance, at, safe) in edges where distance < t.jointBand {
                if best == nil || distance < best!.distance { best = (distance, .joint(side, at: at, safe: safe)) }
            }
        }
        guard let best else { return nil }
        return GuidanceInstruction(kind: "free.joint", priority: 3, phraseKey: "guide.free.joint", mark: best.mark)
    }
}
