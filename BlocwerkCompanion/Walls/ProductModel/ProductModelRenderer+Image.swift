import MetalKit

extension ProductModelRenderer {
    /// One view as a picture, with nothing behind the hold; what the tests look at.
    func image(width: Int, height: Int, orbit: ProductModelOrbit) -> CGImage? {
        func target(_ format: MTLPixelFormat, samples: Int) -> (any MTLTexture)? {
            let description = MTLTextureDescriptor.texture2DDescriptor(
                pixelFormat: format, width: width, height: height, mipmapped: false)
            description.usage = .renderTarget
            description.sampleCount = samples
            description.textureType = samples > 1 ? .type2DMultisample : .type2D
            description.storageMode = samples > 1 ? .private : .shared
            return device.makeTexture(descriptor: description)
        }
        guard let resolved = target(Self.colorFormat, samples: 1),
              let color = target(Self.colorFormat, samples: Self.samples),
              let depth = target(Self.depthFormat, samples: Self.samples),
              let commands = queue.makeCommandBuffer()
        else {
            return nil
        }
        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = color
        pass.colorAttachments[0].resolveTexture = resolved
        pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        pass.colorAttachments[0].storeAction = .multisampleResolve
        pass.depthAttachment.texture = depth
        pass.depthAttachment.loadAction = .clear
        pass.depthAttachment.clearDepth = 1
        encode(into: pass, size: CGSize(width: width, height: height), orbit: orbit, commands: commands)
        commands.commit()
        commands.waitUntilCompleted()
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        resolved.getBytes(&pixels, bytesPerRow: width * 4, from: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0)
        let layout = CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        return CGDataProvider(data: Data(pixels) as CFData).flatMap {
            CGImage(
                width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4,
                space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGBitmapInfo(rawValue: layout), provider: $0,
                decode: nil, shouldInterpolate: false, intent: .defaultIntent)
        }
    }
}
