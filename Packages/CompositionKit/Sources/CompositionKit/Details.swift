import CoreGraphics
import Foundation
import LookKit

/// What Vision found in the example beyond the subject (spec 11), as plain values. Stored with the example, so the
/// card can be built again without the photo. Every field is optional: what was not found is simply absent.
public struct ExampleDetails: Codable, Sendable, Hashable {
    public struct Face: Codable, Sendable, Hashable {
        /// Normalized, origin top-left.
        public var box: CGRect
        /// Turn of the face away from the camera, radians: positive toward the image's right. With a
        /// skeleton the side comes from the nose; the sign is used only for a face without one.
        public var yaw: Double?
        public init(box: CGRect, yaw: Double? = nil) { self.box = box; self.yaw = yaw }
    }

    /// Faces, largest first.
    public var faces: [Face]
    /// Lean of the horizon in the image, degrees; nil when no horizon was found.
    public var horizonAngle: Double?
    /// Scene classification: identifier → confidence, only the identifiers the reading uses (`DetailReader.usedLabels`).
    public var labels: [String: Double]
    /// Classification of the subject's box alone (sharper for small subjects).
    public var subjectLabels: [String: Double]
    /// (right − left) / (right + left) brightness of the largest face, as seen in the image. Nil without a usable face.
    public var faceBalance: Double?
    /// Local detail (edge energy) inside and outside the subject. Nil when it could not be measured.
    public var subjectSharpness: Double?
    public var backgroundSharpness: Double?
    /// Image width / height, for geometry in real proportions.
    public var aspect: Double

    public init(faces: [Face] = [], horizonAngle: Double? = nil, labels: [String: Double] = [:], subjectLabels: [String: Double] = [:],
                faceBalance: Double? = nil, subjectSharpness: Double? = nil, backgroundSharpness: Double? = nil, aspect: Double = 0.8) {
        self.faces = faces; self.horizonAngle = horizonAngle; self.labels = labels; self.subjectLabels = subjectLabels
        self.faceBalance = faceBalance; self.subjectSharpness = subjectSharpness; self.backgroundSharpness = backgroundSharpness
        self.aspect = aspect
    }
}

/// Spec 11 readings. Pure and deterministic; each returns nil when it is not sure (FR-004).
public enum DetailReader {
    public enum Posture: String, Sendable, CaseIterable { case standing, sitting }
    public enum Gaze: String, Sendable, CaseIterable { case camera, left, right }
    public enum EyePlace: String, Sendable, CaseIterable { case upperThird, middle }
    public enum ShotHeight: String, Sendable, CaseIterable { case knee, waist, eye, above }
    /// The app's lens buttons (spec 01): same raw values as `CaptureKit.LensKind`.
    public enum Lens: String, Sendable, CaseIterable { case wide, normal, close }
    public enum Distance: Sendable, Hashable {
        case veryClose, steps(Int), far
        public var key: String {
            switch self { case .veryClose: "veryClose"; case .steps(let n): "\(n)"; case .far: "far" }
        }
        public static var allKeys: [String] { ["veryClose"] + (1...maxSteps).map(String.init) + ["far"] }
    }
    public enum LightType: String, Sendable, CaseIterable { case golden, window, overcast, night, flash }
    public enum FaceLight: String, Sendable, CaseIterable { case left, right, deep }
    public enum Name: String, Sendable, CaseIterable {
        case cup, drink, food, dessert, bread, flower, plant, dog, cat, book, building, landscape, sea, car
    }

    // MARK: Thresholds (initial; tuned on the test set like spec 05's)

    static let maxSteps = 8
    static let metersPerStep = 0.75
    static let maxPeopleCounted = 6

    // MARK: - People

    /// The people the card talks about: the foreground (spec 10 filter), left to right.
    public static func people(_ all: [Subject]) -> [Subject] {
        SubjectDetector.foreground(all.filter { $0.kind == .person })
    }

    /// The person the card describes in detail: the tallest.
    static func main(_ people: [Subject]) -> Subject? { people.max { $0.box.height < $1.box.height } }

    /// A face this tall (share of the frame) is a portrait even when no skeleton was found; smaller lone faces may be
    /// someone behind the cup.
    static let portraitFace: CGFloat = 0.15
    /// From here on the frame can only hold head and shoulders.
    static let closeFace: CGFloat = 0.2

