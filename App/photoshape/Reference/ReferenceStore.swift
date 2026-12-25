import CompositionKit
import CoreImage
import Foundation
import LookKit
import SwiftUI
import UIKit

/// Example photos the user picked ("Örneklerim", spec 05 FR-007). Only a small icon and the statistics are
/// kept, never the full image (Hikâye 6.2); nothing leaves the device (Constitution I).
@MainActor @Observable
final class ReferenceStore {
    struct Reference: Codable, Identifiable, Hashable {
        let id: UUID
        let created: Date
        let profile: ReferenceProfile
        /// Main subject of the example (person with pose, or object), in the example's own coordinates (spec 04).
        var subject: Subject?
        /// Width / height of the example, to fit it into the 4:5 frame.
        var aspect: Double?
        /// How the example's subject is lit (spec 04 FR-L1, spec 05 FR-013). The card and the live advice use
        /// this same reading, so they cannot disagree.
        var light: LightReading?
        /// Where the example was shot from (spec 05 FR-012). Nil when unsure or saved before 2026-11-23.
        var angle: ShotAngleEstimate?
        /// Shutter, aperture, ISO… from the photo's own camera data (spec 05 Hikâye 8). Nil for screenshots.
        var settings: ExampleSettings?
        /// Short summary by the on-device model, per language ("tr", "en") (spec 05 Hikâye 9, FR-028).
        var summaries: [String: String]?
        /// Every person in the foreground of the example, left to right (spec 10). Nil when saved before 2026-12-09:
        /// the main subject then stands in.
        var people: [Subject]?
        /// Faces, horizon, classification and sharpness (spec 11). Nil when saved before 2026-12-20: read once
        /// from the small picture when the card opens (FR-005).
        var details: ExampleDetails?
        /// The outline over the live view is the shape of the people in the example (spec 04 "Taslak"); false when
        /// no person's shape was found. Nil when not tried yet or saved before 2026-12-24.
        var hasSilhouette: Bool?
        /// The way the silhouette was drawn (`silhouetteStyle`); an older one is drawn again. Nil: the flat one.
        var silhouetteStyle: Int?
        /// Row of the horizon in the example, 0 top … 1 bottom (spec 10): how high the phone was held. Nil when it
        /// could not be read; `horizonRead` tells that from not tried yet (saved before 2026-12-25).
        var horizon: Double?
        var horizonRead: Bool?
        /// File name of the app's own example this came from (spec 08 Hikâye 2); nil for the user's photos.
        var sampleName: String?

        /// The people the spots come from (spec 10).
        var examplePeople: [Subject] {
            people ?? (subject?.kind == .person ? [subject!] : [])
        }

        /// Approximate values read from the picture (spec 05 FR-020).
        var measurements: ExampleMeasurements { ExampleMeasurements(stats: profile.stats) }

        /// The "how was this shot" card (spec 05 Hikâye 7, spec 11); computed from what is stored (FR-017).
        /// - Parameter currentLens: the camera's lens now; nil where the card is not shown (the summary).
        func reading(currentLens: String?) -> ExampleReading {
            ExampleReading(tone: profile.stats, isMonochrome: profile.isMonochrome, subject: subject, light: light, angle: angle,
                           people: people ?? [], settings: settings, measurements: measurements, details: details,
                           aspect: aspect, currentLens: currentLens, horizon: horizon)
        }

        var reading: ExampleReading { reading(currentLens: nil) }

        /// The lens button the example was shot with (spec 11 karar 1).
        var lens: DetailReader.Lens? { DetailReader.lens(settings) }
    }

    private(set) var references: [Reference] = []
    private(set) var currentID: UUID?
    private(set) var isAnalyzing = false
    /// Set when the last picked image could not be used.
    private(set) var failedToRead = false
    /// "Örneksiz çek" for this session: the prompt is not shown again until the next launch.
    var skippedPrompt = false
    /// The user went back to the first screen from the camera (spec 08 Hikâye 2.4). The current example stays.
    var showingStart = false
    /// Incremented each time the user picks an example (new or from the list), not at launch: opens the card
    /// (spec 05 Hikâye 7.1).
    private(set) var selectionCount = 0
    /// Set by the camera model: the summary is asked of the single entitlement question (Constitution VII).
    var entitlements: Entitlements = AllUnlocked()
    /// The quota is full: the paywall is shown instead of adding (spec 05 Hikâye 5.2).
    var paywallRequested = false
    var mayAddExample: Bool { entitlements.isAvailable(.addExample) }
    /// Examples whose summary is being written now; one at a time, never in the live loop (FR-029).
    private var summarizing: Set<String> = []

