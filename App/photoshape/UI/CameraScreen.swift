import CaptureKit
import ImageIO
import LookKit
import SwiftUI

/// The camera, set up from the chosen example photo (spec 05 Hikâye 0). Without an example the user first sees the
/// prompt to pick one. Layout (spec 05 "Yerleşim"): the example in the preview's top left corner, the sentence and
/// the lens buttons at the preview's bottom, then the shutter row with the last photo and Örneklerim.
struct CameraScreen: View {
    @Bindable var model: CameraModel
    @Environment(\.scenePhase) private var scenePhase
    @State private var flash = false
    /// Height of the dimmed strip above and below the 4:5 frame; overlays stay inside the frame.
    @State private var frameInset: CGFloat = 0
    /// Sheet hand-offs: the card opens Örneklerim, and a pick in Örneklerim opens the card (spec 05 Hikâye 7).
    @State private var referencesAfterCard = false
    @State private var cardAfterReferences = false
    #if DEBUG
    @State private var developing = false
    #endif

    var body: some View {
        ZStack {
            (onPaper ? Color.cream : Color.night).ignoresSafeArea()
            switch model.access {
            case .unknown: EmptyView()
            case .denied: PermissionDeniedView()
            case .authorized:
                if needsPrompt { ReferencePromptView(store: model.references) } else { camera }
            }
        }
        .fontDesign(.rounded)
        .tint(onPaper ? Color.rust : Color.accent)
        .preferredColorScheme(onPaper ? .light : .dark)
        .task {
            await injectTestReferenceIfAsked()
            await model.references.takeShared()
            await model.activate()
        }
        // The share extension opens photoshape://shared after leaving the picture (spec 08 Hikâye 1.1).
        .onOpenURL { _ in Task { await model.references.takeShared() } }
        .sheet(isPresented: $model.showingReferences, onDismiss: {
            if cardAfterReferences { cardAfterReferences = false; if model.references.current != nil { model.showingCard = true } }
        }) { ReferencesSheet(store: model.references) }
        .sheet(isPresented: $model.showingCard, onDismiss: {
            if referencesAfterCard { referencesAfterCard = false; model.showingReferences = true }
        }) {
            if let reference = model.references.current {
                ExampleCardView(store: model.references, reference: reference, change: {
                    referencesAfterCard = true
                    model.showingCard = false
                }, shootWithout: {
                    model.references.shootWithoutExample()
                    model.showingCard = false
                }, live: model.liveExposure, appBias: model.exposureBias, lensKey: "lens.\(model.selectedLens.rawValue)",
                   currentLens: model.selectedLens.rawValue)
            }
        }
        // Every pick opens the card, not the launch with the last example (spec 05 Hikâye 7.1).
        .onChange(of: model.references.selectionCount) {
            Task { await model.followExampleLens() }
            if model.showingReferences { cardAfterReferences = true } else { model.showingCard = true }
        }
        .onChange(of: scenePhase) { _, phase in
            Task {
                if phase == .active { await model.references.takeShared(); await model.activate() }
                else if phase == .background { await model.deactivate() }
            }
        }
        .sheet(item: $model.reviewing) { capture in
            // Reads the model so the revert note can appear once saving finishes.
            ReviewView(capture: model.lastCapture?.id == capture.id ? model.lastCapture ?? capture : capture,
                       chooseAlternative: { index in model.chooseAlternative(index, of: capture) })
        }
    }

    /// The first screen is cream paper, the camera is dark.
    private var onPaper: Bool { model.access == .authorized && needsPrompt }

    private var needsPrompt: Bool {
        if model.references.showingStart { return true }
        #if DEBUG
        // Launch arguments arrive as strings ("NO"), so read it as a string.
        if UserDefaults.standard.string(forKey: "ReferencePrompt")?.uppercased() == "NO" { return false }
        #endif
        return model.references.current == nil && !model.references.skippedPrompt
    }

