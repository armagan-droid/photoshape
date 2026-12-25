import CoreGraphics
import Foundation
import LookKit

/// "How was this shot?": the content of the example card (spec 05 Hikâye 7, FR-011). Pure and deterministic.
/// Every line and step is a phrase key from the String Catalog; the screen only shows what is here.
/// A line the app cannot read is left out, never shown as unknown (Hikâye 7.3).
public struct ExampleReading: Sendable, Hashable {
    /// Card rows, in card order (spec 11 "Kartın yeni hali"): subject, camera, light, tone, color.
    public enum Topic: String, Sendable, Hashable, CaseIterable { case subject, camera, light, tone, color }

    public struct Line: Sendable, Hashable {
        public var topic: Topic
        /// Short sentences shown one after the other.
        public var phraseKeys: [String]
    }

    public var lines: [Line]
    /// "Böyle çek": at most five, in the order the user does them (spec 11 FR-002).
    public var steps: [String]
    /// Camera-to-person distance, meters, for the details section (spec 11 karar 2). Nil when not read.
    public var distanceMeters: Double?
    /// The lens button the example was shot with (spec 11 FR-006: the camera switches to it).
    public var lens: DetailReader.Lens?

    public static let maxSteps = 5

    /// One "Böyle çek" candidate. `rank` picks the five that shape the photo most; `order` is when the user does it.
    struct Step { var key: String; var rank: Int; var order: Int }