    /// The face that belongs to this skeleton: the one around its head joints.
    static func face(of person: Subject, in faces: [ExampleDetails.Face]) -> ExampleDetails.Face? {
        guard let pose = person.pose else { return faces.first { person.box.contains(CGPoint(x: $0.box.midX, y: $0.box.midY)) } }
        let head = [Joint.nose, .leftEye, .rightEye].compactMap { pose.joints[$0] }
        if !head.isEmpty {
            return faces.first { f in
                let near = f.box.insetBy(dx: -f.box.width * 0.2, dy: -f.box.height * 0.2)
                return head.contains(where: near.contains)
            }
        }
        // No head joints: the face over the shoulders, inside the skeleton's width.
        let above = person.box.insetBy(dx: 0, dy: -person.box.height * 0.3)
        return faces.first { above.contains(CGPoint(x: $0.box.midX, y: $0.box.midY)) }
    }

    /// Faces no skeleton claims: people Vision saw only by the face (a close portrait, a friend half hidden behind
    /// the other). Much smaller faces are in the background, like small bodies (spec 10).
    static func facesAlone(_ faces: [ExampleDetails.Face], bodies: [Subject]) -> [ExampleDetails.Face] {
        var left = faces, claimed: [ExampleDetails.Face] = []
        for body in bodies {
            if let f = face(of: body, in: left) { claimed.append(f); left.removeAll { $0 == f } }
        }
        let reference: CGFloat
        if let main = main(bodies) {
            // Without a visible face of its own (turned away) a body's face would be about 1/12 of its height.
            reference = claimed.map(\.box.height).max() ?? main.box.height / 12
        } else {
            guard let largest = left.map(\.box.height).max(), largest >= portraitFace else { return [] }
            reference = largest
        }
        return left.filter { $0.box.height >= reference * SubjectDetector.backgroundShare }
    }

    /// Head and shoulders around a lone face, down to the bottom of the frame at most.
    static func portrait(_ f: ExampleDetails.Face) -> Subject {
        let b = f.box
        let box = CGRect(x: b.midX - b.width * 1.25, y: b.minY - b.height * 0.3, width: b.width * 2.5, height: b.height * 3)
        return Subject(kind: .person, box: box.intersection(CGRect(x: 0, y: 0, width: 1, height: 1)))
    }

    /// The example shows a person, by skeleton or by a portrait-size face: skin stays out of its colors.
    public static func showsPerson(subject: Subject?, details: ExampleDetails?) -> Bool {
        subject?.kind == .person || !facesAlone(details?.faces ?? [], bodies: []).isEmpty
    }

    /// Standing or sitting, from the thigh: upright and as long as the shin when standing; level or foreshortened
    /// when sitting. Nil without hip and knee.
    public static func posture(_ p: BodyPose, aspect: Double) -> Posture? {
        func side(_ hip: Joint, _ knee: Joint, _ ankle: Joint) -> (vertical: Double, ratio: Double?)? {
            guard let h = p.joints[hip], let k = p.joints[knee] else { return nil }
            let tx = Double(k.x - h.x) * aspect, ty = Double(k.y - h.y)
            let thigh = hypot(tx, ty)
            guard thigh > 0.01 else { return nil }
            let shin = p.joints[ankle].map { a in hypot(Double(a.x - k.x) * aspect, Double(a.y - k.y)) }
            return (ty / thigh, shin.flatMap { $0 > 0.01 ? thigh / $0 : nil })
        }
        let sides = [side(.leftHip, .leftKnee, .leftAnkle), side(.rightHip, .rightKnee, .rightAnkle)].compactMap { $0 }
        guard !sides.isEmpty else { return nil }
        let vertical = sides.map(\.vertical).reduce(0, +) / Double(sides.count)
        let ratios = sides.compactMap(\.ratio)
        let ratio = ratios.isEmpty ? nil : ratios.reduce(0, +) / Double(ratios.count)
        if vertical < 0.5 || (ratio ?? 1) < 0.55 { return .sitting }
        if vertical > 0.85, (ratio ?? 1) > 0.7 { return .standing }
        return nil
    }

    /// Where the person looks: at the camera when the face is barely turned, else the side the nose points to.
    public static func gaze(face: ExampleDetails.Face, pose: BodyPose?) -> Gaze? {
        if let yaw = face.yaw, abs(yaw) < 15 * .pi / 180 { return .camera }
        guard let pose else { return face.yaw.map { $0 < 0 ? .left : .right } }
        guard let nose = pose.joints[.nose], face.box.width > 0 else { return nil }
        let off = (nose.x - face.box.midX) / face.box.width
        if abs(off) < 0.12 { return face.yaw == nil ? .camera : nil }
        return off < 0 ? .left : .right
    }