    private let directory: URL
    private let defaults: UserDefaults
    private var thumbnails: [UUID: UIImage] = [:]
    private var ghosts: [UUID: UIImage] = [:]
    private enum Keys { static let current = "reference.current" }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("References", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        #if DEBUG
        if defaults.bool(forKey: "ResetReferences") { try? FileManager.default.removeItem(at: indexURL); defaults.removeObject(forKey: Keys.current) }
        #endif
        if let data = try? Data(contentsOf: indexURL), let list = try? JSONDecoder().decode([Reference].self, from: data) {
            references = list
        }
        let saved = defaults.string(forKey: Keys.current).flatMap(UUID.init)
        currentID = references.contains { $0.id == saved } ? saved : nil
    }

    var current: Reference? { references.first { $0.id == currentID } }

    func select(_ id: UUID?) {
        currentID = id
        showingStart = false
        defaults.set(id?.uuidString, forKey: Keys.current)
        if id != nil { selectionCount += 1 }
    }

    /// "Örneksiz çek" from the examples list: back to the plain camera, not to the first-launch prompt.
    func shootWithoutExample() {
        select(nil)
        skippedPrompt = true
    }

    func delete(_ id: UUID) {
        references.removeAll { $0.id == id }
        thumbnails[id] = nil
        try? FileManager.default.removeItem(at: thumbnailURL(id))
        try? FileManager.default.removeItem(at: ghostURL(id))
        ghosts[id] = nil
        if currentID == id { shootWithoutExample() }
        saveIndex()
    }

    /// A picture sent with "Paylaş → Photoshape" becomes the example, as if picked from the library (spec 08 Hikâye 1).
    func takeShared() async {
        guard !isAnalyzing, let data = SharedInbox.take() else { return }
        Diagnostics.log("shared example received (\(data.count) bytes)")
        await add(imageData: data)
    }

    /// The app's own examples offered on the first screen: licensed real photos (spec 08 Hikâye 2, FR-005).
    static let examples = try? ExampleCatalog.bundled()
    static var sampleNames: [String] { examples?.names ?? [] }

    static func sampleImage(_ name: String) -> UIImage? {
        guard let url = examples?.url(for: name) else { return nil }
        return UIImage(contentsOfFile: url.path)
    }

    /// Adds the app's own example, or picks it again when it is already in Örneklerim (no copies).
    func addSample(_ name: String) async {
        if let existing = references.first(where: { $0.sampleName == name }) { select(existing.id); return }
        guard let url = Self.examples?.url(for: name), let data = try? Data(contentsOf: url) else { return }
        await add(imageData: data, sampleName: name)
    }

    func thumbnail(_ id: UUID) -> UIImage? {
        if let cached = thumbnails[id] { return cached }
        let image = UIImage(contentsOfFile: thumbnailURL(id).path)
        thumbnails[id] = image
        return image
    }

    /// Outline of the example drawn over the live view (spec 04 "Taslak", Constitution 1.2.0).
    func ghost(_ id: UUID) -> UIImage? {
        if let cached = ghosts[id] { return cached }
        let image = UIImage(contentsOfFile: ghostURL(id).path)
        ghosts[id] = image
        return image
    }

