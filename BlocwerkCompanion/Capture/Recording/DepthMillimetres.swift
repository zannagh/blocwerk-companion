import Foundation

enum DepthMillimetres {
    /// Whole millimetres. 0 means no value: invalid, non-positive or beyond the 16-bit range.
    static func value(metres: Float) -> UInt16 {
        let millimetres = (metres * 1000).rounded()
        guard millimetres.isFinite, millimetres > 0, millimetres <= Float(UInt16.max) else {
            return 0
        }
        return UInt16(millimetres)
    }

    /// Converts packed Float32 metres into packed big-endian 16-bit millimetres.
    static func bigEndianData(fromFloat32 bytes: Data) -> Data {
        let values = bytes.withUnsafeBytes { buffer in
            stride(from: 0, to: buffer.count, by: MemoryLayout<Float>.size).map { offset in
                value(metres: buffer.loadUnaligned(fromByteOffset: offset, as: Float.self)).bigEndian
            }
        }
        return values.withUnsafeBufferPointer { Data(buffer: $0) }
    }
}