    /// Eyes on the upper third line or in the middle; elsewhere nothing is said.
    public static func eyes(_ p: BodyPose) -> EyePlace? {
        guard let e = Placement.eyes(p) else { return nil }
        if abs(e.y - 1.0 / 3) <= 0.05 { return .upperThird }
        if abs(e.y - 0.5) <= 0.04 { return .middle }
        return nil
    }

    /// Camera height against a standing, whole-body person, from how the legs foreshorten against the torso:
    /// seen from above the legs look short, from below long. Gaps between the classes stay unread (FR-004).
    public static func shotHeight(_ p: BodyPose, aspect: Double) -> ShotHeight? {
        guard Placement.framing(p) == .full, posture(p, aspect: aspect) == .standing,
              let neck = p.joints[.neck] else { return nil }
        func len(_ a: CGPoint, _ b: CGPoint) -> Double { hypot(Double(a.x - b.x) * aspect, Double(a.y - b.y)) }
        let hips = [p.joints[.leftHip], p.joints[.rightHip]].compactMap { $0 }
        let ankles = [p.joints[.leftAnkle], p.joints[.rightAnkle]].compactMap { $0 }
        guard !hips.isEmpty, !ankles.isEmpty else { return nil }
        let hip = CGPoint(x: hips.map(\.x).reduce(0, +) / CGFloat(hips.count), y: hips.map(\.y).reduce(0, +) / CGFloat(hips.count))
        let ankle = CGPoint(x: ankles.map(\.x).reduce(0, +) / CGFloat(ankles.count), y: ankles.map(\.y).reduce(0, +) / CGFloat(ankles.count))
        let torso = len(neck, hip)
        guard torso > 0.02 else { return nil }
        let ratio = len(hip, ankle) / torso
        switch ratio {
        case 1.85...: return .knee
        case 1.6..<1.8: return .waist
        case 1.35..<1.55: return .eye
        case ..<1.25: return .above
        default: return nil
        }
    }

    /// Whether the height read from the legs fits the measured horizon; true without a measurement.
    static func agrees(_ h: ShotHeight, pose: BodyPose, horizon: Double?) -> Bool {
        guard let horizon, let measured = Placement.cameraHeight(pose, horizon: horizon) else { return true }
        return switch h {
        case .knee: measured < 0.5
        case .waist: (0.35...0.8).contains(measured)
        case .eye: (0.75...1.15).contains(measured)
        case .above: measured > 0.95
        }
    }

    // MARK: - Lens and distance

    /// The lens button the example's focal length is closest to. Nil without camera data or for the front camera,
    /// which the app does not use (spec 11 "Uç durumlar").
    public static func lens(_ s: ExampleSettings?) -> Lens? {
        guard let s, s.isFrontCamera != true, let f = s.focalLength35 else { return nil }
        return f < 20 ? .wide : f < 35 ? .normal : .close
    }

    /// Camera-to-person distance in meters, from the person's size in the frame, a typical body size and the lens's
    /// field of view. Nil without a 35 mm focal length (screenshots) or a measurable person.
    public static func distance(person: Subject, settings: ExampleSettings?, aspect: Double) -> Double? {
        guard let f35 = settings?.focalLength35, f35 > 0, settings?.isFrontCamera != true,
              let p = person.pose, aspect > 0 else { return nil }
        // Half the frame height seen at 1 m: the 35 mm diagonal (43.27 mm) spread over the image's own diagonal.
        let halfHeight = (43.27 / 2) / f35 / (1 + aspect * aspect).squareRoot()
        let real: Double, image: Double
        func len(_ a: CGPoint, _ b: CGPoint) -> Double { hypot(Double(a.x - b.x) * aspect, Double(a.y - b.y)) }
        switch Placement.framing(p) {
        case .full:
            // Eyes to ankles of an adult: about 1.5 m.
            guard let e = Placement.eyes(p), let a = Placement.feet(p) else { return nil }
            real = 1.5; image = len(e, a)
        case .half:
            guard let n = p.joints[.neck], let r = p.joints[.root] ?? hipsMiddle(p) else { return nil }
            real = 0.5; image = len(n, r)
        case .close:
            // Shoulder joints, only when the body faces the camera (a turned body narrows the shoulders).
            guard Placement.facing(p) == 0, let l = p.joints[.leftShoulder], let r = p.joints[.rightShoulder] else { return nil }
            real = 0.36; image = len(l, r)
        }
        guard image > 0.02 else { return nil }
        return real / (image * 2 * halfHeight)
    }

