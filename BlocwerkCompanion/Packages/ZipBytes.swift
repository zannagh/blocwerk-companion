import Foundation

/// Little-endian byte building for zip headers.
struct ZipBytes {
    private(set) var data = Data()

    mutating func append16(_ value: UInt16) {
        withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) }
    }

    mutating func append32(_ value: UInt32) {
        withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) }
    }

    mutating func append(_ more: Data) {
        data.append(more)
    }
}
