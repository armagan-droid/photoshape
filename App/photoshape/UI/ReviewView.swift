import SwiftUI

/// Large view of the last photo with the system share sheet (Hikâye 4).
struct ReviewView: View {
    let capture: CameraModel.LastCapture
    /// "Diğer kareler" (spec 06 Hikâye 3): add another frame of the series as a new photo.
    var chooseAlternative: (Int) -> Void = { _ in }
    @Environment(\.dismiss) private var dismiss
    @State private var showingAlternatives = false
    @State private var hint = RevertHint()
    @State private var choosingInstagram = false
    @State private var fallbackShare = false

    var body: some View {
        NavigationStack {
            VStack {
                Spacer(minLength: 0)
                if let image = UIImage(contentsOfFile: capture.shareURL.path) {
                    if let example = capture.exampleThumbnail {
                        comparison(example: example, yours: image)
                    } else {
                        Image(uiImage: image)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .accessibilityIdentifier("reviewImage")
                    }
                }
                if hint.isVisible {
                    Text("review.revertHint")
                        .font(.footnote)
                        .foregroundStyle(Color.cream.opacity(0.75))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                        .padding(.top, 12)
                        .accessibilityIdentifier("revertHint")
                }
                Spacer(minLength: 0)
                if !capture.alternativeThumbnails.isEmpty {
                    Button { showingAlternatives = true } label: {
                        Label("review.otherFrames", systemImage: "square.stack.3d.down.right").font(.subheadline)
                    }
                    .accessibilityIdentifier("otherFrames")
                    .padding(.bottom, 10)
                }
                if InstagramShare.isInstalled { instagramButton }
                ShareLink(item: capture.shareURL,
                          preview: SharePreview(Text("share.previewTitle"), image: Image(uiImage: capture.thumbnail))) {
                    Label("share.button", systemImage: "square.and.arrow.up")
                        .mainButton(onDark: true)
                }
                .accessibilityIdentifier("share")
                .padding(.horizontal, 32)
                .padding(.bottom, 12)
            }
            .background(Color.night.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("common.close") { dismiss() }.accessibilityIdentifier("close")
                }
            }
        }
        .tint(Color.accent)
        .fontDesign(.rounded)
        .preferredColorScheme(.dark)
        .confirmationDialog("share.instagram", isPresented: $choosingInstagram, titleVisibility: .hidden) {
            Button("share.instagram.post") { Task { await share { await InstagramShare.sharePost(assetID: capture.assetID) } } }
                .accessibilityIdentifier("instagram.post")
            if InstagramShare.canShareStory {
                Button("share.instagram.story") { Task { await share { await InstagramShare.shareStory(photoAt: capture.shareURL) } } }
                    .accessibilityIdentifier("instagram.story")
            }
        }
        .sheet(isPresented: $showingAlternatives) { alternatives }
        .sheet(isPresented: $fallbackShare) {
            ActivitySheet(items: [capture.shareURL]).presentationDetents([.medium, .large])
        }
        .onAppear { hint.evaluate(revertible: capture.revertible) }
        .onChange(of: capture.revertible) { _, revertible in hint.evaluate(revertible: revertible) }
    }
}

