import Foundation

/// The screenshot set (spec 00 "Sürümlere göre genişlemeler", spec 05 SC-003): social app screenshots under
/// `TestSet/screenshots/`, each labeled with where the photo sits. Kept apart from the frames because the labels
/// describe the screenshot, not a scene. Only own posts or posts with permission (spec 05 açık soru 1).
public enum ScreenshotApp: String, LabelValue { case instagram, pinterest, other }
public enum ScreenshotTheme: String, LabelValue { case light, dark }

public struct ScreenshotLabels: Sendable, Hashable {
    public var id: String
    public var app: ScreenshotApp
    public var theme: ScreenshotTheme
    public var carousel: Bool
    /// The photo inside the screenshot; same rules as the frame regions (normalized, top-left, displayed orientation).
    public var photoRegion: Region
    public var notes: String?
}

public struct Screenshot: Sendable {
    public let id: String
    public let imageURL: URL
    public let labelURL: URL
    public let labels: ScreenshotLabels
}

public enum ScreenshotSchema {
    public static let directoryName = "screenshots"

    public static let fields: [LabelSchema.Field] = [
        .init(key: "id", kind: .string, requirement: .required, summary: "File name without extension"),
        .init(key: "app", kind: .oneOf(LabelSchema.values(ScreenshotApp.self)), requirement: .required,
              summary: "Which app the screenshot is from"),
        .init(key: "theme", kind: .oneOf(LabelSchema.values(ScreenshotTheme.self)), requirement: .required,
              summary: "The app's light or dark theme"),
        .init(key: "carousel", kind: .boolean, requirement: .required, summary: "A post with several photos (dots)"),
        .init(key: "photo_region", kind: .region, requirement: .required, summary: "Where the photo is in the screenshot"),
        .init(key: "notes", kind: .string, requirement: .optional, summary: "Free text"),
    ]

    public static func parse(_ dict: [String: Any], expectedID: String) -> Result<ScreenshotLabels, LabelErrors> {
        var issues: [FieldIssue] = []
        for field in fields {
            guard let value = dict[field.key] else {
                if case .required = field.requirement { issues.append(FieldIssue(field.key, "missing required field")) }
                continue
            }
            if let problem = LabelSchema.check(value, against: field.kind) { issues.append(FieldIssue(field.key, problem)) }
        }
        if let id = dict["id"] as? String, id != expectedID {
            issues.append(FieldIssue("id", "\"\(id)\" does not match file name \"\(expectedID)\""))
        }
        let known = Set(fields.map(\.key))
        for key in dict.keys.sorted() where !known.contains(key) { issues.append(FieldIssue(key, "unknown field")) }
        guard issues.isEmpty else { return .failure(LabelErrors(issues: issues)) }
        return .success(ScreenshotLabels(
            id: dict["id"] as! String,
            app: ScreenshotApp(rawValue: dict["app"] as! String)!,
            theme: ScreenshotTheme(rawValue: dict["theme"] as! String)!,
            carousel: (dict["carousel"] as! NSNumber).boolValue,
            photoRegion: LabelSchema.region(from: dict["photo_region"]!)!,
            notes: dict["notes"] as? String))
    }
}

/// Loads `TestSet/screenshots/`. Like the frames, invalid or unlabeled files are reported, never used.
public struct ScreenshotSet: Sendable {
    public let screenshots: [Screenshot]
    public let issues: [LabelIssue]
    public let unlabeled: [String]

    public static func load(testSetRoot root: URL) throws -> ScreenshotSet {
        let dir = root.appendingPathComponent(ScreenshotSchema.directoryName, isDirectory: true)
        guard FileManager.default.fileExists(atPath: dir.path) else { return ScreenshotSet(screenshots: [], issues: [], unlabeled: []) }
        let files = try FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])
        let images = files.filter { TestSet.imageExtensions.contains($0.pathExtension.lowercased()) }.sorted { $0.path < $1.path }
        var shots: [Screenshot] = [], issues: [LabelIssue] = [], unlabeled: [String] = []
        for image in images {
            let label = image.deletingPathExtension().appendingPathExtension("json")
            let name = TestSet.relativePath(of: label, in: root)
            guard FileManager.default.fileExists(atPath: label.path) else {
                unlabeled.append(TestSet.relativePath(of: image, in: root)); continue
            }
            guard let dict = try? LabelFile.readDictionary(at: label) else {
                issues.append(LabelIssue(file: name, field: nil, message: "invalid JSON")); continue
            }
            switch ScreenshotSchema.parse(dict, expectedID: image.deletingPathExtension().lastPathComponent) {
            case .success(let labels): shots.append(Screenshot(id: labels.id, imageURL: image, labelURL: label, labels: labels))
            case .failure(let errors): issues += errors.issues.map { LabelIssue(file: name, field: $0.field, message: $0.message) }
            }
        }
        return ScreenshotSet(screenshots: shots, issues: issues, unlabeled: unlabeled)
    }
}