    /// Analyzes a picked image off the main thread, stores it and makes it current.
    /// - Parameter sampleName: one of the app's own examples ("Bunlarla dene"), not counted in the quota (spec 08 FR-005).
    func add(imageData: Data, sampleName: String? = nil) async {
        let sample = sampleName != nil
        guard sample || mayAddExample else { paywallRequested = true; return }
        isAnalyzing = true
        failedToRead = false
        defer { isAnalyzing = false }
        let result = await Task.detached(priority: .userInitiated) { () -> Analysis? in
            guard let full = Self.upright(imageData, maxSide: 1600) else { return nil }
            let settings = Self.cameraData(imageData)
            // A screenshot (no camera data): only the photo inside it, without the app's bars (FR-003, Hikâye 1.2).
            // The app's own examples have no camera data either, but they are whole photos.
            let region = settings == nil && !sample ? ScreenshotCrop.photoRegion(in: full) : nil
            let photo = region.flatMap { r in
                full.cropping(to: CGRect(x: r.minX * CGFloat(full.width), y: r.minY * CGFloat(full.height),
                                         width: r.width * CGFloat(full.width), height: r.height * CGFloat(full.height)).integral)
            } ?? full
            guard let upright = Self.scaled(photo, maxSide: 1024), let sample = SceneSample(image: upright),
                  let thumb = Self.scaled(photo, maxSide: 300).flatMap({ UIImage(cgImage: $0).jpegData(compressionQuality: 0.85) })
            else { return nil }
            if let region { Diagnostics.log("screenshot: photo region \(region)") }
            let detection = SubjectDetector.detectAll(in: upright)
            // Spec 11: faces, horizon, what the subject is; a dog or cat is a better subject than saliency.
            let found = DetailDetector.detect(in: upright, subject: detection.main)
            let subject = found.animal ?? detection.main
            // Finer grid for the card's light character (spec 05 FR-013); the middle stands in without a subject.
            let light = LuminanceGrid(image: upright).flatMap { LightAnalyzer.readExample($0, subject: subject?.box) }
            // People's skin stays out of the colors (FR-004, Hikâye 4): only when the example has a person.
            let skin = DetailReader.showsPerson(subject: subject, details: found.details)
                ? PersonMask.grid(for: upright, width: SceneSample.gridWidth, height: SceneSample.gridHeight)
                    .map { SkinTone.skinCells(colors: sample.colors, personMask: $0) }
                : nil
            if let skin { Diagnostics.log("skin cells left out: \(skin.filter { $0 }.count) of \(skin.count)") }
            return Analysis(profile: ReferenceProfile(sample: sample, excluding: skin), subject: subject, people: detection.people,
                            details: found.details, light: light,
                            angle: ShotAngleEstimator.estimate(in: upright),
                            settings: settings,
                            aspect: Double(upright.width) / Double(max(upright.height, 1)),
                            thumbnail: thumb, ghost: Self.outline(of: upright), image: upright)
        }.value
        guard let result else { failedToRead = true; return }
        var reference = Reference(id: UUID(), created: Date(), profile: result.profile, subject: result.subject,
                                  aspect: result.aspect, light: result.light, angle: result.angle, settings: result.settings)
        reference.people = result.people
        reference.details = result.details
        reference.sampleName = sampleName
        try? result.thumbnail.write(to: thumbnailURL(reference.id))
        try? result.ghost?.write(to: ghostURL(reference.id))
        let profile = result.profile
        references.insert(reference, at: 0)
        saveIndex()
        if !sample { entitlements.didUse(.addExample) }
        makeSilhouetteIfMissing(reference.id, from: result.image)
        readHorizonIfMissing(reference.id, from: result.image)
        select(reference.id)
        Diagnostics.log("reference added: meanL \(profile.stats.meanL), chroma \(profile.stats.meanChroma), neutralB \(profile.stats.neutralB ?? .nan), subject \(result.subject?.kind.rawValue ?? "none"), angle \(String(describing: result.angle)), light \(String(describing: result.light))")
        Diagnostics.log("settings: \(String(describing: result.settings))")
        Diagnostics.log("details: \(result.details)")
        Diagnostics.log("reading: \(reference.reading.lines.flatMap(\.phraseKeys)) steps \(reference.reading.steps)")
        summarize(reference.id)
    }

    // MARK: - Silhouette (spec 04 "Taslak", Constitution 2.6.0)

    private var makingSilhouettes: Set<UUID> = []
    /// 2: the figure has volume (2026-12-25).
    private static let silhouetteStyle = 2

