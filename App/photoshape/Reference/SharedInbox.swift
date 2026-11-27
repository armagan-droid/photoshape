import Foundation

/// The picture the share extension left for the app (spec 08 Hikâye 1, FR-001). Same file and App Group as the
/// extension's `SharedInbox`; taken once and deleted.
enum SharedInbox {
    static let fileName = "shared-example.jpg"

    static var url: URL? {
        guard let group = Bundle.main.object(forInfoDictionaryKey: "PhotoshapeAppGroup") as? String, !group.isEmpty,
              let dir = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) else { return nil }
        return dir.appendingPathComponent(fileName)
    }

    /// The waiting picture, removed from the shared folder as it is taken.
    static func take() -> Data? {
        guard let url, let data = try? Data(contentsOf: url) else { return nil }
        try? FileManager.default.removeItem(at: url)
        return data
    }

    #if DEBUG
    /// UI tests: stands in for the extension (the share sheet cannot be driven).
    static func put(_ data: Data) { if let url { try? data.write(to: url, options: .atomic) } }
    #endif
}
