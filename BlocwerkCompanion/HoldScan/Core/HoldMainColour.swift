import Foundation
import simd

/// The one main colour of a hold, as the place of its own picture that shows it: the added faces then need no picture
/// of their own, and the model stays one material.
///
/// The colour is found in points spread evenly over the hold's surface. A clearly coloured hold shows its plastic's
/// colour (`HoldPlasticColour`). For any other (grey, white, black) the darkest and the brightest points are left out
/// (shadow, bolt, rubber marks; chalk and glare), and of the rest the middle one of all is taken (the geometric
/// median), where a colour counts more than a grey, as chalk and dirt are.
enum HoldMainColour {
    private static let samples = 4000
    /// This share of the points is left out at each end of the brightness.
    private static let leftOut = 0.15
    /// Pixels round a place that have to show the colour too: the picture is made smaller and packed for sending.
    private static let patch = 3
    private static let places = 600

    static func place(in mesh: HoldMesh, picture: Data) -> SIMD2<Float>? {
        guard let pixels = HoldPicturePixels(picture) else {
            return nil
        }
        let found = coordinates(spreadOver: mesh).map { pixels.pixel(at: $0) }
        let byLight = found.map { (pixel: $0, colour: pixels.colour($0)) }
            .sorted { light($0.colour) < light($1.colour) }
        let plastic = HoldPlasticColour.points(among: byLight.map(\.colour))
        // The plastic may be the darkest there is on a chalked hold.
        let cut = plastic == nil ? Int(Double(byLight.count) * leftOut) : 0
        let kept = byLight.dropFirst(cut).dropLast(cut)
        guard !kept.isEmpty else {
            return nil
        }
        let main = median(of: plastic ?? kept.map(\.colour))
        let step = max(1, kept.count / places)
        let nearest = kept.sorted { simd_distance($0.colour, main) < simd_distance($1.colour, main) }
            .prefix(places * step)
        let best = stride(from: 0, to: nearest.count, by: step)
            .map { nearest[nearest.startIndex + $0].pixel }
            .min { miss(of: $0, from: main, in: pixels) < miss(of: $1, from: main, in: pixels) }
        return best.map { pixels.coordinate(of: $0) }
    }

    /// Texture coordinates of points spread over the surface by area.
    private static func coordinates(spreadOver mesh: HoldMesh) -> [SIMD2<Float>] {
        let total = (0..<mesh.triangleCount).reduce(Float(0)) { $0 + mesh.area(ofTriangle: $1) }
        guard total > 0 else {
            return []
        }
        let step = total / Float(samples)
        var random = SeededGenerator(state: 1)
        var passed = step / 2
        var found: [SIMD2<Float>] = []
        for triangle in 0..<mesh.triangleCount {
            let area = mesh.area(ofTriangle: triangle)
            let corners = (0..<3).map { mesh.textureCoordinates[Int(mesh.indices[triangle * 3 + $0])] }
            while passed < area {
                var (u, v) = (Float.random(in: 0...1, using: &random), Float.random(in: 0...1, using: &random))
                if u + v > 1 {
                    (u, v) = (1 - u, 1 - v)
                }
                found.append(corners[0] + (corners[1] - corners[0]) * u + (corners[2] - corners[0]) * v)
                passed += step
            }
            passed -= area
        }
        return found
    }

    static func light(_ colour: SIMD3<Float>) -> Float {
        simd_dot(colour, [0.2126, 0.7152, 0.0722])
    }

    /// The point with the least sum of distances to all, each counted by how strong its colour is.
    private static func median(of colours: [SIMD3<Float>]) -> SIMD3<Float> {
        var middle = colours.reduce(SIMD3.zero, +) / Float(colours.count)
        for _ in 0..<30 {
            var sum = SIMD3<Float>.zero
            var weights: Float = 0
            for colour in colours {
                let weight = (0.25 + HoldPlasticColour.strength(colour)) / max(simd_distance(colour, middle), 0.01)
                sum += colour * weight
                weights += weight
            }
            middle = sum / weights
        }
        return middle
    }

    /// How far the pixels round a place are from the colour, on average.
    private static func miss(of pixel: SIMD2<Int>, from colour: SIMD3<Float>, in pixels: HoldPicturePixels) -> Float {
        var sum: Float = 0
        for y in -patch...patch {
            for x in -patch...patch {
                sum += simd_distance(pixels.colour(pixel &+ SIMD2(x, y)), colour)
            }
        }
        return sum / Float((2 * patch + 1) * (2 * patch + 1))
    }
}
