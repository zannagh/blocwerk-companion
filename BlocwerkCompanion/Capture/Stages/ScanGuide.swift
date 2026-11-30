import Foundation


/// How to scan, in the words the instruction page, the pre-scan steps and the stage bar share.
enum ScanGuide {
    /// What a page of the guide draws.
    enum Picture: CaseIterable, Sendable {
        case farPass
        case strips
        case special
        case closing
        case sideways
    }

    struct Page: Identifiable, Sendable {
        var id: Picture { picture }
        var picture: Picture
        var title: String
        var lines: [String]
    }

    /// The four stages, one line each (the pre-scan steps).
    static let stageLines = [
        "Far pass: walk slowly along the wall at 2.5–3 m, for 1–2 minutes.",
        "Close strips: horizontal strips at 0.8–1.2 m, half a frame of overlap, phone facing the wall; "
            + "then the same strips from about 30° to the side.",
        "Special areas: film the recess from inside it and the overhang from below; the app names each one.",
        "Closing far pass: back to 2.5–3 m, walk the wall once more and end where you started.",
    ]

    /// How to move, for every stage.
    static let tipLines = [
        "Move the phone sideways, don't swing it.",
        "About one step every two seconds.",
        "Good light helps.",
    ]

    /// All the lines of "How to scan", in order.
    static var lines: [String] {
        stageLines + tipLines
    }

    static let pages: [Page] = [
        Page(picture: .farPass, title: "1 · Far pass", lines: [body(of: stageLines[0])]),
        Page(picture: .strips, title: "2 · Close strips", lines: [body(of: stageLines[1])]),
        Page(picture: .special, title: "3 · Special areas", lines: [body(of: stageLines[2])]),
        Page(picture: .closing, title: "4 · Closing far pass", lines: [body(of: stageLines[3])]),
        Page(picture: .sideways, title: "Moving", lines: tipLines),
    ]

    /// A stage line without its "Name: " lead, under a card that already has the name as title.
    static func body(of line: String) -> String {
        guard let colon = line.firstIndex(of: ":") else {
            return line
        }
        let rest = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
        return rest.prefix(1).uppercased() + rest.dropFirst()
    }

    /// Whether the guide has been read to the end once; afterwards it can be skipped.
    static let seenKey = "scanGuideSeen"
}
