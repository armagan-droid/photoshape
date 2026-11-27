import Foundation

/// The one picture waiting for the app (spec 08 FR-001, FR-002). The same file is written here and read by the app's
/// `SharedInbox`; nothing else is kept, and the app deletes it once it has taken it.
enum SharedInbox {
    static let fileName = "shared-example.jpg"

    static var url: URL? {
        guard let group = Bundle.main.object(forInfoDictionaryKey: "PhotoshapeAppGroup") as? String, !group.isEmpty,
              let dir = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) else { return nil }
        return dir.appendingPathComponent(fileName)
    }

    static func put(_ data: Data) -> Bool {
        guard let url else { return false }
        return (try? data.write(to: url, options: .atomic)) != nil
    }
}
