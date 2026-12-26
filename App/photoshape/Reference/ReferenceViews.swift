import PhotosUI
import SwiftUI

/// First thing the user sees without an example (spec 05 Hikâye 0.1, spec 08 Hikâye 2): pick a photo, send one
/// from the share menu, or try one of the app's own examples.
struct ReferencePromptView: View {
    @Bindable var store: ReferenceStore
    @State private var item: PhotosPickerItem?

    var body: some View {
        // Scrolls only when large text needs it; the buttons stay at the bottom.
        ScrollView {
        VStack(alignment: .leading, spacing: 24) {
            Wordmark()
            VStack(alignment: .leading, spacing: 10) {
                Text("reference.prompt.title").displayFont(.largeTitle)
                    .fixedSize(horizontal: false, vertical: true)
                Text("reference.prompt.body").foregroundStyle(Color.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, 40)

            HStack(spacing: 12) {
                Image(systemName: "square.and.arrow.up").font(.title3).foregroundStyle(Color.rust)
                    .frame(width: 32, height: 44)
                Text("reference.shareHint").font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 18).fill(Color.sand))
            .accessibilityElement(children: .combine)

            VStack(alignment: .leading, spacing: 10) {
                Text("reference.samples").font(.subheadline.weight(.semibold))
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(ReferenceStore.sampleNames, id: \.self) { name in
                            Button { Task { await store.addSample(name) } } label: {
                                Group {
                                    if let image = ReferenceStore.sampleImage(name) {
                                        Image(uiImage: image).resizable().aspectRatio(contentMode: .fill)
                                    } else { Color.sand }
                                }
                                .frame(width: 110, height: 136).clipped()
                                .printed()
                            }
                            .accessibilityLabel(Text("reference.sample.label"))
                            .accessibilityIdentifier("sample.\(name)")
                        }
                    }
                }
                .scrollClipDisabled()
                .disabled(store.isAnalyzing)
            }

        }
        .padding(.horizontal, 24).padding(.top, 8).padding(.bottom, 16)
        .background(alignment: .topTrailing) { StripeCorner().padding(.top, -70) }
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 14) {
                if store.isAnalyzing {
                    HStack(spacing: 10) {
                        ProgressView().tint(Color.ink)
                        Text("reference.analyzing").font(.footnote).foregroundStyle(Color.inkSoft)
                    }
                    .frame(height: 56)
                } else {
                    ReferencePicker(store: store, item: $item) {
                        Label("reference.pick", systemImage: "photo")
                            .mainButton()
                    }
                    .accessibilityIdentifier("pickReference")
                }
                if store.failedToRead {
                    Text("reference.failed").font(.footnote).foregroundStyle(Color.rust).multilineTextAlignment(.center)
                }
                // Back from the camera with an example: the way out keeps it (spec 08 Hikâye 2.4).
                Button(store.current == nil ? "reference.skip" : "reference.backToCamera") {
                    store.skippedPrompt = true
                    store.showingStart = false
                }
                    .font(.body.weight(.medium)).foregroundStyle(Color.ink)
                    .accessibilityIdentifier("skipReference")
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 24).padding(.top, 8).padding(.bottom, 12)
            .background(Color.cream)
        }
        .foregroundStyle(Color.ink)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("referencePrompt")
        .paywall(store: store)
    }
}

extension View {
    /// The paywall over whatever screen asked to add an example (spec 07 Hikâye 2.3).
    func paywall(store: ReferenceStore) -> some View {
        sheet(isPresented: Binding(get: { store.paywallRequested }, set: { store.paywallRequested = $0 })) {
            if let entitlements = store.entitlements as? StoreEntitlements { PaywallView(store: entitlements) }
        }
    }
}

/// System photo picker: no library permission needed (Constitution I, spec 05 Hikâye 1.1).
struct ReferencePicker<Label: View>: View {
    let store: ReferenceStore
    @Binding var item: PhotosPickerItem?
    @ViewBuilder let label: () -> Label

    var body: some View {
        // With the quota full the same button opens the paywall, so no photo is picked for nothing (Hikâye 5.2).
        if store.mayAddExample {
            PhotosPicker(selection: $item, matching: .images, photoLibrary: .shared()) { label() }
                .onChange(of: item) { _, picked in
                    guard let picked else { return }
                    Task {
                        if let data = try? await picked.loadTransferable(type: Data.self) { await store.add(imageData: data) }
                        item = nil
                    }
                }
        } else {
            Button { store.paywallRequested = true } label: { label() }
        }
    }
}