    static func hipsMiddle(_ p: BodyPose) -> CGPoint? {
        guard let l = p.joints[.leftHip], let r = p.joints[.rightHip] else { return nil }
        return CGPoint(x: (l.x + r.x) / 2, y: (l.y + r.y) / 2)
    }

    /// In steps, rounded; no false precision (spec 05 FR-021).
    public static func steps(_ meters: Double) -> Distance {
        let n = meters / metersPerStep
        if n < 1 { return .veryClose }
        if n > Double(maxSteps) + 0.5 { return .far }
        return .steps(min(maxSteps, max(1, Int(n.rounded()))))
    }

    /// Background detail clearly softer than the subject's (shallow depth of field).
    public static func backgroundBlurred(_ d: ExampleDetails?) -> Bool {
        guard let s = d?.subjectSharpness, let b = d?.backgroundSharpness, s > 0.05 else { return false }
        return b / s < 0.5
    }

    // MARK: - Light

    static func score(_ d: ExampleDetails?, _ ids: [String]) -> Double {
        ids.compactMap { d?.labels[$0] }.max() ?? 0
    }

    public static func isIndoor(_ d: ExampleDetails?) -> Bool { score(d, ["interior_room"]) >= 0.3 }
    public static func isOutdoor(_ d: ExampleDetails?) -> Bool { score(d, ["outdoor", "sky", "sunset_sunrise", "beach", "mountain"]) >= 0.3 }

    /// The kind of light, only when the clues agree (spec 11 "Işık türü").
    public static func lightType(details d: ExampleDetails?, settings: ExampleSettings?, measurements: ExampleMeasurements?,
                                 tone: ColorStats, light: LightReading?, source: LightSource?, quality: LightQuality?) -> LightType? {
        if settings?.flashFired == true { return .flash }
        let kelvin = measurements?.colorTemperature
        let night = score(d, ["night_sky"]) >= 0.3 || (settings?.iso ?? 0) >= 1600
        if tone.meanL < 30, night { return .night }
        let lowSun = source == .back || source == .left || source == .right
        if score(d, ["sunset_sunrise"]) >= 0.4 || (isOutdoor(d) && (kelvin ?? 6500) < 4000 && lowSun) { return .golden }
        if isIndoor(d), !isOutdoor(d), source == .left || source == .right, (light?.subjectToBackground ?? 0) > 1.15 { return .window }
        if isOutdoor(d), quality == .soft, (kelvin ?? 0) >= 5500, (measurements?.contrastStops ?? 99) <= 6 { return .overcast }
        return nil
    }

    /// Which side of the face is lit, as seen in the image; "deep" when one side is in shadow.
    public static func faceLight(_ d: ExampleDetails?) -> FaceLight? {
        guard let b = d?.faceBalance, abs(b) >= 0.12 else { return nil }
        if abs(b) >= 0.4 { return .deep }
        return b < 0 ? .left : .right
    }

    /// A clearly, deliberately tilted horizon (beyond what the hand does by accident).
    /// Only outdoors: indoors and in a studio there is no horizon, and the line Vision finds there (a table edge,
    /// a backdrop) is not one. First real photos: three dogs in a studio read as tilted.
    public static func tilted(_ d: ExampleDetails?) -> Bool {
        guard let a = d?.horizonAngle, isOutdoor(d) else { return false }
        // Under 8° nobody sees intent: a straight road photo reads 5°.
        return (8...35).contains(abs(a))
    }

    // MARK: - Name

    /// Classification identifiers → name. Specific names win over the general ones (a cake is "dessert", not "food").
    static let specific: [(Name, [String])] = [
        (.cup, ["coffee", "cup", "mug"]), (.drink, ["drink", "cocktail", "wine", "beer", "juice"]),
        (.dessert, ["dessert", "cake", "pastry", "cookie", "donut", "ice_cream"]), (.bread, ["bread", "croissant"]),
        (.flower, ["flower"]), (.dog, ["dog"]), (.cat, ["cat", "adult_cat"]), (.book, ["book"]), (.car, ["car", "automobile"]),
    ]
    static let general: [(Name, [String])] = [
        (.food, ["food", "plate", "salad", "pizza", "sandwich"]), (.plant, ["plant"]),
        (.building, ["building", "cityscape"]), (.landscape, ["mountain"]), (.sea, ["ocean", "beach", "shore"]),
    ]
    static let specificMin = 0.35, generalMin = 0.5