    private var camera: some View {
        VStack(spacing: 0) {
            header
            preview
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .padding(.horizontal, 10)
            Spacer(minLength: 6)
            LensPicker(options: model.lensOptions, selected: model.selectedLens, select: model.select)
            Spacer(minLength: 4)
            controls
            Spacer(minLength: 0)
        }
        .overlay(alignment: .top) { noticeBanner }
    }

    /// The name and the way back to the first screen, where the app's own examples are (spec 08 Hikâye 2.4).
    private var header: some View {
        HStack {
            Wordmark().foregroundStyle(Color.cream)
            Spacer()
            Button { model.references.showingStart = true } label: {
                Image(systemName: "house").font(.body.weight(.medium)).foregroundStyle(Color.cream)
                    .frame(width: 44, height: 44).background(Circle().fill(Color.bark))
            }
            .accessibilityLabel(Text("camera.home"))
            .accessibilityIdentifier("homeButton")
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 6)
        .dynamicTypeSize(...DynamicTypeSize.xLarge) // fixed-size buttons
    }

    /// Developer builds: `-UITestReference <sample file>` adds a bundled sample as the example (UI tests cannot
    /// drive the system photo picker reliably).
    private func injectTestReferenceIfAsked() async {
        #if DEBUG
        if let shared = UserDefaults.standard.string(forKey: "UITestSharedSample"),
           let dir = try? LookCatalog.bundled().directory, let data = try? Data(contentsOf: dir.appendingPathComponent(shared)) {
            SharedInbox.put(data)
        }
        guard let name = UserDefaults.standard.string(forKey: "UITestReference"),
              let dir = try? LookCatalog.bundled().directory,
              var data = try? Data(contentsOf: dir.appendingPathComponent(name)) else { return }
        // `-UITestReferenceCameraData YES`: the sample gets iPhone-like camera data (spec 05 Hikâye 8.1).
        if UserDefaults.standard.bool(forKey: "UITestReferenceCameraData") { data = Self.withTestCameraData(data) }
        await model.references.add(imageData: data)
        #endif
    }

