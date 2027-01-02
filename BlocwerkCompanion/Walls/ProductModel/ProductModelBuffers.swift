import MetalKit

/// The shape's numbers and picture in the graphics chip's memory.
/// Written once while made and only read after, so they may cross threads.
struct ProductModelBuffers: @unchecked Sendable {
    let positions: any MTLBuffer
    let normals: any MTLBuffer
    let uvs: any MTLBuffer
    let indices: any MTLBuffer
    let picture: (any MTLTexture)?

    init?(mesh: ProductModelMesh, queue: any MTLCommandQueue) {
        let device = queue.device
        func buffer<T>(_ values: [T]) -> (any MTLBuffer)? {
            values.withUnsafeBytes { raw in
                raw.baseAddress.flatMap { device.makeBuffer(bytes: $0, length: raw.count) }
            }
        }
        // The shader reads three numbers a point; a `SIMD3` takes four.
        let flat = { (values: [SIMD3<Float>]) in values.flatMap { [$0.x, $0.y, $0.z] } }
        guard let positions = buffer(flat(mesh.positions)),
              let normals = buffer(mesh.normals.isEmpty ? [0, 0, 0] : flat(mesh.normals)),
              let uvs = buffer(mesh.uvs), let indices = buffer(mesh.indices)
        else {
            return nil
        }
        (self.positions, self.normals, self.uvs, self.indices) = (positions, normals, uvs, indices)
        guard let image = mesh.picture else {
            picture = nil
            return
        }
        guard let texture = Self.texture(of: image, queue: queue) else {
            return nil
        }
        picture = texture
    }

    /// sRGB, rows from the top, with its smaller copies.
    private static func texture(of image: CGImage, queue: any MTLCommandQueue) -> (any MTLTexture)? {
        let (width, height) = (image.width, image.height)
        var pixels = [UInt8](repeating: 255, count: width * height * 4)
        let space = CGColorSpace(name: CGColorSpace.sRGB)!
        let drawn = pixels.withUnsafeMutableBytes { raw -> Bool in
            let context = CGContext(
                data: raw.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            context?.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return context != nil
        }
        let description = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .rgba8Unorm_srgb, width: width, height: height, mipmapped: true)
        guard drawn, let texture = queue.device.makeTexture(descriptor: description) else {
            return nil
        }
        texture.replace(
            region: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0, withBytes: pixels, bytesPerRow: width * 4)
        if texture.mipmapLevelCount > 1, let commands = queue.makeCommandBuffer(),
           let blit = commands.makeBlitCommandEncoder() {
            blit.generateMipmaps(for: texture)
            blit.endEncoding()
            commands.commit()
        }
        return texture
    }
}
