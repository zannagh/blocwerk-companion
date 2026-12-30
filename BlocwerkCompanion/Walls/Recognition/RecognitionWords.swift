import Foundation

/// What the status card says, in the website's words.
struct RecognitionWords: Equatable, Sendable {
    enum Kind: Equatable, Sendable {
        case finding, outlining, pulling, done, nothing, lost, failed
    }

    let kind: Kind
    let title: String
    let more: String
    /// "12 of 80"; empty where there is nothing to count.
    let count: String
    /// The three parts, 0 to 1; the third is left out without pull directions.
    let bars: [Double]

    static let leave = "You can leave this page meanwhile."

    init(_ show: RecognitionShow) {
        let boxes = show.count(showing: .box)
        let outlines = show.count(showing: .outline)
        let pulls = show.count(showing: .pull)
        let total = show.total ?? 0
        let share = { (count: Int) in total > 0 ? min(Double(count) / Double(total), 1) : 0 }
        var bars = [show.total != nil ? 1 : min(Double(show.searched.count) / 12, 0.95), share(outlines), share(pulls)]
        if !show.hasPulls {
            bars.removeLast()
        }
        let of = { (count: Int) in show.isStill ? "\(total) holds" : "\(count) of \(total)" }
        if show.hasFailed {
            (kind, title, count, self.bars) = (.failed, "The holds could not be detected", "", bars.map { _ in 0 })
            more = "Mark them by hand, or try again."
        } else if show.isSettled, show.holds.isEmpty {
            (kind, title, count, self.bars) = (.nothing, "No holds found on this photo", "", bars.map { _ in 0 })
            more = "It may be too dark or blurred. Try one taken straight on, in good light."
        } else if show.isSettled {
            (kind, title, count, self.bars) = (.done, "\(show.holds.count) holds found", "", bars.map { _ in 1 })
            more = Self.doubt(show)
        } else if show.isLost {
            (kind, title, count, self.bars) = (.lost, "Connection lost", "", bars)
            more = "Trying again. Your photo is still being worked on."
        } else if show.total == nil || boxes < total {
            let found = show.isStill || boxes == 0 ? "" : "\(boxes) found"
            (kind, title, more, count, self.bars) = (.finding, "Looking for holds", Self.leave, found, bars)
        } else if outlines < total || !show.hasPulls {
            (kind, title, more, count, self.bars) = (.outlining, "Tracing outlines", Self.leave, of(outlines), bars)
        } else {
            (kind, title, more, count, self.bars) = (.pulling, "Finding pull directions", Self.leave, of(pulls), bars)
        }
    }

    static func doubt(_ show: RecognitionShow) -> String {
        guard show.hasPulls else {
            return "No pull directions this time. You can add them yourself."
        }
        let guessed = show.holds.count { if case .unsure? = $0.pull { true } else { false } }
        let missing = show.holds.count { $0.pull == .unknown }
        return "\(guessed) arrows are a guess (dashed), \(missing) are missing (?)."
    }

    /// The few lines VoiceOver hears: when the search ends, when the line breaks and when all is there.
    static func announcement(after piece: RecognitionPiece, _ show: RecognitionShow) -> String? {
        switch piece {
        case .found(let count) where count > 0:
            "\(count) holds found. Tracing their outlines."
        case .failed:
            "The holds could not be detected."
        case .connection(isLost: true):
            "Connection lost. Trying again."
        case .finished:
            show.holds.isEmpty ? "No holds found on this photo."
                : "Done. \(show.holds.count) holds are ready to look over. \(doubt(show))"
        default:
            nil
        }
    }
}
