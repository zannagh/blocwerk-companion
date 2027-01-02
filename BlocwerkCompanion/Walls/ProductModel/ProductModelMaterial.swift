import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers
import simd

/// The one material: a colour, a JPEG, or both.
struct ProductModelMaterial {
    /// The server stores no wider or higher picture than this.
    static let maxPictureSide = 2048

    private(set) var color = SIMD4<Float>.one
    private(set) var picture: CGImage?

    init(json: ProductModelJSON, numbers: ProductModelAccessors) throws {
        let images = json.has("images") ? try json.objects("images") : []
        guard images.allSatisfy({ !$0.has("uri") }) else {
            throw ProductModelReadError()
        }
        let surface = try json.only("materials").object("pbrMetallicRoughness")
        if surface.has("baseColorFactor") {
            let factor = try surface.numbers("baseColorFactor").map { Float(min(max($0, 0), 1)) }
            guard factor.count == 4 else {
                throw ProductModelReadError()
            }
            color = SIMD4(factor[0], factor[1], factor[2], factor[3])
        }
        guard surface.has("baseColorTexture") else {
            return
        }
        let texture = try surface.object("baseColorTexture")
        let image = try json.only("images")
        guard try texture.int("index") == 0, try texture.int("texCoord", or: 0) == 0,
              try json.only("textures").int("source") == 0, image.string("mimeType") == "image/jpeg"
        else {
            throw ProductModelReadError()
        }
        picture = try Self.decoded(try numbers.view(try image.int("bufferView")))
    }

    /// The size is read from the header, before the pixels get their memory.
    private static func decoded(_ data: Data) throws -> CGImage {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              CGImageSourceGetType(source) as String? == UTType.jpeg.identifier,
              let facts = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = facts[kCGImagePropertyPixelWidth] as? Int,
              let height = facts[kCGImagePropertyPixelHeight] as? Int,
              (1...maxPictureSide).contains(width), (1...maxPictureSide).contains(height),
              let image = CGImageSourceCreateImageAtIndex(
                  source, 0, [kCGImageSourceShouldCacheImmediately: true] as CFDictionary)
        else {
            throw ProductModelReadError()
        }
        return image
    }
}
