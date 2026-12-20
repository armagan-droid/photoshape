import CompositionKit
import SwiftUI

/// "Bu fotoğraf nasıl çekilmiş?" (spec 05 Hikâye 7, Constitution 2.0.0 II). Shows only what `ExampleReading`
/// says: lines it could not read are simply absent (7.3). Information and navigation only, no shooting control.
struct ExampleCardView: View {
    let store: ReferenceStore
    let reference: ReferenceStore.Reference
    let change: () -> Void
    let shootWithout: () -> Void
    /// For the settings section (Hikâye 8.5): the camera now and what the app applies.
    var live: LiveExposure?
    var appBias = 0.0
    var lensKey = "lens.normal"
    /// The camera's lens now (`LensKind` raw value): the card says it switched, or asks to switch (spec 11 karar 1).
    var currentLens: String?
    @Environment(\.dismiss) private var dismiss

    @State private var showingDetails = false

    var body: some View {
        let reading = reference.reading(currentLens: currentLens)
        let summary = store.summary(for: reference.id)
        NavigationStack {
            ScrollView {
                // Layout (spec 05 "Yerleşim" 4–6): summary, steps, then details; the buttons stay at the bottom.
                VStack(alignment: .leading, spacing: 18) {
                    header
                    if let summary { SummaryView(text: summary) }
                    steps(reading.steps)
                    if summary == nil { lines(reading) }
                    details(reading, linesInside: summary != nil)
                }
                .padding(20)
            }
            .safeAreaInset(edge: .bottom) { buttons }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("common.close") { dismiss() } }
            }
        }
        .presentationDetents([.fraction(0.72), .large])
        .presentationDragIndicator(.visible)
        .preferredColorScheme(.dark)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("exampleCard")
        // Older examples and a changed language get their summary when the card is opened (FR-028, 9.5).
        .task { store.summarize(reference.id); store.readDetailsIfMissing(reference.id) }
    }

    private func lines(_ reading: ExampleReading) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(reading.lines, id: \.topic) { line in
                LineRow(line: line).accessibilityIdentifier("card.line.\(line.topic.rawValue)")
            }
        }
    }

    /// "Ayrıntılar": closed at first (Yerleşim 5). The settings, and the reading lines when a summary tells them.
    private func details(_ reading: ExampleReading, linesInside: Bool) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) { showingDetails.toggle() }
            } label: {
                HStack {
                    Text("card.details").font(.headline)
                    Spacer()
                    Image(systemName: "chevron.down").font(.subheadline.weight(.semibold))
                        .rotationEffect(.degrees(showingDetails ? 180 : 0))
                }
                .contentShape(Rectangle())
            }
            .foregroundStyle(.white)
            .accessibilityIdentifier("card.details")
            .accessibilityValue(Text(showingDetails ? "card.details.open" : "card.details.closed"))
            if showingDetails {
                if linesInside { lines(reading) }
                ExampleSettingsView(settings: reference.settings, measurements: reference.measurements,
                                    live: live, appBias: appBias, lensKey: lensKey, distance: reading.distanceMeters)
            }
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 14) {
            if let image = store.thumbnail(reference.id) {
                Image(uiImage: image).resizable().aspectRatio(contentMode: .fill)
                    .frame(width: 48, height: 60).clipShape(RoundedRectangle(cornerRadius: 8))
            }
            Text("card.title").font(.display(.title)).fixedSize(horizontal: false, vertical: true)
        }
    }

    private func steps(_ keys: [String]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("card.steps").font(.headline)
            ForEach(Array(keys.enumerated()), id: \.offset) { index, key in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text("\(index + 1)").font(.subheadline.monospacedDigit().bold())
                        .frame(width: 24, height: 24).background(Circle().fill(Color.accent)).foregroundStyle(.black)
                    Text(LocalizedStringKey(key)).fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("card.step")
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(.white.opacity(0.08)))
    }

    /// Fixed under the scrolling content (Yerleşim 6).
    private var buttons: some View {
        VStack(spacing: 12) {
            Button { dismiss() } label: {
                Text("card.start").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12)
                    .background(Color.white, in: Capsule()).foregroundStyle(.black)
            }
            .accessibilityIdentifier("card.start")
            HStack {
                Button("card.change", action: change).accessibilityIdentifier("card.change")
                Spacer()
                Button("card.none", action: shootWithout).accessibilityIdentifier("card.none")
            }
            .font(.subheadline)
            .foregroundStyle(.white.opacity(0.85))
        }
        .padding(.horizontal, 20).padding(.top, 12).padding(.bottom, 8)
        .background(.bar)
    }
}

private struct LineRow: View {
    let line: ExampleReading.Line

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol).font(.title3).frame(width: 28).foregroundStyle(Color.accent)
            VStack(alignment: .leading, spacing: 2) {
                // A plain String variable: an interpolated literal would become the format key "reading.topic.%@".
                Text(LocalizedStringKey(titleKey)).font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.6)).textCase(.uppercase)
                sentences.fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var titleKey: String { "reading.topic." + line.topic.rawValue }

    /// The line's short sentences, one after the other.
    private var sentences: Text {
        var text = Text(LocalizedStringKey(line.phraseKeys.first ?? ""))
        for key in line.phraseKeys.dropFirst() { text = text + Text(verbatim: " ") + Text(LocalizedStringKey(key)) }
        return text
    }

    private var symbol: String {
        switch line.topic {
        case .light: "sun.max"
        case .tone: "circle.lefthalf.filled"
        case .color: "paintpalette"
        case .camera: "camera.viewfinder"
        case .subject: "viewfinder.rectangular"
        }
    }
}

/// "Kısaca": the on-device model's summary, marked as written with Apple Intelligence (spec 05 FR-030).
private struct SummaryView: View {
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("card.summary.title").font(.headline)
            Text(text).fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("card.summary.text")
            Label("card.summary.note", systemImage: "sparkles")
                .font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("card.summary")
    }
}
