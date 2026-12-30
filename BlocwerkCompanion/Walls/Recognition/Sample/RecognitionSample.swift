#if DEBUG
import Foundation
import Synchronization

/// A made-up recognition, answering as an instance does (`-bwRecognition`): the search, all boxes at once, the outlines
/// in 15 parts, then on a wall the pull directions in 11.
final class RecognitionSample: Sendable {
    enum Run: String {
        case normal, nopull, nothing, lost, failed, back, late, big, huge
    }

    private struct Entry {
        let hold: RecognitionSampleWall.Hold
        let outlinePart: Int
        let pullPart: Int
    }

    let wall: RecognitionSampleWall
    private let run: Run
    /// The run stands still after this many seconds, for a picture.
    private let stop: Double?
    private let entries: [Entry]
    private let attempt = UUID()
    private let began = Mutex<Date?>(nil)

    private static let (parts, pullParts) = (15, 11)
    private static let (found, outlined, stored, pulled) = (2.6, 7.6, 8.8, 12.0)

    init(run: Run, stop: Double?, folder: URL? = nil) {
        (self.run, self.stop) = (run, stop)
        let wall = folder.flatMap(RecognitionSampleWall.init(folder:)) ?? RecognitionSampleWall(count: run == .nothing ? 0 : run == .huge ? 1200 : run == .big ? 400 : 62)
        self.wall = wall
        let count = max(wall.holds.count, 1)
        let byHeight = wall.holds.indices.sorted { wall.holds[$0].centre.y < wall.holds[$1].centre.y }
        let rank = Dictionary(uniqueKeysWithValues: byHeight.enumerated().map { ($1, $0) })
        let (parts, pullParts) = (Self.parts, Self.pullParts)
        entries = wall.holds.enumerated().map { place, hold in
            Entry(hold: hold, outlinePart: place * parts / count, pullPart: (rank[place] ?? 0) * pullParts / count)
        }
    }

    /// The state of a training photo's search, for which no pull directions are suggested.
    var detection: String {
        let stage = stage(elapsed, isDirecting: false)
        return stage == "Done" || stage == "Failed" ? stage : "Running"
    }

    /// Seconds since somebody first asked.
    private var elapsed: Double {
        began.withLock { began in
            // Somebody who comes back finds it under way.
            let start = began ?? Date.now.addingTimeInterval(run == .back ? -5.5 : 0)
            began = start
            return min(Date.now.timeIntervalSince(start), stop ?? .infinity)
        }
    }

    func answer(attempt: UUID?, since: Int?, isDirecting: Bool = true) throws -> RecognitionAnswer? {
        let isDirecting = isDirecting && run != .nopull
        let elapsed = elapsed
        if run == .lost, elapsed > 4.5, elapsed < 8 {
            throw URLError(.networkConnectionLost)
        }
        let known = attempt == self.attempt ? since ?? 0 : 0
        let version = Int(elapsed * 10) + 1
        let holds = elapsed < Self.found ? [] : entries.enumerated().compactMap { place, entry in
            self.hold(place, entry, elapsed: isDirecting ? elapsed : min(elapsed, Self.stored), known: known)
        }
        return RecognitionAnswer(
            attempt: self.attempt, version: version, stage: stage(elapsed, isDirecting: isDirecting),
            holdCount: elapsed < Self.found ? 0 : entries.count,
            directionCount: isDirecting && elapsed >= Self.stored ? entries.count { !$0.hold.isFoothold } : 0,
            directionsPending: isDirecting && elapsed >= Self.stored && (run == .late || elapsed < Self.pulled), holds: holds)
    }

    private func stage(_ elapsed: Double, isDirecting: Bool) -> String {
        if run == .failed, elapsed > 5 {
            return "Failed"
        }
        if run == .nothing {
            return elapsed < Self.found ? "Detecting" : "Done"
        }
        return switch elapsed {
        case ..<Self.found: "Detecting"
        case ..<(Self.outlined + 0.4): "Outlining"
        case ..<Self.stored: "Saving"
        case ..<(Self.pulled + (run == .late ? 2 : 0.3)) where isDirecting: "Directing"
        default: "Done"
        }
    }

    /// The hold as it is known by now; nil when nothing changed since the known version.
    private func hold(_ id: Int, _ entry: Entry, elapsed: Double, known: Int) -> RecognitionAnswer.Hold? {
        let outlineAt = Self.found + 0.4 + (Self.outlined - Self.found - 0.4) * Double(entry.outlinePart) / Double(Self.parts - 1)
        let pullAt = Self.stored + 0.1 + (Self.pulled - Self.stored - 0.1) * Double(entry.pullPart) / Double(Self.pullParts - 1)
        let isTraced = elapsed >= outlineAt
        // The last parts do not come while anybody waits.
        let isLate = run == .late && entry.pullPart >= 8
        let isPulled = elapsed >= pullAt && !entry.hold.isFoothold && !isLate
        let changedAt = isPulled ? pullAt : isTraced ? outlineAt : Self.found
        guard Int(changedAt * 10) + 1 >= known else {
            return nil
        }
        let size = wall.size
        let bounds = RecognitionGeometry.bounds(entry.hold.outline).insetBy(dx: -3, dy: -3)
        let pull = entry.hold.pull
        return RecognitionAnswer.Hold(
            id: id, x: bounds.midX / size.width, y: bounds.midY / size.height, width: bounds.width / size.width,
            height: bounds.height / size.height, traced: isTraced,
            shape: isTraced ? entry.hold.outline.map {
                DocumentPoint(dx: ($0.x - bounds.midX) / size.width, dy: ($0.y - bounds.midY) / size.height)
            } : nil,
            color: isTraced ? entry.hold.color : nil,
            proposedPull: isPulled ? .init(
                dx: pull.dx * 40 / size.width, dy: pull.dy * 40 / size.height, certainty: entry.hold.certainty) : nil)
    }
}
#endif