    /// - Parameter currentLens: the camera's lens now (`LensKind` raw value). Equal to the example's: the card says the
    ///   camera switched and gives no lens step. Different or nil: a lens step.
    /// - Parameter horizon: the example's measured horizon row (`ExampleHorizon`), if any.
    public init(tone: ColorStats, isMonochrome: Bool, subject: Subject?, light: LightReading?, angle: ShotAngleEstimate?,
                people allPeople: [Subject] = [], settings: ExampleSettings? = nil, measurements: ExampleMeasurements? = nil,
                details: ExampleDetails? = nil, aspect: Double? = nil, currentLens: String? = nil,
                horizon: Double? = nil) {
        let aspect = details?.aspect ?? aspect ?? 0.8
        let shotAngle = angle.flatMap { $0.confidence >= ShotAngleEstimator.minimumConfidence ? $0.angle : nil }
        var source = light.flatMap { LightCharacter.source($0, angle: shotAngle) }
        let quality = light.flatMap(LightCharacter.quality)
        var lines: [Line] = []
        var steps: [Step] = []

        // People (spec 11 "Kişi ayrıntıları"): the tallest one is described; the count covers the group.
        // Faces without a skeleton are people too: a close portrait, a friend half hidden behind the other.
        let bodies = DetailReader.people(allPeople.isEmpty ? [subject].compactMap { $0 } : allPeople)
        let faces = details?.faces ?? []
        let alone = DetailReader.facesAlone(faces, bodies: bodies)
        let person = DetailReader.main(bodies) ?? alone.first.map(DetailReader.portrait)
        let peopleCount = bodies.count + alone.count
        let pose = person?.pose
        let single = peopleCount <= 1
        let face = bodies.isEmpty ? alone.first : person.flatMap { DetailReader.face(of: $0, in: faces) }

        // Subject
        var subjectKeys: [String] = []
        let name = person == nil ? DetailReader.name(details, hasSubject: subject != nil) : nil
        if let person {
            let count = max(1, peopleCount)
            subjectKeys.append(count > DetailReader.maxPeopleCounted ? "reading.people.crowd" : "reading.people.\(count)")
            let framing = pose.map(Placement.framing)
                ?? face.flatMap { $0.box.height >= DetailReader.closeFace ? .close : nil }
            if let framing { subjectKeys.append("reading.framing.\(framing)") }
            if count <= DetailReader.maxPeopleCounted, let pose {
                if let posture = DetailReader.posture(pose, aspect: aspect) {
                    subjectKeys.append(single ? "reading.posture.\(posture.rawValue)" : "reading.posture.group.\(posture.rawValue)")
                    if posture == .sitting { steps.append(Step(key: single ? "step.posture.sitting" : "step.posture.group.sitting", rank: 4, order: 3)) }
                }
                if single {
                    let facing = Placement.facing(pose)
                    let gaze = face.flatMap { DetailReader.gaze(face: $0, pose: pose) }
                    let turn = facing.map { abs($0) == 2 ? "side" : abs($0) == 1 ? "half" : "front" }
                    // The skeleton looks the same from behind: "facing the camera" only when a face was seen.
                    if let turn, turn != "front" || (face != nil && gaze != .camera) { subjectKeys.append("reading.facing.\(turn)") }
                    if let gaze { subjectKeys.append("reading.gaze.\(gaze.rawValue)") }
                    if let turn, turn != "front" { steps.append(Step(key: "step.facing.\(turn)", rank: 4, order: 3)) }
                    else if let gaze, gaze != .camera { steps.append(Step(key: "step.gaze.\(gaze.rawValue)", rank: 4, order: 3)) }
                    else if gaze == .camera { steps.append(Step(key: "step.gaze.camera", rank: 5, order: 3)) }
                }
                if let eyes = DetailReader.eyes(pose) { subjectKeys.append("reading.eyes.\(eyes.rawValue)") }
            }
            if pose == nil, single, let gaze = face.flatMap({ DetailReader.gaze(face: $0, pose: nil) }) {
                subjectKeys.append("reading.gaze.\(gaze.rawValue)")
                steps.append(Step(key: "step.gaze.\(gaze.rawValue)", rank: gaze == .camera ? 5 : 4, order: 3))
            }
            if let place = Self.place(person.box) {
                if framing == nil, let size = place.size { subjectKeys.append("reading.subject.person.\(size)") }
                subjectKeys.append("reading.subject.at.\(place.position)")
                if place.position != "center" { steps.append(Step(key: "step.place.\(place.position)", rank: 1, order: 4)) }
            }
        } else if let subject, let place = Self.place(subject.box) {
            if let name { subjectKeys.append("reading.name.\(name.rawValue)") }
            if let size = place.size { subjectKeys.append("reading.subject.object.\(size)") }
            subjectKeys.append("reading.subject.at.\(place.position)")
            if let size = place.size { steps.append(Step(key: "step.size.\(size)", rank: 2, order: 1)) }
            if place.position != "center" || place.size == nil {
                let key = name.map { "step.place.\(place.position).\($0.rawValue)" } ?? "step.place.\(place.position)"
                steps.append(Step(key: key, rank: 1, order: 4))
            }
        } else if let name {
            subjectKeys.append("reading.name.\(name.rawValue)")
        }
        if !subjectKeys.isEmpty { lines.append(Line(topic: .subject, phraseKeys: subjectKeys)) }

        // Camera
        var cameraKeys: [String] = []
        let lens = DetailReader.lens(settings)
        if let lens {
            if lens.rawValue == currentLens, lens != .normal { cameraKeys.append("reading.lens.switched.\(lens.rawValue)") }
            else { cameraKeys.append("reading.lens.\(lens.rawValue)") }
            if lens.rawValue != currentLens { steps.append(Step(key: "step.lens.\(lens.rawValue)", rank: 3, order: 0)) }
        }
        let meters = person.flatMap { DetailReader.distance(person: $0, settings: settings, aspect: aspect) }
        if let meters {
            let d = DetailReader.steps(meters)
            cameraKeys.append("reading.distance.\(d.key)")
            steps.append(Step(key: "step.distance.\(d.key)", rank: 2, order: 1))
        }
        // The live height mark follows the measured horizon: the card must not say something else.
        let height = pose.flatMap { p in
            DetailReader.shotHeight(p, aspect: aspect).flatMap { DetailReader.agrees($0, pose: p, horizon: horizon) ? $0 : nil }
        }
        if let height {
            cameraKeys.append("reading.height.\(height.rawValue)")
            steps.append(Step(key: "step.height.\(height.rawValue)", rank: 0, order: 2))
        } else if let shotAngle {
            cameraKeys.append("reading.angle.\(shotAngle.rawValue)")
            steps.append(Step(key: "step.angle.\(shotAngle.rawValue)", rank: 0, order: 2))
        }
        if DetailReader.backgroundBlurred(details) {
            cameraKeys.append("reading.background.blurred")
            if person != nil { steps.append(Step(key: "step.background.blurred", rank: 6, order: 1)) }
        }
        if DetailReader.tilted(details) {
            cameraKeys.append("reading.tilt")
            steps.append(Step(key: "step.tilt", rank: 5, order: 2))
        }
        if !cameraKeys.isEmpty { lines.append(Line(topic: .camera, phraseKeys: cameraKeys)) }

        // Light. On a face the lit side is more reliable than the whole subject's (spec 11 "Yüzdeki ışık").
        var lightKeys: [String] = []
        let type = DetailReader.lightType(details: details, settings: settings, measurements: measurements, tone: tone,
                                          light: light, source: source, quality: quality)
        if let type { lightKeys.append("reading.lightType.\(type.rawValue)") }
        let faceLight = person != nil ? DetailReader.faceLight(details) : nil
        if let faceLight {
            if faceLight != .deep { source = faceLight == .left ? .left : .right }
            lightKeys.append("reading.face.\(faceLight.rawValue)")
        }
        if let source, faceLight == nil || faceLight == .deep { lightKeys.append("reading.light.\(source.rawValue)") }
        if let quality, type != .overcast { lightKeys.append("reading.light.\(quality.rawValue)") }
        if !lightKeys.isEmpty { lines.append(Line(topic: .light, phraseKeys: lightKeys)) }
        // Light advice is advice only (Constitution III) and points the same way as the live advice (FR-016).
        if let source { steps.append(Step(key: "step.light.\(source.rawValue)", rank: 5, order: 5)) }
        if let type, [.golden, .window, .overcast].contains(type) {
            steps.append(Step(key: "step.lightType.\(type.rawValue)", rank: 6, order: 5))
        }
        if let quality, type != .overcast { steps.append(Step(key: "step.light.\(quality.rawValue)", rank: 7, order: 5)) }

        // Tone
        var toneKeys = ["reading.tone.\(Self.brightness(tone))"]
        if let shadows = Self.shadows(tone) { toneKeys.append("reading.shadows.\(shadows)") }
        lines.append(Line(topic: .tone, phraseKeys: toneKeys))

        // Color
        lines.append(Line(topic: .color, phraseKeys: [isMonochrome ? "reading.color.mono" : "reading.color.\(Self.color(tone))"]))

        self.lines = lines
        self.steps = Self.choose(steps)
        self.distanceMeters = meters
        self.lens = lens
    }

