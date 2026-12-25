import CoreGraphics
import CoreImage
import CoreVideo
import Foundation
import Vision

/// The shape of the people in an example, drawn over the live view so the pose is understood at a glance
/// (spec 04 "Taslak", Constitution 2.6.0). Runs once per example, on the device; never in the live loop.
public enum PersonSilhouette {
    /// Which pixels are people, row by row from the top.
    public struct Mask: Sendable, Equatable {
        public var width: Int
        public var height: Int
        public var pixels: [Bool]
        public init(width: Int, height: Int, pixels: [Bool]) { self.width = width; self.height = height; self.pixels = pixels }
        public var coverage: Double { Double(pixels.count { $0 }) / Double(max(pixels.count, 1)) }
    }

    static let longSide: CGFloat = 720
    /// People covering less of the picture than this are not worth a shape.
    static let minCoverage = 0.005
    /// Without a skeleton or a face, only a person this large counts (a hat from behind), not a passer-by.
    static let minUnseenCoverage = 0.1
    /// Pieces smaller than this share of the biggest one are background people or noise.
    static let minPiece = 0.1
    /// The foreground must hold this share of the person, otherwise it found something else.
    static let minKept = 0.7

    /// One at a time, on its own thread: Vision's mask requests wait for a free Swift concurrency thread, so
    /// blocking those threads (a lock, many calls at once) stops everything (seen on the Mac, 2026-12-24).
    private static let queue = DispatchQueue(label: "photoshape.silhouette", qos: .userInitiated)

    /// - Parameter personKnown: a skeleton or a face was found in the picture.
    public static func mask(in image: CGImage, personKnown: Bool) async -> Mask? {
        await withCheckedContinuation { done in
            queue.async { done.resume(returning: find(in: image, personKnown: personKnown)) }
        }
    }

    private static func find(in image: CGImage, personKnown: Bool) -> Mask? {
        let scale = longSide / CGFloat(max(image.width, image.height, 1))
        let w = Int((CGFloat(image.width) * scale).rounded()), h = Int((CGFloat(image.height) * scale).rounded())
        guard w > 0, h > 0 else { return nil }
        let handler = VNImageRequestHandler(cgImage: image, options: [:])
        let people = VNGeneratePersonInstanceMaskRequest(), foreground = VNGenerateForegroundInstanceMaskRequest()
        // Separately: a failed foreground must not lose the people.
        guard (try? handler.perform([people])) != nil,
              let person = grid(people.results?.first, handler, w, h) else { return nil }
        let front = (try? handler.perform([foreground])) == nil ? nil : grid(foreground.results?.first, handler, w, h)
        let result = combine(person: person, foreground: front, width: w, height: h)
        return personKnown ? (result.coverage >= minCoverage ? result : nil) : (looksLikeOnePerson(result) ? result : nil)
    }

    /// The foreground has the cleaner edge, the person mask says what of it is a person: the cup on the table
    /// stays out. A bag held close stays in.
    static func combine(person: [UInt8], foreground: [UInt8]?, width: Int, height: Int) -> Mask {
        let sure = Mask(width: width, height: height, pixels: person.map { $0 > 127 })
        var result = sure
        if let foreground {
            let near = grown(person.map { $0 > 76 }, width: width, height: height, by: max(width, height) / 50)
            let both = zip(foreground, near).map { $0 > 127 && $1 }
            let kept = zip(both, sure.pixels).count { $0 && $1 }
            if Double(kept) >= minKept * Double(sure.pixels.count { $0 }) { result.pixels = both }
        }
        return cleaned(result)
    }

    /// The mask and the relief that gives it volume; the relief is nil when the depth could not be read.
    public static func shape(in image: CGImage, personKnown: Bool) async -> (mask: Mask, relief: [Float]?)? {
        await withCheckedContinuation { done in
            queue.async {
                let mask = find(in: image, personKnown: personKnown)
                done.resume(returning: mask.map { ($0, PersonRelief.read(image, mask: $0)) })
            }
        }
    }

    /// Without a skeleton or a face the mask may be arms over a table or a cat: only one large, tall shape that
    /// does not come in from the top counts.
    static func looksLikeOnePerson(_ mask: Mask) -> Bool {
        guard mask.coverage >= minUnseenCoverage, regions(of: true, in: mask).count == 1,
              !mask.pixels.prefix(mask.width).contains(true),
              let first = mask.pixels.firstIndex(of: true), let last = mask.pixels.lastIndex(of: true) else { return false }
        return (last / mask.width - first / mask.width) * 2 >= mask.height
    }

    /// Drops loose pieces and fills pinholes.
    static func cleaned(_ mask: Mask) -> Mask {
        var out = mask
        let pieces = regions(of: true, in: mask)
        let biggest = pieces.map(\.count).max() ?? 0
        for piece in pieces where Double(piece.count) < minPiece * Double(biggest) { for i in piece { out.pixels[i] = false } }
        let pinhole = mask.pixels.count / 1000
        for hole in regions(of: false, in: out) where hole.count < pinhole { for i in hole { out.pixels[i] = true } }
        return out
    }

    /// Connected areas (4 neighbours) of the given value.
    static func regions(of value: Bool, in mask: Mask) -> [[Int]] {
        let w = mask.width, h = mask.height
        var seen = [Bool](repeating: false, count: mask.pixels.count)
        var found: [[Int]] = []
        for start in mask.pixels.indices where mask.pixels[start] == value && !seen[start] {
            var area = [start], next = 0
            seen[start] = true
            while next < area.count {
                let i = area[next], x = i % w, y = i / w
                next += 1
                func visit(_ j: Int) { if mask.pixels[j] == value, !seen[j] { seen[j] = true; area.append(j) } }
                if x > 0 { visit(i - 1) }
                if x < w - 1 { visit(i + 1) }
                if y > 0 { visit(i - w) }
                if y < h - 1 { visit(i + w) }
            }
            found.append(area)
        }
        return found
    }

