import CaptureKit
import FrameKit
import SwiftUI

/// Guidance drawn over the preview instead of written (Constitution 2.3.0, spec 09). The brain gives the geometry in
/// output-frame coordinates; this view only draws it. The sentence is the VoiceOver label.
struct GuidanceMarkView: View {
    let instruction: GuidanceInstruction
    let mark: GuidanceMark
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let line = StrokeStyle(lineWidth: 2, lineCap: .round)

    var body: some View {
        GeometryReader { geo in
            let crop = CropGeometry.normalizedCrop(aspectWidth: geo.size.width, aspectHeight: geo.size.height)
            let frame = CGRect(x: crop.x * geo.size.width, y: crop.y * geo.size.height,
                               width: crop.w * geo.size.width, height: crop.h * geo.size.height)
            // No shadow over the whole layer: it would be blurred off-screen on every update, next to the camera's own
            // drawing. Lines get a thin dark outline instead, readable on a white table too (FR-004).
            drawing(in: frame)
                .animation(reduceMotion ? nil : .easeOut(duration: 0.25), value: mark)
        }
        .allowsHitTesting(false)
        .accessibilityElement()
        .accessibilityLabel(Text(LocalizedStringKey(instruction.phraseKey)))
        .accessibilityIdentifier("guidance")
        .accessibilityValue(Text(verbatim: instruction.kind))
    }

    private func point(_ p: CGPoint, _ f: CGRect) -> CGPoint { CGPoint(x: f.minX + p.x * f.width, y: f.minY + p.y * f.height) }
    private func rect(_ r: CGRect, _ f: CGRect) -> CGRect {
        CGRect(x: f.minX + r.minX * f.width, y: f.minY + r.minY * f.height, width: r.width * f.width, height: r.height * f.height)
    }

