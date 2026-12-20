import CoreGraphics
import Foundation
import Vision

/// Vision side of spec 11: faces, horizon, scene and subject classification, animals and sharpness of an example.
/// Only produces plain values for `DetailReader` (FR-003). Runs once per example, never in the live loop (FR-007).
public enum DetailDetector {
    public struct Result: Sendable {
        public var details: ExampleDetails
        /// A dog or cat found without a person: a better subject box than object saliency (spec 11 "Konunun adı").
        public var animal: Subject?
    }

    public static func detect(in image: CGImage, subject: Subject?) -> Result {
        let handler = VNImageRequestHandler(cgImage: image, options: [:])
        let faces = VNDetectFaceRectanglesRequest()
        let horizon = VNDetectHorizonRequest()
        let classify = VNClassifyImageRequest()
        let animals = VNRecognizeAnimalsRequest()
        try? handler.perform([faces, horizon, classify, animals])

        let used = DetailReader.usedLabels
        func labels(_ r: VNClassifyImageRequest) -> [String: Double] {
            var out: [String: Double] = [:]
            for o in r.results ?? [] where used.contains(o.identifier) && o.confidence >= 0.05 {
                out[o.identifier] = (Double(o.confidence) * 1000).rounded() / 1000
            }
            return out
        }

        let aspect = Double(image.width) / Double(max(image.height, 1))
        var details = ExampleDetails(aspect: aspect)
        details.faces = (faces.results ?? [])
            .map { ExampleDetails.Face(box: SubjectDetector.flip($0.boundingBox), yaw: $0.yaw?.doubleValue) }
            .sorted { $0.box.height > $1.box.height }
        if let h = horizon.results?.first { details.horizonAngle = Double(h.angle) * 180 / .pi }
        details.labels = labels(classify)

        // The subject alone, when it is a part of the frame (a small cup on a big table).
        if let box = subject?.box, box.width * box.height < 0.6 {
            let crop = VNClassifyImageRequest()
            let flipped = SubjectDetector.flip(box).intersection(CGRect(x: 0, y: 0, width: 1, height: 1))
            if !flipped.isNull, flipped.width > 0.05, flipped.height > 0.05 {
                crop.regionOfInterest = flipped
                try? handler.perform([crop])
                details.subjectLabels = labels(crop)
            }
        }

        // Gray grids for the face's lit side and the sharpness inside and outside the subject.
        if let face = details.faces.first, let grid = LuminanceGrid(image: image, width: 192, height: 240) {
            details.faceBalance = DetailReader.faceBalance(grid, face: face.box)
        }
        var animal: Subject?
        if subject?.kind != .person, let a = (animals.results ?? []).first(where: { obs in
            obs.labels.first.map { ["Dog", "Cat"].contains($0.identifier) && $0.confidence >= 0.6 } ?? false
        }) {
            animal = Subject(kind: .object, box: SubjectDetector.flip(a.boundingBox))
            let kind = a.labels.first?.identifier == "Dog" ? "dog" : "cat"
            details.subjectLabels[kind] = max(details.subjectLabels[kind] ?? 0, Double(a.labels.first?.confidence ?? 0))
        }
        if let box = (animal ?? subject)?.box, let grid = LuminanceGrid(image: image, width: 288, height: 360),
           let s = DetailReader.sharpness(grid, inside: box) {
            details.subjectSharpness = s.inside
            details.backgroundSharpness = s.outside
        }
        return Result(details: details, animal: animal)
    }
}