    /// Every pixel within `r` (square) of a set one.
    static func grown(_ pixels: [Bool], width: Int, height: Int, by r: Int) -> [Bool] {
        func pass(_ input: [Bool], count: Int, length: Int, index: (Int, Int) -> Int) -> [Bool] {
            var out = input
            for line in 0..<count {
                var last = -r - 1
                for i in 0..<length { if input[index(line, i)] { last = i }; if i - last <= r { out[index(line, i)] = true } }
                last = length + r + 1
                for i in stride(from: length - 1, through: 0, by: -1) {
                    if input[index(line, i)] { last = i }
                    if last - i <= r { out[index(line, i)] = true }
                }
            }
            return out
        }
        let rows = pass(pixels, count: height, length: width) { $0 * width + $1 }
        return pass(rows, count: width, length: height) { $1 * width + $0 }
    }

    private static let context = CIContext(options: [.workingColorSpace: NSNull()])

    /// Vision's mask of all instances, resized; values 0…255, top row first.
    private static func grid(_ found: VNInstanceMaskObservation?, _ handler: VNImageRequestHandler, _ w: Int, _ h: Int) -> [UInt8]? {
        guard let found, !found.allInstances.isEmpty,
              let buffer = try? found.generateScaledMaskForImage(forInstances: found.allInstances, from: handler) else { return nil }
        let full = CIImage(cvPixelBuffer: buffer, options: [.colorSpace: NSNull()])
        let sized = full.transformed(by: CGAffineTransform(scaleX: CGFloat(w) / full.extent.width, y: CGFloat(h) / full.extent.height))
        var rgba = [UInt8](repeating: 0, count: w * h * 4)
        context.render(sized, toBitmap: &rgba, rowBytes: w * 4, bounds: CGRect(x: 0, y: 0, width: w, height: h),
                       format: .RGBA8, colorSpace: nil)
        return (0..<(w * h)).map { rgba[$0 * 4] }
    }

    /// The shape as the user sees it: the person as a softly lit gray figure (a plain light fill without a
    /// relief) with a colored line around it, on transparent. A thin dark edge keeps the line readable on a
    /// bright scene. No line where the person leaves the picture.
    public static func drawing(_ mask: Mask, relief: [Float]? = nil, line: CGColor) -> CGImage? {
        let bytes = Data(mask.pixels.flatMap { on -> [UInt8] in let v: UInt8 = on ? 255 : 0; return [v, v, v, 255] })
        let extent = CGRect(x: 0, y: 0, width: mask.width, height: mask.height)
        let hard = CIImage(bitmapData: bytes, bytesPerRow: mask.width * 4, size: extent.size, format: .RGBA8, colorSpace: nil)
        // Blur and steepen: a smooth edge instead of stairs.
        let shape = hard.clampedToExtent().applyingGaussianBlur(sigma: 2.5)
            .applyingFilter("CIColorMatrix", parameters: gain(5, bias: -2)).applyingFilter("CIColorClamp")
        func ring(_ radius: Double) -> CIImage {
            shape.applyingFilter("CIMorphologyGradient", parameters: [kCIInputRadiusKey: radius])
                .applyingFilter("CIColorMatrix", parameters: gain(2, bias: 0)).applyingFilter("CIColorClamp")
        }
        func paint(_ color: CIColor, through mask: CIImage, over under: CIImage) -> CIImage {
            CIImage(color: color).applyingFilter("CIBlendWithMask", parameters: [
                kCIInputBackgroundImageKey: CIImage(color: .clear), kCIInputMaskImageKey: mask,
            ]).composited(over: under)
        }
        // A close portrait covers most of the view: a lighter fill, so the live face stays visible.
        let close = mask.coverage > 0.4
        let filled: CIImage
        if let relief, relief.count == mask.pixels.count {
            let alpha: CGFloat = close ? 0.35 : 0.55
            let gray = Data(relief.flatMap { v -> [UInt8] in let b = UInt8(max(0, min(1, v)) * 255); return [b, b, b, 255] })
            let lit = CIImage(bitmapData: gray, bytesPerRow: mask.width * 4, size: extent.size, format: .RGBA8, colorSpace: nil)
                .applyingFilter("CIColorMatrix", parameters: ["inputAVector": CIVector(x: 0, y: 0, z: 0, w: alpha)])
            filled = lit.applyingFilter("CIBlendWithMask", parameters: [
                kCIInputBackgroundImageKey: CIImage(color: .clear), kCIInputMaskImageKey: shape,
            ])
        } else {
            filled = paint(CIColor(red: 1, green: 1, blue: 1, alpha: close ? 0.14 : 0.28), through: shape, over: CIImage(color: .clear))
        }
        let edged = paint(CIColor(red: 0, green: 0, blue: 0, alpha: 0.35), through: ring(4), over: filled)
        let drawn = paint(CIColor(cgColor: line), through: ring(2), over: edged).cropped(to: extent)
        return context.createCGImage(drawn, from: extent, format: .RGBA8, colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!)
    }

    private static func gain(_ k: CGFloat, bias: CGFloat) -> [String: Any] {
        ["inputRVector": CIVector(x: k, y: 0, z: 0, w: 0), "inputGVector": CIVector(x: 0, y: k, z: 0, w: 0),
         "inputBVector": CIVector(x: 0, y: 0, z: k, w: 0), "inputBiasVector": CIVector(x: bias, y: bias, z: bias, w: 0)]
    }
}
