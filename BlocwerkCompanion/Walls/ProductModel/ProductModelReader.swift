import Foundation

/// Reads the binary glTF the server writes: a header, the JSON chunk and one binary chunk holding one mesh and at most
/// one JPEG. The file is data from outside: anything else is refused, and every number is checked before it is used.
enum ProductModelReader {
    static let maxBytes = 5 * 1024 * 1024
    static let maxJSONBytes = 256 * 1024

    static func read(_ data: Data) throws -> ProductModelMesh {
        guard data.count >= 28, data.count <= maxBytes else {
            throw ProductModelReadError()
        }
        let file = Data(data)
        func word(_ offset: Int) -> Int {
            Int(file.withUnsafeBytes { UInt32(littleEndian: $0.loadUnaligned(fromByteOffset: offset, as: UInt32.self)) })
        }
        let textBytes = word(12)
        guard word(0) == 0x4654_6C67, word(4) == 2, word(8) == file.count, word(16) == 0x4E4F_534A,
              textBytes > 0, textBytes <= maxJSONBytes, textBytes <= file.count - 28,
              word(20 + textBytes) == file.count - 28 - textBytes, word(24 + textBytes) == 0x004E_4942,
              let root = try? JSONSerialization.jsonObject(with: file.subdata(in: 20..<20 + textBytes)),
              let json = ProductModelJSON(root)
        else {
            throw ProductModelReadError()
        }
        return try ProductModelScene(json: json, binary: file.subdata(in: 28 + textBytes..<file.count)).mesh()
    }
}
