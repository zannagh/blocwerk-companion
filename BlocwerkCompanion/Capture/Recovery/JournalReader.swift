import Foundation

/// Reads the frame journal (`FrameJournal`) of an interrupted recording.
enum JournalReader {
    /// One entry per line, in recording order: the line number is the frame index the depth
    /// files are named by. A line that cannot be read, such as a last line cut short when the
    /// app ended, is nil. Nil when there is no journal.
    static func frames(at url: URL) -> [FrameEntry?]? {
        guard let data = try? Data(contentsOf: url) else {
            return nil
        }
        var lines = data.split(separator: UInt8(ascii: "\n"), omittingEmptySubsequences: false)
        if lines.last?.isEmpty == true {
            lines.removeLast()
        }
        let decoder = JSONDecoder()
        return lines.map { try? decoder.decode(FrameEntry.self, from: Data($0)) }
    }
}