    /// Replaces the example's edge lines with the shape of its people, once; the card does not wait for it.
    /// - Parameter image: the example itself; examples saved earlier have only the small picture.
    func makeSilhouetteIfMissing(_ id: UUID, from image: CGImage? = nil) {
        guard let reference = references.first(where: { $0.id == id }), reference.hasSilhouette == nil || (reference.hasSilhouette == true && (reference.silhouetteStyle ?? 1) < Self.silhouetteStyle),
              !makingSilhouettes.contains(id), let image = image ?? thumbnail(id)?.cgImage else { return }
        makingSilhouettes.insert(id)
        let known = DetailReader.showsPerson(subject: reference.subject, details: reference.details)
        let line = UIColor(Color.accent).cgColor
        Task {
            let started = Date()
            let (drawing, hasVolume) = await Task.detached(priority: .userInitiated) { () -> (Data?, Bool) in
                guard let shape = await PersonSilhouette.shape(in: image, personKnown: known),
                      let cg = PersonSilhouette.drawing(shape.mask, relief: shape.relief, line: line) else { return (nil, false) }
                return (UIImage(cgImage: cg).pngData(), shape.relief != nil)
            }.value
            makingSilhouettes.remove(id)
            guard let index = references.firstIndex(where: { $0.id == id }) else { return }
            // A failed second try keeps the silhouette that is already there.
            var made = references[index].hasSilhouette == true
            if let drawing, (try? drawing.write(to: ghostURL(id), options: .atomic)) != nil {
                ghosts[id] = UIImage(data: drawing)
                made = true
            }
            references[index].hasSilhouette = made
            references[index].silhouetteStyle = Self.silhouetteStyle
            saveIndex()
            Diagnostics.log("silhouette: \(made), volume: \(hasVolume), person known: \(known), \(Date().timeIntervalSince(started)) s")
        }
    }

    // MARK: - The example's camera height (spec 10)

    private var readingHorizons: Set<UUID> = []

    /// Reads once how high the phone was held, when the example has a person to measure it against.
    /// - Parameter image: the example itself; examples saved earlier have only the small picture.
    func readHorizonIfMissing(_ id: UUID, from image: CGImage? = nil) {
        guard let reference = references.first(where: { $0.id == id }), reference.horizonRead != true,
              reference.subject?.kind == .person, reference.subject?.pose != nil,
              !readingHorizons.contains(id), let image = image ?? thumbnail(id)?.cgImage else { return }
        readingHorizons.insert(id)
        Task {
            let started = Date()
            let horizon = await ExampleHorizon.read(image)
            readingHorizons.remove(id)
            guard let index = references.firstIndex(where: { $0.id == id }) else { return }
            references[index].horizon = horizon
            references[index].horizonRead = true
            saveIndex()
            Diagnostics.log("example horizon: \(horizon.map { String(format: "%.2f", $0) } ?? "unread"), \(Date().timeIntervalSince(started)) s")
        }
    }

    // MARK: - Older examples (spec 11 FR-005)

    private var readingDetails: Set<UUID> = []

    /// Examples saved before spec 11 have no details. The photo itself is not kept, so the small picture is read
    /// once; whatever it cannot show stays off the card. The card does not wait for it.
    func readDetailsIfMissing(_ id: UUID) {
        guard let reference = references.first(where: { $0.id == id }), reference.details == nil,
              !readingDetails.contains(id), let image = thumbnail(id)?.cgImage else { return }
        readingDetails.insert(id)
        let subject = reference.subject
        Task {
            let found = await Task.detached(priority: .utility) { DetailDetector.detect(in: image, subject: subject) }.value
            readingDetails.remove(id)
            guard let index = references.firstIndex(where: { $0.id == id }) else { return }
            references[index].details = found.details
            if references[index].subject == nil || references[index].subject?.kind == .object, let animal = found.animal {
                references[index].subject = animal
            }
            saveIndex()
            Diagnostics.log("details read from the thumbnail: \(found.details)")
        }
    }

    // MARK: - Summary (spec 05 Hikâye 9)

    /// The app's language: the summary is written and shown in it (9.5).
    static var language: String { Bundle.main.preferredLocalizations.first == "tr" ? "tr" : "en" }

    /// Read from the stored list, so an open card shows the summary as soon as it is written (9.1).
    func summary(for id: UUID) -> String? { references.first { $0.id == id }?.summaries?[Self.language] }

