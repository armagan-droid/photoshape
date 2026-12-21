import Foundation

/// The real photos offered on the first screen ("Bunlarla dene", spec 08 Hikâye 2). Each one has a license record in
/// `examples.json` next to it (Constitution "İçerik lisansı"); the order of the file is the order on screen.
public struct ExampleCatalog: Sendable {
    public struct Entry: Codable, Sendable, Hashable {
        public var image: String
        public var license: AssetLicense
    }

    struct Manifest: Codable {
        var format: Int
        var examples: [Entry]
    }

    public static let manifestName = "examples.json"

    public let directory: URL
    /// Entries whose image file exists, in manifest order.
    public let entries: [Entry]

    public init(directory: URL) {
        self.directory = directory
        let manifest = (try? Data(contentsOf: directory.appendingPathComponent(Self.manifestName)))
            .flatMap { try? JSONDecoder().decode(Manifest.self, from: $0) }
        entries = (manifest?.examples ?? []).filter {
            FileManager.default.fileExists(atPath: directory.appendingPathComponent($0.image).path)
        }
    }

    public var names: [String] { entries.map(\.image) }

    public func url(for name: String) -> URL? {
        entries.contains { $0.image == name } ? directory.appendingPathComponent(name) : nil
    }

    /// The examples that ship with the app.
    public static func bundled() throws -> ExampleCatalog {
        guard let url = Bundle.module.url(forResource: "Examples", withExtension: nil) else {
            throw CocoaError(.fileNoSuchFile)
        }
        return ExampleCatalog(directory: url)
    }
}
