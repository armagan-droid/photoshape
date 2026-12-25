import CoreGraphics
import CoreImage
import Foundation
import Vision

/// Where the horizon lies in an example photo, from the ground in front of the camera (spec 10 "Örneğin kamera
/// yüksekliği"). Things at the camera's own height appear on that line, so it tells how high the phone was held.
/// Nil whenever the ground is not clearly seen: close portraits, tables.
public enum ExampleHorizon {
    /// Share of the lower half that must lie on one ground plane.
    static let minGround = 0.5
    /// The line may move this much (of the picture) when the picture is mirrored or trimmed.
    static let steady = 0.05

    /// Row of the horizon, 0 = top, 1 = bottom of the picture; may lie a little outside it.
    public static func read(_ image: CGImage) async -> Double? {
        await withCheckedContinuation { done in
            PersonSilhouette.queue.async { done.resume(returning: find(in: image)) }
        }
    }

    private static func find(in image: CGImage) -> Double? {
        guard let model = PersonRelief.model() else { return nil }
        func ground(_ picture: CGImage?) -> (row: Double, share: Double)? {
            guard let picture, let raw = PersonRelief.depth(of: picture, model: model) else { return nil }
            let w = Int(raw.extent.width), h = Int(raw.extent.height)
            return horizon(depth: PersonRelief.values(raw, width: w, height: h), width: w, height: h)
        }
        guard let whole = ground(image), whole.share >= minGround,
              let mirrored = ground(mirrored(image)), abs(mirrored.row - whole.row) <= steady else { return nil }
        let w = CGFloat(image.width), h = CGFloat(image.height)
        guard let trimmed = ground(image.cropping(to: CGRect(x: w * 0.1, y: h * 0.1, width: w * 0.8, height: h * 0.8).integral)),
              abs(0.1 + 0.8 * trimmed.row - whole.row) <= steady else { return nil }
        return whole.row
    }

    private static func mirrored(_ image: CGImage) -> CGImage? {
        let i = CIImage(cgImage: image)
        return CIContext().createCGImage(i.oriented(.upMirrored), from: i.extent)
    }

    /// Fits a plane to the lower part of the depth (nearer is larger): the row where it is as far as the farthest
    /// thing in the picture is the horizon. Deterministic.
    static func horizon(depth: [Float], width w: Int, height h: Int) -> (row: Double, share: Double)? {
        guard depth.count == w * h, w > 20, h > 20, !depth.contains(where: { !$0.isFinite }) else { return nil }
        let sorted = depth.sorted()
        let far = Double(sorted[sorted.count / 100]), tolerance = 0.02 * (Double(sorted.last!) - far)
        guard tolerance > 0 else { return nil }
        var points: [SIMD3<Double>] = [] // x, y, depth
        for y in stride(from: Int(Double(h) * 0.55), to: h, by: 3) {
            for x in stride(from: 0, to: w, by: 3) {
                points.append([(Double(x) + 0.5) / Double(w) - 0.5, (Double(y) + 0.5) / Double(h), Double(depth[y * w + x])])
            }
        }
        // depth = a·x + b·y + c
        func on(_ p: SIMD3<Double>, _ q: SIMD3<Double>) -> Bool { abs(p.x * q.x + p.y * q.y + p.z - q.z) < tolerance }
        var seed: UInt64 = 1
        func pick() -> SIMD3<Double> {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return points[Int((seed >> 33) % UInt64(points.count))]
        }
        var best: (count: Int, plane: SIMD3<Double>)?
        for _ in 0..<400 {
            let a = pick(), b = pick(), c = pick()
            guard let p = solve([a.x, a.y, 1, b.x, b.y, 1, c.x, c.y, 1], [a.z, b.z, c.z]), p.y > 0 else { continue }
            let count = points.reduce(0) { $0 + (on(p, $1) ? 1 : 0) }
            if count > best?.count ?? 0 { best = (count, p) }
        }
        guard let rough = best?.plane else { return nil }
        let inliers = points.filter { on(rough, $0) }
        var m = [Double](repeating: 0, count: 9), v = SIMD3<Double>()
        for q in inliers {
            let r: SIMD3<Double> = [q.x, q.y, 1]
            for i in 0..<3 { for j in 0..<3 { m[i * 3 + j] += r[i] * r[j] }; v[i] += r[i] * q.z }
        }
        guard let p = solve(m, v), p.y > 1e-6 else { return nil }
        return ((far - p.z) / p.y, Double(inliers.count) / Double(points.count))
    }

    /// Cramer's rule; `m` row by row.
    private static func solve(_ m: [Double], _ v: SIMD3<Double>) -> SIMD3<Double>? {
        func det(_ m: [Double]) -> Double {
            m[0] * (m[4] * m[8] - m[5] * m[7]) - m[1] * (m[3] * m[8] - m[5] * m[6]) + m[2] * (m[3] * m[7] - m[4] * m[6])
        }
        let d = det(m)
        guard abs(d) > 1e-9 else { return nil }
        return SIMD3((0..<3).map { k in
            var c = m
            for i in 0..<3 { c[i * 3 + k] = v[i] }
            return det(c) / d
        })
    }
}