    @ViewBuilder private func drawing(in f: CGRect) -> some View {
        switch mark {
        case .level(let roll):
            level(roll: roll, in: f)
        case .flat(let dx, let dy):
            let c = CGPoint(x: f.midX, y: f.midY), k = f.width * 0.012
            ZStack {
                Circle().outlined(Color.accent.opacity(0.6), style: line).frame(width: 54, height: 54).position(c)
                // A bubble: it sits on the high side, and reaches the middle when the phone is flat.
                Circle().outlined(Color.accent, style: line).frame(width: 54, height: 54)
                    .position(x: c.x - dx * k, y: c.y + dy * k)
                Image(systemName: "plus").font(.caption.bold()).foregroundStyle(Color.accent).position(c)
            }
        case .pitch(let delta):
            pitch(delta: delta, in: f)
        case .edge(let side, let from, let to):
            edge(side, from: from, to: to, in: f)
        case .size(let target), .target(let target):
            Brackets(rect: rect(target, f)).outlined(Color.accent, style: line)
        case .move(let from, let to):
            let a = point(from, f), b = point(to, f)
            ZStack {
                Path { $0.move(to: a); $0.addLine(to: b) }
                    .outlined(Color.accent.opacity(0.6), style: StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [4, 6]))
                Circle().outlined(Color.accent, style: line).frame(width: 40, height: 40).position(b)
                Circle().fill(Color.accent).frame(width: 12, height: 12).position(a)
            }
        case .limb(let from, let to):
            let a = point(from, f), b = point(to, f)
            ZStack {
                Arrow(from: a, to: b, inset: 16).outlined(Color.accent, style: line)
                Circle().outlined(Color.accent, style: line).frame(width: 26, height: 26).position(b)
                Circle().fill(Color.accent).frame(width: 10, height: 10).position(a)
            }
        case .joint(let side, let at, let safe):
            joint(side, at: at, safe: safe, in: f)
        case .light(let light):
            self.light(light, in: f)
        }
    }

    /// The horizon as the camera sees it, against two fixed ticks (Hikâye 1).
    private func level(roll: Double, in f: CGRect) -> some View {
        let c = CGPoint(x: f.midX, y: f.midY), half = f.width * 0.28
        return ZStack {
            Path { p in
                p.move(to: CGPoint(x: c.x - half - 22, y: c.y)); p.addLine(to: CGPoint(x: c.x - half - 6, y: c.y))
                p.move(to: CGPoint(x: c.x + half + 6, y: c.y)); p.addLine(to: CGPoint(x: c.x + half + 22, y: c.y))
            }
            .outlined(Color.accent.opacity(0.7), style: line)
            // A phone turned clockwise sees the horizon turned the other way.
            let a = -roll * .pi / 180, ux = cos(a) * half, uy = sin(a) * half
            Path { p in p.move(to: CGPoint(x: c.x - ux, y: c.y - uy)); p.addLine(to: CGPoint(x: c.x + ux, y: c.y + uy)) }
                .outlined(Color.accent, style: line)
        }
    }

    /// Where to aim, above or below the middle (spec 09 "Örnekli modda işaretler", phone angle).
    private func pitch(delta: Double, in f: CGRect) -> some View {
        let c = CGPoint(x: f.midX, y: f.midY), half = f.width * 0.18
        let offset = max(-0.35, min(0.35, delta / 60)) * f.height
        return ZStack {
            Path { p in p.move(to: CGPoint(x: c.x - half, y: c.y)); p.addLine(to: CGPoint(x: c.x + half, y: c.y)) }
                .outlined(Color.accent.opacity(0.6), style: StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [4, 6]))
            Path { p in p.move(to: CGPoint(x: c.x - half, y: c.y + offset)); p.addLine(to: CGPoint(x: c.x + half, y: c.y + offset)) }
                .outlined(Color.accent, style: line)
            Image(systemName: delta > 0 ? "chevron.compact.down" : "chevron.compact.up")
                .font(.title2).foregroundStyle(Color.accent)
                .position(x: c.x, y: c.y + offset / 2)
        }
    }

    /// A glow along the edge the subject is cut at (Hikâye 3).
    private func edge(_ side: GuidanceMark.Side, from: Double, to: Double, in f: CGRect) -> some View {
        let thickness: CGFloat = 5
        let r: CGRect = switch side {
        case .left: CGRect(x: f.minX, y: f.minY + from * f.height, width: thickness, height: (to - from) * f.height)
        case .right: CGRect(x: f.maxX - thickness, y: f.minY + from * f.height, width: thickness, height: (to - from) * f.height)
        case .top: CGRect(x: f.minX + from * f.width, y: f.minY, width: (to - from) * f.width, height: thickness)
        case .bottom: CGRect(x: f.minX + from * f.width, y: f.maxY - thickness, width: (to - from) * f.width, height: thickness)
        }
        return RoundedRectangle(cornerRadius: thickness / 2).fill(Color.accent)
            .padding(-3).background(RoundedRectangle(cornerRadius: thickness).fill(Color.accent.opacity(0.35))).padding(3)
            .frame(width: r.width, height: r.height)
            .position(x: r.midX, y: r.midY)
    }

    /// A notch where the frame edge crosses a joint, and a short line where to cut instead (Hikâye 5).
    private func joint(_ side: GuidanceMark.Side, at: Double, safe: Double, in f: CGRect) -> some View {
        let notch: CGPoint, safeFrom: CGPoint, safeTo: CGPoint, rotation: Double
        switch side {
        case .bottom:
            notch = CGPoint(x: f.minX + at * f.width, y: f.maxY - 12)
            safeFrom = CGPoint(x: notch.x - 30, y: f.minY + safe * f.height); safeTo = CGPoint(x: notch.x + 30, y: safeFrom.y)
            rotation = 0
        case .left, .right:
            let x = side == .left ? f.minX + 12 : f.maxX - 12
            notch = CGPoint(x: x, y: f.minY + at * f.height)
            safeFrom = CGPoint(x: f.minX + safe * f.width, y: notch.y - 30); safeTo = CGPoint(x: safeFrom.x, y: notch.y + 30)
            rotation = 90
        case .top:
            notch = CGPoint(x: f.minX + at * f.width, y: f.minY + 12)
            safeFrom = CGPoint(x: notch.x - 30, y: f.minY + safe * f.height); safeTo = CGPoint(x: notch.x + 30, y: safeFrom.y)
            rotation = 0
        }
        return ZStack {
            Image(systemName: "scissors").font(.title3.bold()).foregroundStyle(Color.accent)
                .rotationEffect(.degrees(rotation)).position(notch)
            Path { $0.move(to: safeFrom); $0.addLine(to: safeTo) }
                .outlined(Color.accent, style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [5, 5]))
        }
    }

    @ViewBuilder private func light(_ light: GuidanceMark.Light, in f: CGRect) -> some View {
        switch light {
        case .from(let side):
            let left = side == .left
            ZStack {
                LinearGradient(colors: [Color.accent.opacity(0.45), .clear], startPoint: left ? .leading : .trailing,
                               endPoint: left ? .trailing : .leading)
                    .frame(width: f.width * 0.22, height: f.height)
                    .position(x: left ? f.minX + f.width * 0.11 : f.maxX - f.width * 0.11, y: f.midY)
                Image(systemName: "sun.max.fill").font(.title).foregroundStyle(Color.accent)
                    .position(x: left ? f.minX + 28 : f.maxX - 28, y: f.midY)
            }
        case .backlit:
            HStack(spacing: 6) {
                Image(systemName: "arrow.left")
                Image(systemName: "sun.max.fill").font(.title)
                Image(systemName: "arrow.right")
            }
            .foregroundStyle(Color.accent)
            .position(x: f.midX, y: f.minY + 44)
        case .dim:
            Image(systemName: "sun.min").font(.largeTitle).foregroundStyle(Color.accent.opacity(0.8))
                .position(x: f.midX, y: f.minY + 44)
        }
    }
}

