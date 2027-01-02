import Foundation

/// The numbers of the file: every offset, length and count is checked against the bytes that are there first.
struct ProductModelAccessors {
    private let accessors: [ProductModelJSON]
    private let views: [ProductModelJSON]
    private let binary: Data
    private let length: Int

    init(json: ProductModelJSON, binary: Data) throws {
        let buffer = try json.only("buffers")
        length = try buffer.int("byteLength")
        guard !buffer.has("uri"), length > 0, length <= binary.count else {
            throw ProductModelReadError()
        }
        accessors = try json.objects("accessors")
        views = try json.objects("bufferViews")
        self.binary = binary
    }

    /// The bytes of a buffer view.
    func view(_ index: Int) throws -> Data {
        guard views.indices.contains(index) else {
            throw ProductModelReadError()
        }
        let view = views[index]
        let offset = try view.int("byteOffset", or: 0)
        let count = try view.int("byteLength")
        guard try view.int("buffer") == 0, !view.has("byteStride"), offset >= 0, count > 0, count <= length,
              offset <= length - count
        else {
            throw ProductModelReadError()
        }
        return binary.subdata(in: offset..<offset + count)
    }

    func floats(_ index: Int, type: String, width: Int, atMost: Int) throws -> [Float] {
        let (bytes, count) = try entries(index, type: type, component: 5126, size: width * 4, atMost: atMost)
        let values = bytes.withUnsafeBytes { raw in
            (0..<count * width).map {
                Float(bitPattern: UInt32(littleEndian: raw.loadUnaligned(fromByteOffset: $0 * 4, as: UInt32.self)))
            }
        }
        guard values.allSatisfy(\.isFinite) else {
            throw ProductModelReadError()
        }
        return values
    }

    /// The corners of the triangles, each one of the `points`.
    func indices(_ index: Int, points: Int, atMost: Int) throws -> [UInt32] {
        let (bytes, count) = try entries(index, type: "SCALAR", component: 5125, size: 4, atMost: atMost)
        let values = bytes.withUnsafeBytes { raw in
            (0..<count).map { UInt32(littleEndian: raw.loadUnaligned(fromByteOffset: $0 * 4, as: UInt32.self)) }
        }
        guard count % 3 == 0, values.allSatisfy({ $0 < points }) else {
            throw ProductModelReadError()
        }
        return values
    }

    private func entries(_ index: Int, type: String, component: Int, size: Int, atMost: Int) throws -> (Data, Int) {
        guard accessors.indices.contains(index) else {
            throw ProductModelReadError()
        }
        let accessor = accessors[index]
        let count = try accessor.int("count")
        guard accessor.string("type") == type, try accessor.int("componentType") == component,
              !accessor.has("sparse"), !accessor.has("byteOffset"), count > 0, count <= atMost
        else {
            throw ProductModelReadError()
        }
        let bytes = try view(try accessor.int("bufferView"))
        guard count * size <= bytes.count else {
            throw ProductModelReadError()
        }
        return (bytes, count)
    }
}
