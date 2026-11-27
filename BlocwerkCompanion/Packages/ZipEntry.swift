import Foundation

/// One stored file of a zip archive.
struct ZipEntry: Equatable, Sendable {
    var name: String
    var offset: UInt32
    var date: Date
    var crc: UInt32 = 0
    var size: UInt32 = 0

    /// Bit 11: the name is UTF-8.
    private static let flags: UInt16 = 0x0800

    func localHeader() -> Data {
        var bytes = ZipBytes()
        bytes.append32(0x0403_4b50)
        bytes.append16(20)
        appendCommon(to: &bytes)
        bytes.append(Data(name.utf8))
        return bytes.data
    }

    func centralHeader() -> Data {
        var bytes = ZipBytes()
        bytes.append32(0x0201_4b50)
        bytes.append16(20)
        bytes.append16(20)
        appendCommon(to: &bytes)
        bytes.append16(0)
        bytes.append16(0)
        bytes.append16(0)
        bytes.append32(0)
        bytes.append32(offset)
        bytes.append(Data(name.utf8))
        return bytes.data
    }

    /// Flags, method, time, date, checksum, sizes, name length and extra length.
    private func appendCommon(to bytes: inout ZipBytes) {
        let (time, day) = DOSDate.encode(date)
        bytes.append16(Self.flags)
        bytes.append16(0)
        bytes.append16(time)
        bytes.append16(day)
        bytes.append32(crc)
        bytes.append32(size)
        bytes.append32(size)
        bytes.append16(UInt16(name.utf8.count))
        bytes.append16(0)
    }
}