/// Four corner brackets around a rectangle.
struct Brackets: Shape {
    var rect: CGRect
    var animatableData: AnimatablePair<AnimatablePair<CGFloat, CGFloat>, AnimatablePair<CGFloat, CGFloat>> {
        get { .init(.init(rect.minX, rect.minY), .init(rect.width, rect.height)) }
        set { rect = CGRect(x: newValue.first.first, y: newValue.first.second, width: newValue.second.first, height: newValue.second.second) }
    }

    func path(in _: CGRect) -> Path {
        let r = rect, l = min(26, min(r.width, r.height) * 0.3)
        var p = Path()
        for (corner, dx, dy) in [(CGPoint(x: r.minX, y: r.minY), 1.0, 1.0), (CGPoint(x: r.maxX, y: r.minY), -1.0, 1.0),
                                 (CGPoint(x: r.minX, y: r.maxY), 1.0, -1.0), (CGPoint(x: r.maxX, y: r.maxY), -1.0, -1.0)] {
            p.move(to: CGPoint(x: corner.x + dx * l, y: corner.y))
            p.addLine(to: corner)
            p.addLine(to: CGPoint(x: corner.x, y: corner.y + dy * l))
        }
        return p
    }
}

/// A line with an arrow head, stopping `inset` short of the end (where a ring sits).
struct Arrow: Shape {
    var from: CGPoint
    var to: CGPoint
    var inset: CGFloat = 0

    func path(in _: CGRect) -> Path {
        let dx = to.x - from.x, dy = to.y - from.y, length = hypot(dx, dy)
        var p = Path()
        guard length > inset + 4 else { return p }
        let ux = dx / length, uy = dy / length
        let tip = CGPoint(x: to.x - ux * inset, y: to.y - uy * inset)
        p.move(to: from); p.addLine(to: tip)
        let head: CGFloat = 9
        for angle in [CGFloat.pi * 0.82, -CGFloat.pi * 0.82] {
            let c = cos(angle), s = sin(angle)
            p.move(to: tip)
            p.addLine(to: CGPoint(x: tip.x + head * (ux * c - uy * s), y: tip.y + head * (ux * s + uy * c)))
        }
        return p
    }
}

extension Shape {
    /// The accent line over a slightly wider dark one, so it reads on any background without a blur.
    func outlined(_ color: Color, style: StrokeStyle) -> some View {
        var under = style
        under.lineWidth += 1.5
        return ZStack {
            stroke(Color.black.opacity(0.45), style: under)
            stroke(color, style: style)
        }
    }
}
