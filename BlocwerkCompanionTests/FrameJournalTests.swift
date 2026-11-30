import Foundation
import Testing
@testable import Blocwerk

struct FrameJournalTests {
    private struct DiskFull: Error {}

    private func frames(_ count: Int) -> [FrameEntry] {
        let base = Fixtures.filledManifest().frames[0]
        return (0..<count).map { index in
            var frame = base
            frame.t = Double(index)
            return frame
        }
    }

    @Test func aFailedAppendMovesNoLaterLine() throws {
        let url = Fixtures.temporaryDirectory().appendingPathExtension("jsonl")
        defer { try? FileManager.default.removeItem(at: url) }
        var failing = false
        let journal = try FrameJournal(url: url) { handle, data in
            guard failing else {
                return try handle.write(contentsOf: data)
            }
            // Half of it reaches the disk before it fills up.
            try handle.write(contentsOf: data.prefix(data.count / 2))
            throw DiskFull()
        }
        defer { journal.close() }
        let frames = frames(4)
        try journal.append(frames[0])
        let afterFirst = try Data(contentsOf: url)

        failing = true
        #expect(throws: DiskFull.self) { try journal.append(frames[1]) }
        #expect(throws: DiskFull.self) { try journal.append(frames[2]) }
        #expect(try Data(contentsOf: url) == afterFirst)
        failing = false
        try journal.append(frames[3])

        #expect(JournalReader.frames(at: url) == frames.map(Optional.some))
    }
}
