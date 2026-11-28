import Foundation

/// Splits a byte stream into lines at `\n`, dropping a `\r` before it, and keeps the blank lines that end an event
/// (`URLSession.AsyncBytes.lines` skips them).
struct SSELineReader: Sendable {
    private var line: [UInt8] = []

    /// The line a `\n` completes, else nil.
    mutating func feed(_ byte: UInt8) -> String? {
        guard byte == 0x0A else {
            line.append(byte)
            return nil
        }
        if line.last == 0x0D {
            line.removeLast()
        }
        defer { line.removeAll(keepingCapacity: true) }
        return String(decoding: line, as: UTF8.self)
    }
}
