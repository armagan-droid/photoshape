import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// "Paylaş → Photoshape" (spec 08 Hikâye 1): takes one picture, keeps it for the app and opens the app.
/// A link is not opened or downloaded (Constitution I); the window says how to send a screenshot instead.
final class ShareViewController: UIViewController {
    private let model = ShareModel()

    override func viewDidLoad() {
        super.viewDidLoad()
        model.done = { [weak self] in self?.extensionContext?.completeRequest(returningItems: nil) }
        model.openApp = { [weak self] url in self?.open(url) ?? false }
        let host = UIHostingController(rootView: ShareView(model: model))
        addChild(host)
        host.view.frame = view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(host.view)
        host.didMove(toParent: self)
        Task { await model.load(extensionContext?.inputItems as? [NSExtensionItem] ?? []) }
    }

    /// Extensions cannot call `UIApplication.open`; the responder chain still reaches the application object.
    private func open(_ url: URL) -> Bool {
        var responder: UIResponder? = self
        let selector = NSSelectorFromString("openURL:options:completionHandler:")
        while let r = responder {
            if let app = r as? UIApplication, app.responds(to: selector) {
                typealias Open = @convention(c) (NSObject, Selector, URL, NSDictionary, Any?) -> Void
                let method = app.method(for: selector)
                unsafeBitCast(method, to: Open.self)(app, selector, url, NSDictionary(), nil)
                return true
            }
            responder = r.next
        }
        return false
    }
}

@MainActor @Observable
final class ShareModel {
    enum State { case loading, ready(UIImage), link, failed, sent }
    var state = State.loading
    var done: () -> Void = {}
    var openApp: (URL) -> Bool = { _ in false }
    private var data: Data?

    func load(_ items: [NSExtensionItem]) async {
        let providers = items.flatMap { $0.attachments ?? [] }
        if let provider = providers.first(where: { $0.hasItemConformingToTypeIdentifier(UTType.image.identifier) }),
           let data = await Self.imageData(provider), let image = UIImage(data: data) {
            // Kept small: the app reads at most 1600 px (spec 05), and the extension's memory is limited.
            self.data = Self.scaled(image, maxSide: 2048)?.jpegData(compressionQuality: 0.9) ?? data
            state = .ready(image)
        } else if providers.contains(where: { $0.hasItemConformingToTypeIdentifier(UTType.url.identifier) }) {
            state = .link
        } else {
            state = .failed
        }
    }

    func send() {
        guard let data, SharedInbox.put(data) else { state = .failed; return }
        if openApp(URL(string: "photoshape://shared")!) { done() } else { state = .sent }
    }

    private static func imageData(_ provider: NSItemProvider) async -> Data? {
        await withCheckedContinuation { continuation in
            provider.loadDataRepresentation(forTypeIdentifier: UTType.image.identifier) { data, _ in
                continuation.resume(returning: data)
            }
        }
    }

    private static func scaled(_ image: UIImage, maxSide: CGFloat) -> UIImage? {
        let side = max(image.size.width, image.size.height)
        guard side > maxSide else { return image }
        let scale = maxSide / side
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        return UIGraphicsImageRenderer(size: size).image { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
    }
}

struct ShareView: View {
    @Bindable var model: ShareModel
    private let accent = Color(red: 1.0, green: 0.706, blue: 0.42)

    var body: some View {
        VStack(spacing: 20) {
            HStack {
                Button("share.ext.cancel") { model.done() }
                Spacer()
            }
            Spacer(minLength: 0)
            switch model.state {
            case .loading:
                ProgressView()
            case .ready(let image):
                Image(uiImage: image).resizable().aspectRatio(contentMode: .fit)
                    .frame(maxHeight: 320).clipShape(RoundedRectangle(cornerRadius: 14))
                Text("share.ext.title").font(.system(.title2, design: .serif)).multilineTextAlignment(.center)
                Button { model.send() } label: {
                    Text("share.ext.open").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(Color.white, in: Capsule()).foregroundStyle(.black)
                }
                .accessibilityIdentifier("share.ext.open")
            case .link:
                message("link", "share.ext.link")
            case .failed:
                message("exclamationmark.triangle", "share.ext.failed")
            case .sent:
                message("checkmark.circle", "share.ext.sent")
                Button("share.ext.done") { model.done() }.font(.headline)
            }
            Spacer(minLength: 0)
        }
        .padding(24)
        .tint(accent)
        .preferredColorScheme(.dark)
        .background(Color.black.ignoresSafeArea())
    }

    private func message(_ symbol: String, _ key: LocalizedStringKey) -> some View {
        VStack(spacing: 14) {
            Image(systemName: symbol).font(.system(size: 40)).foregroundStyle(accent)
            Text(key).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
        }
    }
}