    /// Writes the summary in the app's language if it is missing. Safe to call often: once per example and
    /// language at a time; a failed attempt is simply not stored (the card shows no summary).
    func summarize(_ id: UUID) {
        let language = Self.language
        guard entitlements.isAvailable(.exampleSummary),
              let reference = references.first(where: { $0.id == id }), reference.summaries?[language] == nil else { return }
        let key = "\(id.uuidString)-\(language)"
        guard !summarizing.contains(key) else { return }
        summarizing.insert(key)
        let input = ExampleSummaryInput(reading: reference.reading, language: language)
        Task {
            let text = await Task.detached(priority: .background) { await ExampleSummaryWriter.write(input) }.value
            summarizing.remove(key)
            guard let text, let index = references.firstIndex(where: { $0.id == id }) else { return }
            references[index].summaries = (references[index].summaries ?? [:]).merging([language: text]) { $1 }
            saveIndex()
        }
    }

    // MARK: - Files

    private var indexURL: URL { directory.appendingPathComponent("references.json") }
    private func thumbnailURL(_ id: UUID) -> URL { directory.appendingPathComponent("\(id.uuidString).jpg") }
    private func ghostURL(_ id: UUID) -> URL { directory.appendingPathComponent("\(id.uuidString)-ghost.png") }

    private struct Analysis: Sendable {
        let profile: ReferenceProfile
        let subject: Subject?
        let people: [Subject]
        let details: ExampleDetails
        let light: LightReading?
        let angle: ShotAngleEstimate?
        let settings: ExampleSettings?
        let aspect: Double
        let thumbnail: Data
        let ghost: Data?
        /// Kept only until the silhouette is made.
        let image: CGImage
    }

    /// White edge lines on transparent, ≤ 720 px: enough to line up with, not a copy of the photo.
    nonisolated static func outline(of image: CGImage) -> Data? {
        let input = CIImage(cgImage: image)
        let scale = min(1, 720 / max(input.extent.width, input.extent.height))
        let edges = input
            .transformed(by: CGAffineTransform(scaleX: scale, y: scale))
            .applyingGaussianBlur(sigma: 1.2)
            .applyingFilter("CIEdges", parameters: [kCIInputIntensityKey: 4])
            .applyingFilter("CIColorControls", parameters: [kCIInputSaturationKey: 0, kCIInputContrastKey: 1.6])
            .applyingFilter("CIMaskToAlpha")
        let extent = CGRect(x: 0, y: 0, width: (input.extent.width * scale).rounded(), height: (input.extent.height * scale).rounded())
        let context = CIContext()
        guard let cg = context.createCGImage(edges.cropped(to: extent), from: extent) else { return nil }
        return UIImage(cgImage: cg).pngData()
    }

    private func saveIndex() {
        if let data = try? JSONEncoder().encode(references) { try? data.write(to: indexURL, options: .atomic) }
    }

    /// Shooting values from the file's camera data; only `ExampleSettings` fields are read (spec 05 FR-019).
    nonisolated static func cameraData(_ data: Data) -> ExampleSettings? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any] else { return nil }
        return ExampleSettings(properties: props)
    }

    /// The image with its long side limited (never enlarged).
    nonisolated static func scaled(_ image: CGImage, maxSide: Int) -> CGImage? {
        let scale = min(1, Double(maxSide) / Double(max(image.width, image.height)))
        if scale == 1 { return image }
        let w = max(1, Int((Double(image.width) * scale).rounded())), h = max(1, Int((Double(image.height) * scale).rounded()))
        guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        ctx.interpolationQuality = .high
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        return ctx.makeImage()
    }

    /// Decodes with EXIF orientation applied and the long side limited.
    nonisolated static func upright(_ data: Data, maxSide: Int) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxSide,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }
}

extension SceneSample {
    /// The same sample as a brightness grid for light analysis.
    var luminanceGrid: LuminanceGrid {
        LuminanceGrid(width: SceneSample.gridWidth, height: SceneSample.gridHeight,
                      values: colors.map { 0.2126 * $0.x + 0.7152 * $0.y + 0.0722 * $0.z })
    }
}
