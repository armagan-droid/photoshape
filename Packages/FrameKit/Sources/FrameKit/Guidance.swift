import CoreGraphics
import Foundation

/// What is drawn over the preview for an instruction (Constitution 2.3.0, spec 09). Positions are normalized to the
/// output frame (0–1, origin top-left); angles are degrees. The brain computes the geometry; the screen only draws it.
public enum GuidanceMark: Sendable, Hashable {
    public enum Side: String, Sendable, Hashable { case top, bottom, left, right }
    public enum Light: Sendable, Hashable { case from(Side), backlit, dim }

    /// The phone leans sideways by `roll` (positive: turned clockwise); a line tilted by it, targets level.
    case level(roll: Double)
    /// Looking down but not flat: how far off flat along the screen's x and y.
    case flat(dx: Double, dy: Double)
    /// Up/down angle against a target: positive means the phone should look further down.
    case pitch(delta: Double)
    /// The subject is cut at this edge, over this span along it.
    case edge(Side, from: Double, to: Double)
    /// Corner brackets where the subject should end up (closer, farther, too small).
    case size(target: CGRect)
    /// Corner brackets where the subject belongs when it is not in the frame.
    case target(CGRect)
    /// The subject's middle and where it should go (turn the phone).
    case move(from: CGPoint, to: CGPoint)
    /// A limb's end and where it should go (pose).
    case limb(from: CGPoint, to: CGPoint)
    /// The frame edge crosses a joint at `at` (along the edge); `safe` is where to cut instead (across the edge).
    case joint(Side, at: Double, safe: Double)
    case light(Light)
    /// Where people should stand (spec 10): one spot per person, at most 6, read as one mark. `suggested` spots come
    /// from portrait rules (drawn dashed); the others from the example.
    case spots([Spot], suggested: Bool)
    /// The phone's height against the person (spec 10): a rail beside them at `x` from `top` to `bottom`, the height the
    /// camera is at now (`current`) and where it should be (`target`). All in frame coordinates.
    case height(x: Double, top: Double, bottom: Double, current: Double, target: Double)

    /// One person's place (spec 10).
    public struct Spot: Sendable, Hashable {
        /// Feet: an ellipse on the ground where the feet go. Head: a ring where the eyes go.
        public enum Kind: String, Sendable, Hashable { case feet, head }
        public var center: CGPoint
        /// Width and height of the ellipse (or ring).
        public var size: CGSize
        public var kind: Kind
        /// The person matched to this spot stands in it.
        public var filled: Bool
        /// Which way the example's person faces, in image terms: −2 left, −1 three-quarter left, 0 front, 1, 2 right.
        public var facing: Int?
        /// Which way the matched live person faces, same scale.
        public var liveFacing: Int?
        public init(center: CGPoint, size: CGSize, kind: Kind, filled: Bool = false, facing: Int? = nil, liveFacing: Int? = nil) {
            self.center = center; self.size = size; self.kind = kind; self.filled = filled; self.facing = facing; self.liveFacing = liveFacing
        }
    }
}


/// One instruction to the user (docs/ortak-kamera-paketi.md). Shared with GymSpot: nothing photoshape-specific.
public struct GuidanceInstruction: Sendable, Hashable {
    public enum Direction: String, Sendable, Hashable {
        case left, right, up, down, closer, farther
    }

    /// Stable code, e.g. "frame.closer" or "pose.leftArm.up". New kinds are added as data.
    public var kind: String
    public var direction: Direction?
    /// Lower is more important.
    public var priority: Int
    /// Localization key of the short sentence: read by VoiceOver, shown only when there is no mark.
    public var phraseKey: String
    /// What to draw; nil when the instruction can only be said.
    public var mark: GuidanceMark?

    public init(kind: String, direction: Direction? = nil, priority: Int, phraseKey: String, mark: GuidanceMark? = nil) {
        self.kind = kind; self.direction = direction; self.priority = priority; self.phraseKey = phraseKey; self.mark = mark
    }

    /// The same instruction with a mark.
    public func marked(_ mark: GuidanceMark?) -> GuidanceInstruction {
        var copy = self; copy.mark = mark; return copy
    }
}

/// Decides what is actually on screen from a stream of raw candidates (spec 04 FR-008, FR-K4):
/// one instruction at a time, shown at least `minimumDisplay`, no flicker at threshold values,
/// and no nagging: an instruction that stays unresolved for `nagLimit` is hidden for `quietPeriod`.
/// Time is passed in, so the rules are tested with a simulated clock.
/// Instructions are told apart by `kind`: a mark that moves with the scene is the same instruction, shown with its
/// latest geometry.
public struct GuidanceStabilizer: Sendable {
    public var minimumDisplay: TimeInterval = 1.0
    /// A change (to another instruction or to "ready") must persist this long before it is shown.
    public var settle: TimeInterval = 0.35
    public var nagLimit: TimeInterval = 8
    public var quietPeriod: TimeInterval = 20

    public private(set) var shown: GuidanceInstruction?
    private var shownSince: TimeInterval = -.infinity
    private var pending: GuidanceInstruction?
    private var pendingSince: TimeInterval = 0
    private var pendingIsSet = false
    private var quietUntil: [String: TimeInterval] = [:]

    public init() {}

    /// Feed the latest raw candidate (nil = nothing to correct). Returns what should be displayed.
    @discardableResult
    public mutating func update(candidate raw: GuidanceInstruction?, at now: TimeInterval) -> GuidanceInstruction? {
        var candidate = raw
        if let c = candidate, let until = quietUntil[c.kind], now < until { candidate = nil }

        if candidate?.kind == shown?.kind {
            pendingIsSet = false
            if candidate != nil { shown = candidate }
            if let s = shown, now - shownSince >= nagLimit {
                quietUntil[s.kind] = now + quietPeriod
                shown = nil
                shownSince = now
            }
            return shown
        }

        // Something different is wanted. Wait until it has settled.
        if !pendingIsSet || pending?.kind != candidate?.kind {
            pending = candidate
            pendingSince = now
            pendingIsSet = true
            return shown
        }
        pending = candidate
        guard now - pendingSince >= settle else { return shown }
        // Never cut an instruction short.
        if shown != nil, now - shownSince < minimumDisplay { return shown }
        shown = candidate
        shownSince = now
        pendingIsSet = false
        return shown
    }
}
