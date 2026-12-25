import CoreGraphics
import FrameKit
import Foundation

/// Where people stand and how high the phone is held (spec 10). Pure and deterministic; every position is in the
/// 4:5 output frame (0–1, origin top-left), like the rest of the guide.
public enum Placement {
    public struct Thresholds: Sendable {
        /// At most this many spots; an example with more people gets none.
        public var maxPeople = 6
        /// Full length: where the feet go (4–8 % up from the bottom edge) and the least room above the head.
        public var feetLine: CGFloat = 0.94
        public var headroom: CGFloat = 0.05
        /// Close and half length: the eyes on the upper third line.
        public var eyeLine: CGFloat = 1.0 / 3
        /// Group spots stay this far in from the side edges.
        public var edgeMargin: CGFloat = 0.05
        /// A feet ellipse is this many shoulder widths wide, a third of that high; a head ring this many across.
        public var feetWidth: CGFloat = 1.6
        public var headWidth: CGFloat = 1.0
        /// Smallest half-size of a spot, so a far person still has room to stand in it.
        public var minimumRadius: CGFloat = 0.03
        /// Live person's height against the example person's, for a spot to count as filled.
        public var sizeRatio: ClosedRange<CGFloat> = 0.8...1.25
        /// Once filled, a spot empties only past this many times its size (no flicker).
        public var release: CGFloat = 1.3
        /// Camera height off target, in the person's heights: shown past `heightShow`, held until under `heightSettle`.
        public var heightShow: Double = 0.08
        public var heightSettle: Double = 0.05
        /// Pitch (degrees, positive down) inside which the phone is taken as held for a portrait.
        public var portraitPitch: ClosedRange<Double> = -45...45
        /// Camera heights a person can hold a phone at, in the example person's standing height.
        public var reachable: ClosedRange<Double> = -0.1...1.4
        public init() {}
    }

    /// How much of the person is in the frame (spec 10 "Örnek yoksa" table).
    public enum Framing: Sendable, Equatable { case close, half, full }

    public static let allPhraseKeys = ["guide.place.here", "guide.place.missing", "guide.place.turn",
                                       "guide.height.lower", "guide.height.raise"]

    // MARK: - Reading a person

    public static func framing(_ p: BodyPose) -> Framing {
        if p.joints[.leftAnkle] != nil || p.joints[.rightAnkle] != nil { return .full }
        if [.leftHip, .rightHip, .root, .leftKnee, .rightKnee].contains(where: { p.joints[$0] != nil }) { return .half }
        return .close
    }

    /// Which way the body faces, in image terms (−2 left … 0 front … 2 right), from the 2D skeleton (spec 10
    /// "Vücut yönü"): shoulders narrow against the torso as the body turns, and the nose moves off their middle.
    /// Nil when it cannot be told.
    public static func facing(_ p: BodyPose) -> Int? {
        guard let ls = p.joints[.leftShoulder], let rs = p.joints[.rightShoulder] else { return nil }
        let width = abs(ls.x - rs.x), torso = CompositionGuide.torso(p)
        let ratio = width / max(torso, 0.01)
        let middle = (ls.x + rs.x) / 2
        let off = p.joints[.nose].map { ($0.x - middle) / max(width, torso * 0.2) } ?? 0
        if abs(off) <= 0.25, ratio >= 0.5 { return 0 }
        guard abs(off) >= 0.05 else { return nil }
        let side = off > 0 ? 1 : -1
        return ratio < 0.3 ? 2 * side : side
    }

    static func eyes(_ p: BodyPose) -> CGPoint? {
        if let l = p.joints[.leftEye], let r = p.joints[.rightEye] { return CGPoint(x: (l.x + r.x) / 2, y: (l.y + r.y) / 2) }
        return p.joints[.nose] ?? p.joints[.leftEye] ?? p.joints[.rightEye]
    }

    static func feet(_ p: BodyPose) -> CGPoint? {
        let a = [p.joints[.leftAnkle], p.joints[.rightAnkle]].compactMap { $0 }
        guard !a.isEmpty else { return nil }
        return CGPoint(x: a.map(\.x).reduce(0, +) / CGFloat(a.count), y: a.map(\.y).reduce(0, +) / CGFloat(a.count))
    }

    static func point(_ p: BodyPose, _ kind: GuidanceMark.Spot.Kind) -> CGPoint? { kind == .feet ? feet(p) : eyes(p) }

    static func shoulderWidth(_ p: BodyPose) -> CGFloat {
        if let l = p.joints[.leftShoulder], let r = p.joints[.rightShoulder], abs(l.x - r.x) > 0.01 { return abs(l.x - r.x) }
        return CompositionGuide.torso(p) * 0.7
    }

