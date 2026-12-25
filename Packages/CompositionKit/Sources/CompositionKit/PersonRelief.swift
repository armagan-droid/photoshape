import CoreGraphics
import CoreImage
import CoreML
import Foundation
import Vision

/// Gives the silhouette volume: which arm is in front, which way the body turns (spec 04 "Taslak" 8).
/// The depth comes from Depth Anything V2 Small, on the device, once per example. It is relative (nearer is
/// larger), not in meters. `ExampleHorizon` reads the ground from the same model.
enum PersonRelief {
    /// The model is loaded for one example and let go: it is large and rarely needed.
    static func model() -> VNCoreMLModel? {
        guard let url = Bundle.module.url(forResource: "DepthAnythingV2SmallF16", withExtension: "mlmodelc", subdirectory: "Depth") else { return nil }
        let configuration = MLModelConfiguration()
        #if targetEnvironment(simulator)
        configuration.computeUnits = .cpuOnly
        #endif
        guard let ml = try? MLModel(contentsOf: url, configuration: configuration) else { return nil }
        return try? VNCoreMLModel(for: ml)
    }

    private static let context = CIContext(options: [.workingColorSpace: NSNull()])

    /// Brightness 0…1 of the lit figure for every pixel of the mask, top row first.
    static func read(_ image: CGImage, mask: PersonSilhouette.Mask) -> [Float]? {
        guard let model = model(), let raw = depth(of: image, model: model) else { return nil }
        let w = mask.width, h = mask.height
        let sized = raw.transformed(by: CGAffineTransform(scaleX: CGFloat(w) / raw.extent.width, y: CGFloat(h) / raw.extent.height))
        // The model's own fine texture is not the body: smooth it away.
        let smooth = sized.clampedToExtent().applyingGaussianBlur(sigma: Double(max(w, h)) / 95)
        return lit(depth: values(smooth, width: w, height: h), mask: mask)
    }

    /// The model's depth picture at the model's own size.
    static func depth(of image: CGImage, model: VNCoreMLModel) -> CIImage? {
        let request = VNCoreMLRequest(model: model)
        request.imageCropAndScaleOption = .scaleFill
        guard (try? VNImageRequestHandler(cgImage: image, options: [:]).perform([request])) != nil,
              let buffer = (request.results?.first as? VNPixelBufferObservation)?.pixelBuffer else { return nil }
        return CIImage(cvPixelBuffer: buffer, options: [.colorSpace: NSNull()])
    }

    /// One value per pixel, top row first.
    static func values(_ picture: CIImage, width w: Int, height h: Int) -> [Float] {
        var rgba = [Float](repeating: 0, count: w * h * 4)
        context.render(picture, toBitmap: &rgba, rowBytes: w * 16, bounds: CGRect(x: 0, y: 0, width: w, height: h),
                       format: .RGBAf, colorSpace: nil)
        return (0..<(w * h)).map { rgba[$0 * 4] }
    }

    /// Light from the upper left on the surface the depth describes. Nil when the person's depth is flat.
    static func lit(depth: [Float], mask: PersonSilhouette.Mask) -> [Float]? {
        let w = mask.width, h = mask.height
        guard depth.count == w * h, w > 2, h > 2 else { return nil }
        let own = zip(depth, mask.pixels).filter { $0.1 && $0.0.isFinite }.map(\.0).sorted()
        guard own.count > 100 else { return nil }
        let range = own[own.count * 19 / 20] - own[own.count / 20]
        guard range > 0.005 else { return nil }
        // The same body depth gives the same relief whatever the picture's size.
        let strength = Float(max(w, h)) * 0.14 / range
        var out = [Float](repeating: 0, count: w * h)
        for y in 0..<h {
            for x in 0..<w where mask.pixels[y * w + x] {
                let dx = depth[y * w + min(w - 1, x + 1)] - depth[y * w + max(0, x - 1)]
                let dy = depth[min(h - 1, y + 1) * w + x] - depth[max(0, y - 1) * w + x]
                let nx = -dx * strength, ny = -dy * strength
                let light = (-0.45 * nx - 0.55 * ny + 0.7) / (nx * nx + ny * ny + 1).squareRoot()
                out[y * w + x] = max(0.18, min(1, light + 0.1))
            }
        }
        return out
    }
}
