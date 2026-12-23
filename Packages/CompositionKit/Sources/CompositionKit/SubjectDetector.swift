import CoreGraphics
import CoreVideo
import Foundation
import ImageIO
import Vision

/// Finds the main subject with Apple Vision, on the device (spec 04 FR-K1, Constitution I/V):
/// the largest person (with pose) if there is one, otherwise the most salient object.
public enum SubjectDetector {
    /// The main subject and every person in the foreground (spec 10), left to right.
    public struct Detection: Sendable {
        public var main: Subject?
        public var people: [Subject]
        public init(main: Subject?, people: [Subject]) { self.main = main; self.people = people }
    }

    /// A person shorter than this share of the tallest one is in the background and is not counted (spec 10).
    public static let backgroundShare: CGFloat = 0.4
    /// More people than this are not tracked one by one; the guide then treats the scene as a crowd.
    public static let maxPeople = 10

    public static func detect(in image: CGImage) -> Subject? { detectAll(in: image).main }

    public static func detectAll(in image: CGImage) -> Detection {
        detect(handler: VNImageRequestHandler(cgImage: image, options: [:]))
    }

    public static func detect(in buffer: CVPixelBuffer, orientation: CGImagePropertyOrientation) -> Subject? {
        detect(handler: VNImageRequestHandler(cvPixelBuffer: buffer, orientation: orientation, options: [:])).main
    }

    private static let visionLock = NSLock()

    static func detect(handler: VNImageRequestHandler) -> Detection {
        let poseRequest = VNDetectHumanBodyPoseRequest()
        let saliency = VNGenerateObjectnessBasedSaliencyImageRequest()
        // One at a time: with many pose requests at once Vision silently returns fewer people, without an error
        // (measured on the Mac, 2026-12-23). The live loop and an example being read may overlap.
        visionLock.withLock { try? handler.perform([poseRequest, saliency]) }

        let poses = (poseRequest.results ?? []).compactMap(pose(from:))
        let people = foreground(poses.compactMap { p in p.bounds.map { Subject(kind: .person, box: $0, pose: p) } })
        if let biggest = people.max(by: { $0.box.height < $1.box.height }) {
            return Detection(main: biggest, people: people)
        }
        let objects = (saliency.results?.first?.salientObjects ?? []).map { flip($0.boundingBox) }
        if let largest = objects.max(by: { $0.width * $0.height < $1.width * $1.height }) {
            return Detection(main: Subject(kind: .object, box: largest), people: [])
        }
        return Detection(main: nil, people: [])
    }

    /// People in the foreground: not much smaller than the tallest, at most `maxPeople`, left to right.
    public static func foreground(_ people: [Subject]) -> [Subject] {
        guard let tallest = people.map(\.box.height).max() else { return [] }
        let near = people.filter { $0.box.height >= tallest * backgroundShare }.sorted { $0.box.height > $1.box.height }
        return Array(near.prefix(maxPeople)).sorted { $0.box.midX < $1.box.midX }
    }

    static let names: [VNHumanBodyPoseObservation.JointName: Joint] = [
        .nose: .nose, .neck: .neck, .leftEye: .leftEye, .rightEye: .rightEye, .leftEar: .leftEar, .rightEar: .rightEar,
        .leftShoulder: .leftShoulder, .rightShoulder: .rightShoulder, .leftElbow: .leftElbow, .rightElbow: .rightElbow,
        .leftWrist: .leftWrist, .rightWrist: .rightWrist, .root: .root, .leftHip: .leftHip, .rightHip: .rightHip,
        .leftKnee: .leftKnee, .rightKnee: .rightKnee, .leftAnkle: .leftAnkle, .rightAnkle: .rightAnkle,
    ]

    static func pose(from observation: VNHumanBodyPoseObservation) -> BodyPose? {
        guard let points = try? observation.recognizedPoints(.all) else { return nil }
        var joints: [Joint: CGPoint] = [:]
        for (name, point) in points where point.confidence > 0.3 {
            if let joint = names[name] { joints[joint] = CGPoint(x: point.location.x, y: 1 - point.location.y) }
        }
        return joints.count >= 4 ? BodyPose(joints: joints) : nil
    }

    /// Vision boxes have a bottom-left origin.
    static func flip(_ r: CGRect) -> CGRect { CGRect(x: r.minX, y: 1 - r.maxY, width: r.width, height: r.height) }
}