    static func spotSize(_ kind: GuidanceMark.Spot.Kind, shoulders: CGFloat, _ t: Thresholds) -> CGSize {
        switch kind {
        case .feet: let w = shoulders * t.feetWidth; return CGSize(width: w, height: w / 3)
        case .head: let d = shoulders * t.headWidth; return CGSize(width: d, height: d)
        }
    }

    static func inside(_ p: CGPoint, _ spot: GuidanceMark.Spot, scale k: CGFloat, _ t: Thresholds) -> Bool {
        let rx = max(spot.size.width / 2, t.minimumRadius) * k, ry = max(spot.size.height / 2, t.minimumRadius) * k
        let dx = (p.x - spot.center.x) / rx, dy = (p.y - spot.center.y) / ry
        return dx * dx + dy * dy <= 1
    }

    /// People with a skeleton, at most `limit`, the biggest first; then left to right.
    static func people(_ subjects: [Subject], limit: Int) -> [Subject] {
        let posed = subjects.filter { $0.kind == .person && $0.pose != nil }
        return Array(posed.sorted { $0.box.height > $1.box.height }.prefix(limit)).sorted { $0.box.midX < $1.box.midX }
    }

    static func previousFilled(_ previous: GuidanceMark?) -> [Bool] {
        if case .spots(let s, _) = previous { return s.map(\.filled) }
        return []
    }

    // MARK: - Spots from the example (spec 10 "Örnek varsa")

    /// One spot per person in the example. Nil when the example has no people or more than `maxPeople`, or when every
    /// spot is filled.
    public static func exampleSpots(live: [Subject], example: [Subject], previous: GuidanceMark? = nil,
                                    thresholds t: Thresholds = .init()) -> GuidanceInstruction? {
        let posed = example.filter { $0.kind == .person && $0.pose != nil }
        guard (1...t.maxPeople).contains(posed.count) else { return nil }
        let targets = posed.sorted { $0.box.midX < $1.box.midX }
        var spots: [GuidanceMark.Spot] = []
        for person in targets {
            let pose = person.pose!
            let kind: GuidanceMark.Spot.Kind = feet(pose) != nil ? .feet : .head
            guard let at = point(pose, kind) else { return nil }
            spots.append(.init(center: at, size: spotSize(kind, shoulders: shoulderWidth(pose), t), kind: kind, facing: facing(pose)))
        }

        let livePeople = people(live, limit: spots.count)
        let assignment = assign(livePeople.map(\.box.midX), to: spots.map(\.center.x))
        let wasFilled = previousFilled(previous)
        var positionsOK = true
        for (spotIndex, liveIndex) in assignment {
            let person = livePeople[liveIndex], pose = person.pose!, target = targets[spotIndex]
            spots[spotIndex].liveFacing = facing(pose)
            let held = wasFilled.indices.contains(spotIndex) && wasFilled[spotIndex]
            let k = held ? t.release : 1
            let ratio = person.box.height / max(target.box.height, 0.01)
            let range = held ? (t.sizeRatio.lowerBound / t.release)...(t.sizeRatio.upperBound * t.release) : t.sizeRatio
            let placed = point(pose, spots[spotIndex].kind).map { inside($0, spots[spotIndex], scale: k, t) } ?? false
            let sized = range.contains(ratio)
            let turned = spots[spotIndex].facing == nil || spots[spotIndex].liveFacing == nil
                || spots[spotIndex].facing == spots[spotIndex].liveFacing
            if !(placed && sized) { positionsOK = false }
            spots[spotIndex].filled = placed && sized && turned
        }
        if spots.allSatisfy(\.filled) { return nil }
        let phrase = assignment.count < spots.count ? "guide.place.missing" : positionsOK ? "guide.place.turn" : "guide.place.here"
        return GuidanceInstruction(kind: "place.spots", priority: 1, phraseKey: phrase, mark: .spots(spots, suggested: false))
    }

    /// Left-to-right matching: people keep their order, and when there are fewer people than spots, the spots they take
    /// are the ones closest to them in that order. Returns spot index → person index.
    static func assign(_ people: [CGFloat], to spots: [CGFloat]) -> [Int: Int] {
        let n = spots.count, k = min(people.count, n)
        guard k > 0 else { return [:] }
        var best: (cost: CGFloat, pick: [Int])?
        func search(_ start: Int, _ pick: [Int], _ cost: CGFloat) {
            if pick.count == k {
                if best == nil || cost < best!.cost { best = (cost, pick) }
                return
            }
            let next = pick.count
            guard start <= n - (k - next) else { return }
            for s in start...(n - (k - next)) { search(s + 1, pick + [s], cost + abs(spots[s] - people[next])) }
        }
        search(0, [], 0)
        var out: [Int: Int] = [:]
        for (i, s) in best!.pick.enumerated() { out[s] = i }
        return out
    }