    public static var usedLabels: Set<String> {
        Set((specific + general).flatMap(\.1) + ["interior_room", "outdoor", "sky", "sunset_sunrise", "night_sky"])
    }

    /// What the subject is, from the curated list only; nil rather than a wrong name (SC-003).
    /// - Parameter hasSubject: without a found subject only the scene's general names are used ("Deniz", "Bina"):
    ///   a specific thing seen somewhere in the frame is not the subject (a street with parked cars is not "a car").
    public static func name(_ d: ExampleDetails?, hasSubject: Bool = true) -> Name? {
        guard let d else { return nil }
        func best(_ list: [(Name, [String])], min: Double) -> Name? {
            let scored = list.map { name, ids in (name, ids.compactMap { max(d.labels[$0] ?? 0, d.subjectLabels[$0] ?? 0) }.max() ?? 0) }
            return scored.filter { $0.1 >= min }.max { $0.1 < $1.1 }?.0
        }
        return (hasSubject ? best(specific, min: specificMin) : nil) ?? best(general, min: generalMin)
    }
}

// MARK: - Measurements from a gray grid (pure, so they are tested on macOS)

extension DetailReader {
    /// How crisp the detail is inside a box and outside it: fine-scale edge energy against coarse-scale structure,
    /// over the blocks that have structure. A plain surface (a smooth table) has no structure and says nothing, so it
    /// is never mistaken for a blurred background. Nil when either side has too few structured blocks.
    public static func sharpness(_ g: LuminanceGrid, inside box: CGRect, block: Int = 4) -> (inside: Double, outside: Double)? {
        let cw = g.width / block, ch = g.height / block
        guard cw >= 6, ch >= 6 else { return nil }
        var coarse = [Double](repeating: 0, count: cw * ch), fine = coarse
        for cy in 0..<ch { for cx in 0..<cw {
            var sum = 0.0, lap = 0.0
            for y in (cy * block)..<(cy * block + block) { for x in (cx * block)..<(cx * block + block) {
                let i = y * g.width + x
                sum += g.values[i]
                if x > 0, y > 0, x < g.width - 1, y < g.height - 1 {
                    lap += abs(4 * g.values[i] - g.values[i - 1] - g.values[i + 1] - g.values[i - g.width] - g.values[i + g.width])
                }
            } }
            coarse[cy * cw + cx] = sum / Double(block * block)
            fine[cy * cw + cx] = lap / Double(block * block)
        } }
        var inRatios: [Double] = [], outRatios: [Double] = []
        var inBlocks = 0, outBlocks = 0
        for cy in 1..<(ch - 1) { for cx in 1..<(cw - 1) {
            let i = cy * cw + cx
            let structure = abs(coarse[i + 1] - coarse[i - 1]) + abs(coarse[i + cw] - coarse[i - cw])
            let p = CGPoint(x: (CGFloat(cx) + 0.5) / CGFloat(cw), y: (CGFloat(cy) + 0.5) / CGFloat(ch))
            let isIn = box.contains(p)
            if isIn { inBlocks += 1 } else { outBlocks += 1 }
            guard structure >= structureMin else { continue }
            if isIn { inRatios.append(fine[i] / structure) } else { outRatios.append(fine[i] / structure) }
        } }
        guard inRatios.count >= max(4, inBlocks / 20), outRatios.count >= max(8, outBlocks / 20) else { return nil }
        func median(_ v: [Double]) -> Double { let s = v.sorted(); return s[s.count / 2] }
        return (median(inRatios), median(outRatios))
    }

    static let structureMin = 0.06

    /// (right − left) / (right + left) brightness of a face's cheeks, as seen in the image. Nil for a face too small to read.
    public static func faceBalance(_ g: LuminanceGrid, face box: CGRect) -> Double? {
        guard box.height >= 0.08 else { return nil }
        let top = box.minY + box.height * 0.35, h = box.height * 0.5
        let inner = box.width * 0.1, half = (box.width - 2 * inner) / 2
        guard let l = g.mean(in: CGRect(x: box.minX + inner, y: top, width: half, height: h)),
              let r = g.mean(in: CGRect(x: box.midX, y: top, width: half, height: h)), l + r > 0.05 else { return nil }
        return (r - l) / (r + l)
    }
}
