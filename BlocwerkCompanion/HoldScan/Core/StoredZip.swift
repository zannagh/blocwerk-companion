import Foundation
import zlib

/// The zip form of a USDZ file: nothing compressed, and each file's data starts at a multiple of 64 bytes.
enum StoredZip {
    struct Entry: Equatable, Sendable {
        var name: String
        var data: Data
    }

    static func write(_ entries: [Entry]) -> Data {
        var file = Data()
        var directory = Data()
        for entry in entries {
            let start = file.count
            let name = Data(entry.name.utf8)
            // An extra field of at least 4 bytes fills up to the next 64.
            let used = start + 30 + name.count + 4
            let padding = (64 - used % 64) % 64
            let common = header(of: entry, nameLength: name.count)
            file.append32(0x0403_4b50)
            file.append(common)
            file.append16(UInt16(4 + padding))
            file.append(name)
            file.append16(0x1986)
            file.append16(UInt16(padding))
            file.append(Data(count: padding))
            file.append(entry.data)

            directory.append32(0x0201_4b50)
            directory.append16(20)
            directory.append(common)
            directory.append(Data(count: 2 + 2 + 2 + 2 + 4))
            directory.append32(UInt32(start))
            directory.append(name)
        }
        let start = file.count
        file.append(directory)
        file.append32(0x0605_4b50)
        file.append(Data(count: 4))
        file.append16(UInt16(entries.count))
        file.append16(UInt16(entries.count))
        file.append32(UInt32(directory.count))
        file.append32(UInt32(start))
        file.append16(0)
        return file
    }

    /// The files of a stored zip. Compressed ones, which a USDZ never has, are left out.
    static func read(_ file: Data) -> [Entry] {
        let file = Data(file)
        var entries: [Entry] = []
        var position = 0
        while position + 30 <= file.count, file.value32(at: position) == 0x0403_4b50 {
            let size = Int(file.value32(at: position + 18))
            let nameStart = position + 30
            let nameEnd = nameStart + Int(file.value16(at: position + 26))
            let dataStart = nameEnd + Int(file.value16(at: position + 28))
            guard dataStart + size <= file.count else {
                break
            }
            if file.value16(at: position + 8) == 0 {
                let name = String(decoding: file[nameStart..<nameEnd], as: UTF8.self)
                entries.append(Entry(name: name, data: Data(file[dataStart..<(dataStart + size)])))
            }
            position = dataStart + size
        }
        return entries
    }

    /// Version to name length, which both headers have.
    private static func header(of entry: Entry, nameLength: Int) -> Data {
        let sum = entry.data.withUnsafeBytes { bytes in
            crc32(0, bytes.bindMemory(to: Bytef.self).baseAddress, uInt(bytes.count))
        }
        var header = Data()
        header.append16(20)
        header.append(Data(count: 4))
        // 1 January 1980, the first day a zip knows.
        header.append16(0)
        header.append16(33)
        header.append32(UInt32(sum))
        header.append32(UInt32(entry.data.count))
        header.append32(UInt32(entry.data.count))
        header.append16(UInt16(nameLength))
        return header
    }
}

private extension Data {
    mutating func append16(_ value: UInt16) {
        Swift.withUnsafeBytes(of: value.littleEndian) { append(contentsOf: $0) }
    }

    mutating func append32(_ value: UInt32) {
        Swift.withUnsafeBytes(of: value.littleEndian) { append(contentsOf: $0) }
    }

    func value16(at offset: Int) -> UInt16 {
        UInt16(self[offset]) | UInt16(self[offset + 1]) << 8
    }

    func value32(at offset: Int) -> UInt32 {
        UInt32(value16(at: offset)) | UInt32(value16(at: offset + 2)) << 16
    }
}