    // MARK: - Suggested spots (spec 10 "Örnek yoksa", professional portrait rules)

    /// Spots from portrait rules when there is no example. Nil when nobody is posed or everyone already stands right.
    public static func suggestedSpots(live: [Subject], previous: GuidanceMark? = nil,
                                      thresholds t: Thresholds = .init()) -> GuidanceInstruction? {
        let group = people(live, limit: t.maxPeople)
        guard let main = group.max(by: { $0.box.height < $1.box.height }), let mainPose = main.pose else { return nil }
        let framing = framing(mainPose)
        let kind: GuidanceMark.Spot.Kind = framing == .full ? .feet : .head
        let wasFilled = previousFilled(previous)
        var spots: [GuidanceMark.Spot] = []
        var fits: [Bool] = []

        if group.count == 1 {
            guard let at = point(mainPose, kind) else { return nil }
            let facing = facing(mainPose) ?? 0
            // Room on the side the person looks toward; facing the camera, the middle in a tight frame and the nearest
            // third in a full-length one.
            let x: CGFloat = facing > 0 ? 1.0 / 3 : facing < 0 ? 2.0 / 3
                : framing == .full ? (at.x < 0.5 ? 1.0 / 3 : 2.0 / 3) : 0.5
            var size = spotSize(kind, shoulders: shoulderWidth(mainPose), t)
            var fit = true
            if kind == .feet {
                // Head room: a person too tall for the frame gets a smaller spot (step back).
                let height = at.y - main.box.minY, room = t.feetLine - t.headroom
                if height > room {
                    let k = room / height
                    size = CGSize(width: size.width * k, height: size.height * k)
                    let held = wasFilled.first == true
                    fit = height <= room * (held ? 1.08 : 1.03)
                }
            }
            spots = [.init(center: CGPoint(x: x, y: kind == .feet ? t.feetLine : t.eyeLine), size: size, kind: kind)]
            fits = [fit]
        } else {
            let shoulders = group.map { shoulderWidth($0.pose!) }.reduce(0, +) / CGFloat(group.count)
            let each = spotSize(kind, shoulders: shoulders, t)
            let total = each.width * CGFloat(group.count), room = 1 - 2 * t.edgeMargin
            let k = min(1, room / total)
            let size = CGSize(width: each.width * k, height: each.height * k)
            let y = kind == .feet ? t.feetLine : t.eyeLine
            for i in group.indices {
                let x = 0.5 + (CGFloat(i) - CGFloat(group.count - 1) / 2) * size.width
                spots.append(.init(center: CGPoint(x: x, y: y), size: size, kind: kind))
                // Too wide for the frame: everyone must get smaller, i.e. the phone steps back.
                let held = wasFilled.indices.contains(i) && wasFilled[i]
                fits.append(shoulderWidth(group[i].pose!) <= shoulders * k * (held ? 1.15 : 1.08))
            }
        }

        for i in spots.indices {
            let held = wasFilled.indices.contains(i) && wasFilled[i]
            let pose = group[i].pose!
            let placed = point(pose, kind).map { inside($0, spots[i], scale: held ? t.release : 1, t) } ?? false
            spots[i].filled = placed && fits[i]
        }
        if spots.allSatisfy(\.filled) { return nil }
        return GuidanceInstruction(kind: "place.spots", priority: 1, phraseKey: "guide.place.here", mark: .spots(spots, suggested: true))
    }

    // MARK: - Phone height (spec 10 "Doğru açı")

    /// Camera pitch, degrees below the horizon (negative: looking up). Nil when the reading is not usable.
    public static func pitch(_ g: FreeFraming.Gravity) -> Double? {
        let length = (g.x * g.x + g.y * g.y + g.z * g.z).squareRoot()
        guard length > 0.5 else { return nil }
        return atan2(-g.z, -g.y) * 180 / .pi
    }

    /// Where in the frame things at the camera's own height appear: the horizon line (spec 10 "Ölçüm").
    /// - Parameter verticalFOV: the output frame's vertical field of view, degrees.
    public static func horizon(pitch: Double, verticalFOV: Double) -> Double {
        0.5 - tan(pitch * .pi / 180) / (2 * tan(verticalFOV / 2 * .pi / 180))
    }

    /// The height the camera should be at for this framing: eyes (close), chest (half length), hips (full length).
    static func targetHeight(_ p: BodyPose, _ framing: Framing) -> CGFloat? {
        switch framing {
        case .close:
            return eyes(p).map(\.y)
        case .half:
            guard let neck = p.joints[.neck], let hip = hips(p) else { return eyes(p).map(\.y) }
            return neck.y + (hip - neck.y) * 0.35
        case .full:
            return hips(p)
        }
    }