/// The example in the preview's top left corner (spec 05 "Yerleşim" 1): a tap opens its card, holding shows it
/// bigger until released. Without an example the same corner opens Örneklerim (Hikâye 0.2, 7.2).
struct ExampleCorner: View {
    let store: ReferenceStore
    let open: () -> Void
    @State private var peeking = false

    static let size = CGSize(width: 48, height: 60)

    var body: some View {
        Group {
            if let current = store.current, let image = store.thumbnail(current.id) {
                Image(uiImage: image).resizable().aspectRatio(contentMode: .fill)
                    .frame(width: Self.size.width, height: Self.size.height)
                    .clipped()
                    .printed(edge: 4, bottom: 11)
                    .overlay(alignment: .topLeading) {
                        if peeking { enlarged(image).allowsHitTesting(false) }
                    }
                    .onTapGesture(perform: open)
                    .onLongPressGesture(minimumDuration: 0.25, maximumDistance: 60) {
                        withAnimation(.spring(duration: 0.25)) { peeking = true }
                    } onPressingChanged: { pressing in
                        if !pressing { withAnimation(.easeOut(duration: 0.2)) { peeking = false } }
                    }
                    .accessibilityLabel(Text("reference.current"))
                    .accessibilityHint(Text("reference.corner.hint"))
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction(named: Text("reference.corner.peek")) { peeking.toggle() }
            } else {
                Button(action: open) {
                    Image(systemName: "photo.badge.plus").font(.title3).foregroundStyle(Color.cream)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(Color.night.opacity(0.6)))
                }
                .accessibilityLabel(Text("reference.choose"))
            }
        }
        .accessibilityIdentifier("referenceChip")
    }

    /// Up to 3.5 times the corner, the example's own shape; the stored image is small (Hikâye 6.2).
    private func enlarged(_ image: UIImage) -> some View {
        let aspect = image.size.width / max(image.size.height, 1)
        let height = Self.size.height * 3.5
        return Image(uiImage: image).resizable().aspectRatio(contentMode: .fit)
            .frame(width: height * aspect, height: height)
            .printed(edge: 8, bottom: 26)
            .transition(.scale(scale: 0.3, anchor: .topLeading).combined(with: .opacity))
            .accessibilityHidden(true)
    }
}

/// "Örneklerim": pick another example, add a new one or shoot without one (spec 05 Hikâye 0.2, 6).
struct ReferencesSheet: View {
    @Bindable var store: ReferenceStore
    @Environment(\.dismiss) private var dismiss
    @State private var item: PhotosPickerItem?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ReferencePicker(store: store, item: $item) {
                        Label("references.new", systemImage: "plus").mainButton()
                    }
                    .accessibilityIdentifier("newReference")
                    if store.isAnalyzing { ProgressView().frame(maxWidth: .infinity) }

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 10)], spacing: 10) {
                        ForEach(store.references) { ref in
                            Button { store.select(ref.id); dismiss() } label: {
                                Group {
                                    if let image = store.thumbnail(ref.id) {
                                        Image(uiImage: image).resizable().aspectRatio(contentMode: .fill)
                                    } else { Color.sand }
                                }
                                .frame(height: 116).frame(minWidth: 0, maxWidth: .infinity).clipped()
                                .printed(edge: 6, bottom: 18)
                                .overlay(RoundedRectangle(cornerRadius: 3)
                                    .stroke(ref.id == store.currentID ? Color.rust : .clear, lineWidth: 3))
                            }
                            .contextMenu {
                                Button("references.delete", systemImage: "trash", role: .destructive) { store.delete(ref.id) }
                            }
                            .accessibilityIdentifier("reference.item")
                        }
                    }

                    Button("references.none") { store.shootWithoutExample(); dismiss() }
                        .frame(maxWidth: .infinity).padding(.top, 8)
                        .accessibilityIdentifier("noReference")
                }
                .padding(20)
            }
            .background(Color.cream.ignoresSafeArea())
            .navigationTitle(Text("references.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("common.close") { dismiss() } }
            }
            .onChange(of: store.currentID) { old, new in if new != nil, old != new, !store.isAnalyzing { dismiss() } }
        }
        .paperScreen()
        .paywall(store: store)
    }
}