    /// The five that shape the photo most, then in the order the user does them (spec 11 FR-002).
    static func choose(_ candidates: [Step]) -> [String] {
        var seen = Set<String>()
        let unique = candidates.filter { seen.insert($0.key).inserted }
        let picked = unique.enumerated().sorted { ($0.element.rank, $0.offset) < ($1.element.rank, $1.offset) }.prefix(maxSteps)
        let ordered = picked.sorted { ($0.element.order, $0.element.rank, $0.offset) < ($1.element.order, $1.element.rank, $1.offset) }
        let keys = ordered.map(\.element.key)
        return keys.isEmpty ? ["step.followOutline"] : keys
    }

    // MARK: - Decisions (initial thresholds; tuned on the test set, plan "Eşikler")

    static func brightness(_ t: ColorStats) -> String {
        t.meanL > 60 ? "bright" : t.meanL < 40 ? "dark" : "balanced"
    }

    static func shadows(_ t: ColorStats) -> String? {
        t.lowL < 12 ? "deep" : t.lowL > 30 ? "soft" : nil
    }

    static func color(_ t: ColorStats) -> String {
        // The cast of the light, read from the gray parts; the whole picture's mean only when there are none.
        let warmth: String
        if let b = t.neutralB { warmth = b > 2 ? "warm" : b < -2 ? "cool" : "natural" }
        else { warmth = t.meanB > 9 ? "warm" : t.meanB < -3 ? "cool" : "natural" }
        let vividness = t.meanChroma > 18 ? "Vivid" : t.meanChroma < 10.5 ? "Muted" : ""
        return warmth + vividness
    }