    static func hips(_ p: BodyPose) -> CGFloat? {
        if let r = p.joints[.root] { return r.y }
        let h = [p.joints[.leftHip], p.joints[.rightHip]].compactMap { $0 }
        return h.isEmpty ? nil : h.map(\.y).reduce(0, +) / CGFloat(h.count)
    }

    /// Rows of the neck and the hips. Nil when the body leans over (about 35° or more): its torso is then no ruler.
    private static func uprightTorso(_ p: BodyPose) -> (neck: CGFloat, hip: CGFloat)? {
        guard let neck = p.joints[.neck], let hip = hips(p), hip - neck.y > 0.02 else { return nil }
        let x = p.joints[.root]?.x ?? [p.joints[.leftHip], p.joints[.rightHip]].compactMap { $0?.x }.reduce(0, +)
            / CGFloat(max(1, [p.joints[.leftHip], p.joints[.rightHip]].compactMap { $0 }.count))
        // The 4:5 frame is narrower than it is high.
        return abs(x - neck.x) * 0.8 <= (hip - neck.y) * 0.7 ? (neck.y, hip) : nil
    }

    /// How high the camera was against a standing person: 0 = the ankles, 1 = the top of the head, more = above it.
    /// Read from the row `horizon` crosses the body at, so distance, lens and phone angle do not matter.
    public static func cameraHeight(_ p: BodyPose, horizon: Double) -> Double? {
        guard let (neck, hip) = uprightTorso(p) else { return nil }
        // An adult's neck and hips stand at about 0.82 and 0.53 of the body's height.
        return 0.53 + 0.29 * (Double(hip) - horizon) / Double(hip - neck)
    }

    /// The row in the live frame that is as high on the live body as the example's horizon is on the example's.
    /// Measured on the torso, which people in any pose and any framing down to the hips share.
    static func exampleHeight(live: BodyPose, example: BodyPose, horizon: Double, _ t: Thresholds) -> CGFloat? {
        guard let height = cameraHeight(example, horizon: horizon), t.reachable.contains(height),
              let (neck, hip) = uprightTorso(live) else { return nil }
        return hip - (hip - neck) * CGFloat((height - 0.53) / 0.29)
    }

    /// "Lower / raise the phone" for the person, or nil when the phone is at the right height.
    /// - Parameters:
    ///   - example: with `exampleHorizon`, the right height is the one the example was shot from; otherwise it comes
    ///     from the portrait rules. When the two bodies cannot be compared, nothing is said.
    ///   - showing: the kind on screen now, so the mark is held until the phone is really there.
    public static func heightInstruction(person: Subject?, gravity: FreeFraming.Gravity?, verticalFOV: Double?,
                                         example: BodyPose? = nil, exampleHorizon: Double? = nil,
                                         showing: String? = nil, thresholds t: Thresholds = .init()) -> GuidanceInstruction? {
        guard let person, person.kind == .person, let pose = person.pose, let g = gravity, let fov = verticalFOV, fov > 1,
              let pitch = pitch(g), t.portraitPitch.contains(pitch) else { return nil }
        let framing = framing(pose)
        let wanted = exampleHorizon.map { horizon in
            example.flatMap { exampleHeight(live: pose, example: $0, horizon: horizon, t) }
        } ?? targetHeight(pose, framing)
        guard let target = wanted else { return nil }
        let top = max(0, person.box.minY)
        let bottom = min(1, framing == .full ? (feet(pose)?.y ?? person.box.maxY) : person.box.maxY)
        let height = bottom - top
        guard height > 0.05 else { return nil }
        let current = horizon(pitch: pitch, verticalFOV: fov)
        let off = (current - Double(target)) / Double(height)
        let limit = showing == "place.height" ? t.heightSettle : t.heightShow
        guard abs(off) > limit else { return nil }
        // The horizon above the target means the camera is higher than it.
        let lower = off < 0
        // An example shot from above the head or near the ground: the notch stays on screen, past the person's end.
        let drawn = min(0.97, max(0.03, Double(target)))
        let x = person.box.maxX + 0.04 <= 0.95 ? person.box.maxX + 0.04 : max(0.05, person.box.minX - 0.04)
        return GuidanceInstruction(kind: "place.height", direction: lower ? .down : .up, priority: 0,
                                   phraseKey: lower ? "guide.height.lower" : "guide.height.raise",
                                   mark: .height(x: Double(x), top: min(Double(top), drawn), bottom: max(Double(bottom), drawn),
                                                 current: current, target: drawn))
    }
}
