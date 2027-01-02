import MetalKit

/// Draws one shape, only when asked to. Made off the main thread: the first shader takes a while.
final class ProductModelRenderer: Sendable {
    static let colorFormat = MTLPixelFormat.bgra8Unorm_srgb
    static let depthFormat = MTLPixelFormat.depth32Float
    static let samples = 4

    let device: any MTLDevice
    let queue: any MTLCommandQueue
    let mesh: ProductModelMesh
    private let pipeline: any MTLRenderPipelineState
    private let depth: any MTLDepthStencilState
    private let buffers: ProductModelBuffers

    init?(mesh: ProductModelMesh) {
        guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue(),
              let library = try? device.makeLibrary(source: ProductModelShader.source, options: nil),
              let buffers = ProductModelBuffers(mesh: mesh, queue: queue)
        else {
            return nil
        }
        let description = MTLRenderPipelineDescriptor()
        description.vertexFunction = library.makeFunction(name: "productVertex")
        description.fragmentFunction = library.makeFunction(name: "productFragment")
        description.colorAttachments[0].pixelFormat = Self.colorFormat
        description.depthAttachmentPixelFormat = Self.depthFormat
        description.rasterSampleCount = Self.samples
        let depthTest = MTLDepthStencilDescriptor()
        depthTest.depthCompareFunction = .less
        depthTest.isDepthWriteEnabled = true
        guard let pipeline = try? device.makeRenderPipelineState(descriptor: description),
              let depth = device.makeDepthStencilState(descriptor: depthTest)
        else {
            return nil
        }
        (self.device, self.queue, self.mesh, self.buffers) = (device, queue, mesh, buffers)
        (self.pipeline, self.depth) = (pipeline, depth)
    }

    /// Nil where this iPhone cannot draw it: no chip to draw with, no shader, no pipeline or no picture.
    @concurrent
    static func make(mesh: ProductModelMesh) async -> ProductModelRenderer? {
        ProductModelRenderer(mesh: mesh)
    }

    func encode(
        into pass: MTLRenderPassDescriptor, size: CGSize, orbit: ProductModelOrbit, commands: any MTLCommandBuffer
    ) {
        guard size.width > 0, size.height > 0, let encoder = commands.makeRenderCommandEncoder(descriptor: pass) else {
            return
        }
        var uniforms = ProductModelUniforms(mesh: mesh, orbit: orbit, aspect: Float(size.width / size.height))
        let bytes = MemoryLayout<ProductModelUniforms>.stride
        encoder.setRenderPipelineState(pipeline)
        encoder.setDepthStencilState(depth)
        // A glTF triangle's front is the side it turns left on; Metal takes the other one unless told.
        encoder.setFrontFacing(.counterClockwise)
        encoder.setVertexBuffer(buffers.positions, offset: 0, index: 0)
        encoder.setVertexBuffer(buffers.normals, offset: 0, index: 1)
        encoder.setVertexBuffer(buffers.uvs, offset: 0, index: 2)
        encoder.setVertexBytes(&uniforms, length: bytes, index: 3)
        encoder.setFragmentBytes(&uniforms, length: bytes, index: 0)
        encoder.setFragmentTexture(buffers.picture, index: 0)
        encoder.drawIndexedPrimitives(
            type: .triangle, indexCount: mesh.indices.count, indexType: .uint32, indexBuffer: buffers.indices,
            indexBufferOffset: 0)
        encoder.endEncoding()
    }
}