    #if DEBUG
    private static func withTestCameraData(_ data: Data) -> Data {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return data }
        let out = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(out, "public.jpeg" as CFString, 1, nil) else { return data }
        let exif: [String: Any] = [
            kCGImagePropertyExifExposureTime as String: 1.0 / 125, kCGImagePropertyExifFNumber as String: 1.78,
            kCGImagePropertyExifISOSpeedRatings as String: [64], kCGImagePropertyExifFocalLength as String: 6.86,
            // `-UITestReferenceFocal35 48`: a telephoto example (spec 11: the camera follows its lens).
            kCGImagePropertyExifFocalLenIn35mmFilm as String: UserDefaults.standard.string(forKey: "UITestReferenceFocal35").flatMap(Int.init) ?? 24,
            kCGImagePropertyExifExposureBiasValue as String: -0.7,
            kCGImagePropertyExifFlash as String: 16,
        ]
        CGImageDestinationAddImage(dest, image, [kCGImagePropertyExifDictionary as String: exif,
                                                 kCGImagePropertyTIFFDictionary as String: [kCGImagePropertyTIFFModel as String: "iPhone 15 Pro"]] as CFDictionary)
        return CGImageDestinationFinalize(dest) ? out as Data : data
    }
    #endif

    private var preview: some View {
        LookPreview(source: model.backend.latestPreviewImage, look: model.currentLook,
                    strength: 1, gains: model.currentGains, renderer: model.renderer, onTap: { point, size in
            model.tapToFocus(viewPoint: point, viewSize: size)
        }, onHold: model.setComparing)
        .aspectRatio(3.0 / 4.0, contentMode: .fit)
        .onGeometryChange(for: CGFloat.self) { proxy in
            CropGeometry.normalizedCrop(aspectWidth: proxy.size.width, aspectHeight: proxy.size.height).y * proxy.size.height
        } action: { frameInset = $0 }
        .overlay { FrameMask().allowsHitTesting(false) }
        // Values that change with every analysis (guidance, match, live subject) are read only by these small
        // layers, so the screen around the preview is not rebuilt four times a second.
        .overlay { GhostLayer(model: model) }
        .overlay { GuidanceLayer(model: model) }
        .animation(.easeInOut(duration: 0.25), value: model.status)
        .animation(.easeInOut(duration: 0.15), value: model.isComparing)
        .overlay { focusMarker.allowsHitTesting(false) }
        .overlay(alignment: .bottom) {
            // The sentence sits at the bottom of the frame, off the subject (spec 04 "Yerleşim").
            SentenceView(model: model).transition(.opacity)
                .padding(.bottom, 10 + frameInset)
        }
        .overlay(alignment: .topLeading) {
            // With an example the corner opens its card; without one, Örneklerim (spec 05 Hikâye 0.2, 7.2).
            ExampleCorner(store: model.references) {
                if model.references.current != nil { model.showingCard = true } else { model.showingReferences = true }
            }
            .padding(10).padding(.top, frameInset)
        }
        #if DEBUG
        .overlay(alignment: .topTrailing) {
            // Developer builds only (spec 03 Hikâye 4.5): the recipe editor.
            Button { developing = true } label: {
                Image(systemName: "slider.horizontal.3").font(.body).foregroundStyle(.white.opacity(0.7))
                    .frame(width: 40, height: 40).background(Circle().fill(.black.opacity(0.35)))
            }
            .padding(10).padding(.top, frameInset)
            .accessibilityLabel(Text("dev.title"))
            .accessibilityIdentifier("devTools")
            .sheet(isPresented: $developing) {
                DeveloperLookView(liveSource: model.backend.latestPreviewImage, renderer: model.renderer, recipe: model.currentLook)
            }
        }
        #endif
        .overlay { Color.white.opacity(flash ? 0.8 : 0).allowsHitTesting(false) }
        .clipped()
        .onChange(of: model.shutterCount) {
            flash = true
            withAnimation(.easeOut(duration: 0.25)) { flash = false }
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: model.shutterCount)
        .sensoryFeedback(.success, trigger: model.readyCount)
    }


    @ViewBuilder private var focusMarker: some View {
        GeometryReader { _ in
            if let marker = model.focusMarker {
                RoundedRectangle(cornerRadius: 4)
                    .stroke(Color.accent, lineWidth: 1.5)
                    .frame(width: 70, height: 70)
                    .position(marker.location)
                    .transition(.opacity)
                    .id(marker.id)
            }
        }
        .animation(.easeOut(duration: 0.2), value: model.focusMarker)
    }

    private var controls: some View {
        HStack {
            Group {
                if let last = model.lastCapture {
                    Button { model.reviewing = last } label: {
                        Image(uiImage: last.thumbnail)
                            .resizable()
                            .aspectRatio(4.0 / 5.0, contentMode: .fill)
                            .frame(width: 50, height: 62).clipped()
                            .printed(edge: 4, bottom: 11)
                    }
                    .accessibilityLabel(Text("camera.lastPhoto"))
                    .accessibilityIdentifier("lastPhoto")
                    .transition(.scale.combined(with: .opacity))
                } else {
                    Color.clear
                }
            }
            .frame(width: 72, height: 72)
            .animation(.spring(duration: 0.3), value: model.lastCapture?.id)

            Spacer()
            ShutterSlot(model: model)
            Spacer()
            // Örneklerim in one tap (spec 05 "Yerleşim" 2).
            Button { model.showingReferences = true } label: {
                Image(systemName: "photo.stack").font(.title3.weight(.medium)).foregroundStyle(Color.ink)
                    .frame(width: 56, height: 56).background(Circle().fill(Color.cream))
            }
            .frame(width: 72, height: 72)
            .accessibilityLabel(Text("references.title"))
            .accessibilityIdentifier("referencesButton")
        }
        .padding(.horizontal, 22)
        .background { StripeBand() }
        // Room for the match under the shutter.
        .padding(.bottom, 24)
        .dynamicTypeSize(...DynamicTypeSize.xLarge) // fixed-size buttons
    }

    @ViewBuilder private var noticeBanner: some View {
        if let notice = model.notice {
            VStack(spacing: 8) {
                switch notice.kind {
                case .saveDenied:
                    Text("save.denied")
                    Button("common.openSettings", action: openSettings).bold().tint(Color.rust)
                case .saveFailed:
                    Text("save.failed")
                }
            }
            .font(.callout)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16).padding(.vertical, 10)
            .foregroundStyle(Color.ink)
            .background(Color.cream, in: RoundedRectangle(cornerRadius: 14))
            .padding(.top, 8).padding(.horizontal, 24)
            .accessibilityIdentifier("notice")
            .transition(.move(edge: .top).combined(with: .opacity))
        }
    }
}