extension ReviewView {
    /// "Örnek ve seninki" (spec 08 Hikâye 4): side by side in the app only; what is shared is the user's photo alone.
    func comparison(example: UIImage, yours: UIImage) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 10) {
                panel(example, label: "review.example", highlighted: false).accessibilityIdentifier("reviewExample")
                panel(yours, label: "review.yours", highlighted: true).accessibilityIdentifier("reviewImage")
            }
            if let match = capture.match, match.overall > 0 {
                VStack(alignment: .leading, spacing: 10) {
                    Text("match.percent \(Int((match.overall * 100).rounded()))")
                        .displayFont(.largeTitle).foregroundStyle(Color.cream)
                        .accessibilityIdentifier("reviewMatch")
                    FlowNotes(keys: match.notes)
                }
            }
        }
        .padding(.horizontal, 20)
    }

    private func panel(_ image: UIImage, label: LocalizedStringKey, highlighted: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(uiImage: image).resizable().aspectRatio(4.0 / 5.0, contentMode: .fill)
                .frame(maxWidth: .infinity)
                .aspectRatio(4.0 / 5.0, contentMode: .fit)
                .clipped()
                .overlay { panelEdge(highlighted) }
            Text(label).font(.footnote.weight(highlighted ? .semibold : .regular))
                .foregroundStyle(highlighted ? Color.accent : Color.cream.opacity(0.75))
        }
        .frame(maxWidth: .infinity)
    }

    /// The user's photo is marked with the accent, on its edge so its size stays the example's.
    private func panelEdge(_ highlighted: Bool) -> some View {
        Rectangle().strokeBorder(highlighted ? Color.accent : Color.print, lineWidth: 3)
    }

    var alternatives: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                Text("review.otherFrames.hint").font(.footnote).foregroundStyle(Color.inkSoft)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 10)], spacing: 10) {
                    ForEach(Array(capture.alternativeThumbnails.enumerated()), id: \.offset) { index, image in
                        Button {
                            showingAlternatives = false
                            chooseAlternative(index)
                        } label: {
                            Image(uiImage: image).resizable().aspectRatio(4.0 / 5.0, contentMode: .fill)
                                .frame(height: 150).clipped().printed(edge: 5, bottom: 14)
                        }
                        .accessibilityIdentifier("otherFrame")
                    }
                }
                Spacer()
            }
            .padding(20)
            .background(Color.cream.ignoresSafeArea())
            .navigationTitle(Text("review.otherFrames"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("common.close") { showingAlternatives = false } } }
        }
        .presentationDetents([.medium])
        .paperScreen()
    }

    /// Two taps to Instagram's post screen (spec 07 SC-001): this button, then "Post".
    var instagramButton: some View {
        Button { choosingInstagram = true } label: {
            Label("share.instagram", systemImage: "camera.circle")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(LinearGradient(colors: [.purple, .pink, .orange], startPoint: .leading, endPoint: .trailing), in: Capsule())
                .foregroundStyle(.white)
        }
        .accessibilityIdentifier("instagram")
        .padding(.horizontal, 32)
        .padding(.bottom, 8)
    }

    /// Instagram's way first; the system share sheet when it does not work (Hikâye 1.5).
    func share(_ attempt: () async -> Bool) async {
        if await !attempt() { fallbackShare = true }
    }
}

/// Tells the user, on their first few photos, that the full frame is kept and can be restored in Photos
/// (spec 01 Hikâye 4.3, FR-012). Decided once per review; only for photos that really are revertible.
struct RevertHint {
    static let key = "revertHintShownCount"
    static let limit = 3
    private var decided = false
    private(set) var isVisible = false

    mutating func evaluate(revertible: Bool, defaults: UserDefaults = .standard) {
        guard !decided, revertible else { return }
        decided = true
        let shown = defaults.integer(forKey: Self.key)
        guard shown < Self.limit else { return }
        defaults.set(shown + 1, forKey: Self.key)
        isVisible = true
    }
}

/// Shown instead of a black screen when camera access was declined (Hikâye 5.2).
struct PermissionDeniedView: View {
    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: "camera.fill").font(.system(size: 44)).foregroundStyle(Color.accent)
            Text("camera.denied.title").displayFont(.title2).foregroundStyle(Color.cream)
            Text("camera.denied.body").multilineTextAlignment(.center).foregroundStyle(Color.cream.opacity(0.85))
            Button("common.openSettings", action: openSettings)
                .buttonStyle(.borderedProminent).foregroundStyle(Color.ink)
                .accessibilityIdentifier("openSettings")
        }
        .padding(32)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("cameraDenied")
    }
}

/// The match notes as small capsules that wrap (spec 08 Hikâye 4.1).
private struct FlowNotes: View {
    let keys: [String]
    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) { chips }
            VStack(alignment: .leading, spacing: 8) { chips }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("reviewNotes")
    }

    @ViewBuilder private var chips: some View {
        ForEach(keys, id: \.self) { key in
            Text(LocalizedStringKey(key)).font(.footnote)
                .foregroundStyle(Color.cream.opacity(key.hasSuffix(".off") ? 0.75 : 1))
                .padding(.horizontal, 12).padding(.vertical, 6)
                .background(Capsule().fill(Color.bark))
        }
    }
}
