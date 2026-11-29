#if DEBUG
import Foundation
import simd

/// Reads the binary PLY the recorder writes (`PLYWriter`): float vertices, faces as a uchar
/// count with uint indices, and a uchar classification per face.
enum PLYReader {
    enum Failure: Error {
        case badHeader
        case truncated
    }

    static func mesh(from data: Data) throws -> MeshSnapshot {
        guard let end = data.range(of: Data("end_header\n".utf8)) else {
            throw Failure.badHeader
        }
        let header = String(decoding: data[..<end.lowerBound], as: UTF8.self)
        let vertexCount = count(of: "vertex", in: header)
        let faceCount = count(of: "face", in: header)
        let hasClass = header.contains("property uchar classification")
        var mesh = MeshSnapshot()
        try data.withUnsafeBytes { raw in
            var offset = end.upperBound - data.startIndex
            func take<T>(_ type: T.Type) throws -> T {
                guard offset + MemoryLayout<T>.size <= raw.count else {
                    throw Failure.truncated
                }
                defer { offset += MemoryLayout<T>.size }
                return raw.loadUnaligned(fromByteOffset: offset, as: T.self)
            }
            mesh.vertices.reserveCapacity(vertexCount)
            for _ in 0..<vertexCount {
                mesh.vertices.append(SIMD3(try take(Float.self), try take(Float.self), try take(Float.self)))
            }
            for _ in 0..<faceCount {
                let corners = Int(try take(UInt8.self))
                var face: [UInt32] = []
                for _ in 0..<corners {
                    face.append(try take(UInt32.self))
                }
                let kind = hasClass ? try take(UInt8.self) : 0
                if face.count == 3 {
                    mesh.indices.append(contentsOf: face)
                    mesh.classifications.append(kind)
                }
            }
        }
        return mesh
    }

    private static func count(of element: String, in header: String) -> Int {
        for line in header.split(separator: "\n") {
            let parts = line.split(separator: " ")
            if parts.count == 3, parts[0] == "element", parts[1] == element {
                return Int(parts[2]) ?? 0
            }
        }
        return 0
    }
}
#endif