/// Dims everything outside the 4:5 output frame so the user sees what will be cropped (spec 01 Hikâye 1.1).
/// Uses the same geometry as the saved crop (spec 01 FR-002).
struct FrameMask: View {
    var body: some View {
        GeometryReader { geo in
            let crop = CropGeometry.normalizedCrop(aspectWidth: geo.size.width, aspectHeight: geo.size.height)
            let rect = CGRect(x: crop.x * geo.size.width, y: crop.y * geo.size.height,
                              width: crop.w * geo.size.width, height: crop.h * geo.size.height)
            Path { p in
                p.addRect(CGRect(origin: .zero, size: geo.size))
                p.addRect(rect)
            }
            .fill(Color.night.opacity(0.6), style: FillStyle(eoFill: true))
        }
    }
}

struct ShutterButton: View {
    var isLocked = false
    /// The shot matches the example (spec 04 Hikâye 5.3): the rings are full.
    var isReady = false
    /// How close the shot is to the example, 0…1 (spec 08 Hikâye 3); nil without an example subject.
    var match: Double? = nil
    let action: () -> Void
    private static let size: CGFloat = 122

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle().fill(Color.night).frame(width: Self.size, height: Self.size)
                // With an example the stripes fill with the match; without one they are full when the frame is clean (spec 09 Hikâye 6).
                ForEach(0..<3) { i in
                    let ring = Circle().inset(by: 3 + CGFloat(i) * 7)
                    ring.stroke(Color.stripes[i].opacity(0.25), lineWidth: 6)
                    if match != nil || isReady {
                        ring.trim(from: 0, to: isReady ? 1 : (match ?? 0))
                            .stroke(Color.stripes[i], lineWidth: 6)
                            .rotationEffect(.degrees(-90))
                    }
                }
                .frame(width: Self.size - 6, height: Self.size - 6)
                .animation(.easeOut(duration: 0.3), value: match)
                .animation(.easeInOut(duration: 0.25), value: isReady)
                Circle().fill(Color.cream.opacity(isLocked ? 0.5 : 1)).frame(width: 66, height: 66)
                if isLocked {
                    Image(systemName: "lock.fill").font(.title2).foregroundStyle(Color.ink)
                }
            }
        }
        .buttonStyle(ShutterPressStyle())
        .overlay(alignment: .bottom) {
            // Under the shutter, outside its frame, so the row's layout does not move (Hikâye 3.1).
            if let match, match > 0 {
                Text("match.percent \(Int((match * 100).rounded()))")
                    .font(.footnote.weight(.semibold).monospacedDigit())
                    .foregroundStyle(Color.accent)
                    .fixedSize()
                    .offset(y: 20)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityLabel(Text(isLocked ? "camera.shutterLocked" : "camera.shutter"))
        .accessibilityIdentifier("shutter")
        .accessibilityValue(accessibilityValue)
    }

    private var accessibilityValue: Text {
        let percent = match.map { Text("match.percent \(Int(($0 * 100).rounded()))") }
        switch (isReady, percent) {
        case (true, let p?): return Text("camera.ready") + Text(verbatim: ", ") + p
        case (true, nil): return Text("camera.ready")
        case (false, let p?): return p
        case (false, nil): return Text(verbatim: "")
        }
    }
}