    /// Size and position of the subject in the example (normalized box, origin top-left).
    static func place(_ box: CGRect) -> (size: String?, position: String)? {
        let b = box.intersection(CGRect(x: 0, y: 0, width: 1, height: 1))
        guard !b.isNull, b.width > 0.02, b.height > 0.02 else { return nil }
        let area = Double(b.width * b.height)
        let size: String? = area > 0.4 ? "fills" : area < 0.08 ? "small" : nil
        let dx = Double(b.midX) - 0.5, dy = Double(b.midY) - 0.5
        let position: String
        if abs(dx) >= 0.12 { position = dx < 0 ? "left" : "right" }
        else if abs(dy) >= 0.15 { position = dy < 0 ? "upper" : "lower" }
        else { position = "center" }
        return (size, position)
    }

    // MARK: - Every key the card can show (SC-011 checks them against the String Catalog)

    static let positions = ["left", "right", "upper", "lower", "center"]

    public static var allPhraseKeys: [String] {
        let warmth = ["warm", "cool", "natural"], vivid = ["", "Vivid", "Muted"]
        let lenses = DetailReader.Lens.allCases.map(\.rawValue)
        return LightSource.allCases.map { "reading.light.\($0.rawValue)" }
            + LightQuality.allCases.map { "reading.light.\($0.rawValue)" }
            + ["bright", "dark", "balanced"].map { "reading.tone.\($0)" }
            + ["deep", "soft"].map { "reading.shadows.\($0)" }
            + ["reading.color.mono"] + warmth.flatMap { w in vivid.map { "reading.color.\(w)\($0)" } }
            + ShotAngle.allCases.map { "reading.angle.\($0.rawValue)" }
            + ["person", "object"].flatMap { who in ["fills", "small"].map { "reading.subject.\(who).\($0)" } }
            + positions.map { "reading.subject.at.\($0)" }
            // Spec 11
            + ((1...DetailReader.maxPeopleCounted).map(String.init) + ["crowd"]).map { "reading.people.\($0)" }
            + ["close", "half", "full"].map { "reading.framing.\($0)" }
            + DetailReader.Posture.allCases.flatMap { ["reading.posture.\($0.rawValue)", "reading.posture.group.\($0.rawValue)"] }
            + ["front", "half", "side"].map { "reading.facing.\($0)" }
            + DetailReader.Gaze.allCases.map { "reading.gaze.\($0.rawValue)" }
            + DetailReader.EyePlace.allCases.map { "reading.eyes.\($0.rawValue)" }
            + DetailReader.Name.allCases.map { "reading.name.\($0.rawValue)" }
            + lenses.map { "reading.lens.\($0)" } + ["wide", "close"].map { "reading.lens.switched.\($0)" }
            + DetailReader.Distance.allKeys.map { "reading.distance.\($0)" }
            + DetailReader.ShotHeight.allCases.map { "reading.height.\($0.rawValue)" }
            + ["reading.background.blurred", "reading.tilt"]
            + DetailReader.LightType.allCases.map { "reading.lightType.\($0.rawValue)" }
            + DetailReader.FaceLight.allCases.map { "reading.face.\($0.rawValue)" }
            + stepKeys
    }

    public static var stepKeys: [String] {
        ShotAngle.allCases.map { "step.angle.\($0.rawValue)" }
            + ["fills", "small"].map { "step.size.\($0)" }
            + positions.map { "step.place.\($0)" }
            + positions.flatMap { p in DetailReader.Name.allCases.map { "step.place.\(p).\($0.rawValue)" } }
            + LightSource.allCases.map { "step.light.\($0.rawValue)" }
            + LightQuality.allCases.map { "step.light.\($0.rawValue)" }
            + ["step.followOutline"]
            // Spec 11
            + DetailReader.Lens.allCases.map { "step.lens.\($0.rawValue)" }
            + DetailReader.Distance.allKeys.map { "step.distance.\($0)" }
            + DetailReader.ShotHeight.allCases.map { "step.height.\($0.rawValue)" }
            + ["step.posture.sitting", "step.posture.group.sitting", "step.facing.half", "step.facing.side"]
            + DetailReader.Gaze.allCases.map { "step.gaze.\($0.rawValue)" }
            + ["step.background.blurred", "step.tilt"]
            + ["golden", "window", "overcast"].map { "step.lightType.\($0)" }
    }

    public static var topicTitleKeys: [String] { Topic.allCases.map { "reading.topic.\($0.rawValue)" } }
}
