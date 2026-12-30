import Foundation

/// What the status card says, in the website's words.
struct RecognitionWords: Equatable, Sendable {
    enum Kind: Equatable, Sendable {
        case finding, outlining, pulling, saving, done, nothing, lost, failed
    }

    /// "12" and "of 80".
    struct Count: Equatable, Sendable {
        let number: Int
        let of: String
    }

    /// What is drawn that nobody is sure of.
    struct Marks: Equatable, Sendable {
        var guessed = 0
        var missing = 0
    }

    let kind: Kind
    let title: String
    let more: String
    /// Nil where there is nothing to count.
    let count: Count?
    /// How far each part is, 0 to 1; nil while it is under way and nobody knows how far. Pull directions have one only
    /// where the instance sends them.
    let bars: [Double?]

    static let leave = "You can leave this page meanwhile."

    init(_ show: RecognitionShow, now: Double, mayEdit: Bool = false, marks: @autoclosure () -> Marks = Marks()) {
        let total = show.total ?? 0
        let boxes = show.count(showing: .box, at: now)
        let outlines = show.count(showing: .outline, at: now)
        let pulls = show.count(showing: .pull, at: now)
        let share = { (count: Int) -> Double? in total > 0 ? min(Double(count) / Double(total), 1) : 0 }
        var bars = [show.total == nil ? nil : 1, share(outlines)]
        // The instance sends suggested pull directions only to who may edit the holds: nobody else waits for them.
        let directions = mayEdit ? show.directions : 0
        if directions > 0 {
            bars.append(min(Double(pulls) / Double(directions), 1))
        }
        let of = { (count: Int, all: Int) in
            show.isStill ? Count(number: all, of: all == 1 ? "hold" : "holds") : Count(number: count, of: "of \(all)")
        }
        if show.hasFailed {
            self.init(.failed, "The holds could not be detected", "Mark them by hand, or try again.", bars: bars.map { _ in 0 })
        } else if show.isSettled, total == 0 {
            self.init(
                .nothing, "No holds found on this photo",
                "It may be too dark or blurred. Try one taken straight on, in good light.", bars: bars.map { _ in 0 })
        } else if show.isSettled {
            self.init(.done, "\(Self.holds(total)) found", Self.doubt(show, mayEdit: mayEdit, marks: marks()), bars: bars.map { _ in 1 })
        } else if show.isLost {
            self.init(.lost, "Connection lost", "Trying again. Your photo is still being worked on.", bars: bars)
        } else if show.total == nil || boxes < total {
            let found = show.isStill || total == 0 ? nil : Count(number: boxes, of: "found")
            self.init(.finding, "Looking for holds", Self.leave, found, bars: bars)
        } else if directions > 0, outlines == total {
            self.init(.pulling, "Finding pull directions", Self.leave, of(pulls, directions), bars: bars)
        } else if show.isSaving, outlines == total {
            self.init(.saving, "Saving the holds", Self.leave, of(outlines, total), bars: bars)
        } else {
            self.init(.outlining, "Tracing outlines", Self.leave, of(outlines, total), bars: bars)
        }
    }

    private init(_ kind: Kind, _ title: String, _ more: String, _ count: Count? = nil, bars: [Double?]) {
        (self.kind, self.title, self.more, self.count, self.bars) = (kind, title, more, count, bars)
    }

    static func holds(_ count: Int) -> String {
        count == 1 ? "1 hold" : "\(count) holds"
    }

    /// What the dashed arrows and question marks on the photo are; nothing to say where there is none.
    private static func doubt(_ show: RecognitionShow, mayEdit: Bool, marks: Marks) -> String {
        guard show.holds.contains(where: { $0.pull != nil }) else {
            return mayEdit ? "You can add pull directions yourself." : ""
        }
        var parts: [String] = []
        if marks.guessed > 0 {
            parts.append(marks.guessed == 1 ? "1 arrow is a guess (dashed)" : "\(marks.guessed) arrows are a guess (dashed)")
        }
        if marks.missing > 0 {
            let arrows = marks.guessed > 0 ? "" : marks.missing == 1 ? " arrow" : " arrows"
            parts.append("\(marks.missing)\(arrows) \(marks.missing == 1 ? "is" : "are") missing (?)")
        }
        return parts.isEmpty ? "" : parts.joined(separator: ", ") + "."
    }

    /// The few lines VoiceOver hears: when the search begins and ends, when the line breaks and when all is there.
    static func announcement(after piece: RecognitionPiece, _ show: RecognitionShow) -> String? {
        switch piece {
        case .searching:
            "Looking for holds on your photo."
        case .found(let count) where count > 0:
            "\(holds(count)) found. Tracing the outlines."
        case .directing(let count) where count > 0:
            "\(holds(show.total ?? 0)) found. Finding pull directions."
        case .failed:
            "The holds could not be detected."
        case .connection(isLost: true):
            "Connection lost. Trying again."
        case .finished:
            show.total ?? 0 == 0 ? "No holds found on this photo." : "Done. \(holds(show.total ?? 0)) to look over."
        default:
            nil
        }
    }
}
