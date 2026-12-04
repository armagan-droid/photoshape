import CoreGraphics
import Foundation

/// Smart exposure (spec 02 FR-002, FR-009): measure on the subject, protect its bright parts, then aim for a
/// readable subject (plus the example's brightness preference). Pure; the camera applies the result as an
/// exposure target bias and a metering point.
public enum ExposureDecider {
    public enum Reason: String, Sendable, Hashable {
        case none
        case subjectBrightened
        case subjectDarkened
        case highlightsProtected
    }

    public struct Decision: Sendable, Hashable {
        /// New exposure target bias in stops.
        public var bias: Double
        /// Where the camera should meter (normalized, top-left), nil = whole frame.
        public var meteringPoint: CGPoint?
        public var reason: Reason
    }

    /// Mid-gray-ish target for a subject, gamma encoded.
    static let target = 0.47
    /// The brightest part of the subject may reach this, not more.
    static let highlightLimit = 0.92
    static let gain = 0.6
    static let deadband = 0.15
    public static let biasRange: ClosedRange<Double> = -2...1.5
    /// "Değişiklik gerekmez" for a still frame (spec 02 SC-002, plan note): |correction| below this many stops.
    /// Starting value; tuned on the test set and afterwards only narrowed (Constitution, Geliştirme Akışı 5).
    public static let noChangeBand = 0.3

    /// How much one still frame should be brightened (+) or darkened (−), in stops (spec 02 FR-013): toward a readable
    /// subject, never past what its bright parts allow. `decide` moves the live camera by a part of this each round,
    /// so the frame measured on the test set and the live preview follow the same function (FR-005).
    public struct Correction: Sendable, Hashable {
        public var stops: Double
        /// Brightening was cut back to keep the subject's bright parts.
        public var highlightsLimited: Bool
        public var region: CGRect
    }

    public static func correction(grid: LuminanceGrid, subject: CGRect?, exampleOffset: Double = 0) -> Correction? {
        let region = (subject ?? CGRect(x: 0.25, y: 0.25, width: 0.5, height: 0.5))
            .intersection(CGRect(x: 0, y: 0, width: 1, height: 1))
        let values = grid.values(in: region)
        guard !values.isEmpty else { return nil }
        let mean = values.reduce(0, +) / Double(values.count)
        let bright = percentile(values, 0.97)

        let targetLin = linear(target) * pow(2, max(-1, min(1, exampleOffset)))
        let delta = log2(targetLin / max(linear(mean), 0.002))
        let headroom = log2(linear(highlightLimit) / max(linear(bright), 0.002))
        // Never brighter than the subject's bright parts allow (may even darken if they are already too bright).
        return Correction(stops: min(delta, headroom), highlightsLimited: delta - headroom > 0.25, region: region)
    }

    /// - Parameters:
    ///   - grid: brightness of the current frame (already exposed with `currentBias`).
    ///   - subject: subject box in the frame, nil = center of the frame.
    ///   - exampleOffset: brightness preference from the example, in stops (spec 05 FR-009).
    public static func decide(grid: LuminanceGrid, subject: CGRect?, currentBias: Double, exampleOffset: Double = 0) -> Decision {
        guard let c = correction(grid: grid, subject: subject, exampleOffset: exampleOffset) else {
            return Decision(bias: currentBias, meteringPoint: nil, reason: .none)
        }
        let point = CGPoint(x: c.region.midX, y: c.region.midY)
        guard abs(c.stops) >= deadband else {
            return Decision(bias: currentBias, meteringPoint: point, reason: c.highlightsLimited ? .highlightsProtected : reason(for: currentBias))
        }
        let bias = min(biasRange.upperBound, max(biasRange.lowerBound, currentBias + gain * c.stops))
        return Decision(bias: bias, meteringPoint: point, reason: c.highlightsLimited ? .highlightsProtected : reason(for: bias))
    }

    static func reason(for bias: Double) -> Reason {
        bias >= 0.5 ? .subjectBrightened : bias <= -0.5 ? .subjectDarkened : .none
    }

    static func percentile(_ v: [Double], _ p: Double) -> Double {
        let s = v.sorted()
        return s[min(s.count - 1, Int(Double(s.count - 1) * p))]
    }

    static func linear(_ c: Double) -> Double { c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
}

extension LuminanceGrid {
    func values(in rect: CGRect) -> [Double] {
        let x0 = max(0, Int((rect.minX * CGFloat(width)).rounded(.down))), x1 = min(width, Int((rect.maxX * CGFloat(width)).rounded(.up)))
        let y0 = max(0, Int((rect.minY * CGFloat(height)).rounded(.down))), y1 = min(height, Int((rect.maxY * CGFloat(height)).rounded(.up)))
        guard x1 > x0, y1 > y0 else { return [] }
        var out: [Double] = []
        out.reserveCapacity((x1 - x0) * (y1 - y0))
        for y in y0..<y1 { for x in x0..<x1 { out.append(values[y * width + x]) } }
        return out
    }
}