private struct ShutterPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.scaleEffect(configuration.isPressed ? 0.92 : 1)
    }
}

/// Lens buttons, under the preview.
struct LensPicker: View {
    let options: [LensOption]
    let selected: LensKind
    let select: (LensOption) -> Void

    var body: some View {
        HStack(spacing: 8) {
            ForEach(options, id: \.kind) { option in
                let isSelected = option.kind == selected
                Button { select(option) } label: {
                    Text(label(for: option.kind))
                        .font(.subheadline.weight(isSelected ? .semibold : .medium))
                        .foregroundStyle(isSelected ? Color.ink : Color.cream)
                        .padding(.horizontal, 18).padding(.vertical, 8)
                        .background(Capsule().fill(isSelected ? Color.accent : Color.bark))
                        .padding(.vertical, 4).contentShape(Rectangle())
                }
                .accessibilityIdentifier("lens.\(option.kind.rawValue)")
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }

    private func label(for kind: LensKind) -> LocalizedStringKey {
        switch kind {
        case .wide: "lens.wide"
        case .normal: "lens.normal"
        case .close: "lens.close"
        }
    }
}

@MainActor func openSettings() {
    if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
}

/// The example's outline; reads the ready state and the live subject, which change with the analysis.
private struct GhostLayer: View {
    let model: CameraModel
    var body: some View {
        if let ref = model.references.current, ref.subject != nil || model.references.ghost(ref.id) != nil {
            GhostOverlay(ghost: model.references.ghost(ref.id), isSilhouette: ref.hasSilhouette == true, aspect: ref.aspect ?? 0.8,
                         isReady: model.isReady, debugLive: model.debugLiveSubject)
                // Examples saved before the silhouette get theirs when first used.
                .task(id: ref.id) {
                    model.references.makeSilhouetteIfMissing(ref.id)
                    model.references.readHorizonIfMissing(ref.id)
                }
        }
    }
}

/// Guidance is drawn, not written (Constitution 2.3.0, spec 09).
private struct GuidanceLayer: View {
    let model: CameraModel
    var body: some View {
        ZStack {
            if !model.showingCard, !model.isComparing, let instruction = model.guidance, let mark = instruction.mark {
                GuidanceMarkView(instruction: instruction, mark: mark)
                    .id(instruction.kind)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: model.guidance?.kind)
        .onChange(of: model.guidance?.kind) {
            // VoiceOver users hear what the mark shows.
            if UIAccessibility.isVoiceOverRunning, let key = model.guidance?.phraseKey {
                AccessibilityNotification.Announcement(String(localized: String.LocalizationValue(key))).post()
            }
        }
    }
}

/// One sentence at a time (Constitution II): comparing > guidance > what the app did. Guidance with a mark is
/// drawn over the preview instead; its sentence shows only when it cannot be drawn (Constitution 2.3.0).
private struct SentenceView: View {
    let model: CameraModel
    var body: some View {
        if model.showingCard {
            EmptyView() // camera sentences wait for the card (spec 05 Hikâye 7.5)
        } else if model.isComparing {
            StatusCaption(key: "compare.without").accessibilityIdentifier("comparing")
        } else if let instruction = model.guidance, instruction.mark == nil {
            GuidanceBanner(instruction: instruction)
        } else if model.guidance == nil, let status = model.status {
            StatusCaption(key: status.key).accessibilityIdentifier("status")
        }
    }
}

/// The shutter with the match ring, which moves with every analysis (spec 08 Hikâye 3).
private struct ShutterSlot: View {
    let model: CameraModel
    var body: some View {
        ShutterButton(isReady: model.isReady, match: model.match == nil ? nil : model.matchValue, action: model.shutter)
    }
}
