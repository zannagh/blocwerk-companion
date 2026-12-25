import Foundation

/// One activity row of a public wall, in the words of the website's guest page.
struct VisitorActivity: Decodable, Equatable, Sendable {
    /// `AttemptLogged`, `BoulderCreated`, `BoulderRevised`, `CommentAdded` or `BetaVideoUploaded`.
    let type: String
    /// The day, never the time.
    let on: CalendarDay
    let name: String
    let madeUp: Bool
    /// How a climb went: `Attempt`, `Send` or `Flash`.
    let tick: String?
    let boulder: String
    let grade: String?

    var chip: String {
        tick ?? ActivityText.chip(type)
    }

    /// "Mara K. sent Slab (6B)" on the wall's page, "Mara K. sent this boulder" on the boulder's.
    func line(onWall: Bool, usesFont: Bool) -> String {
        "\(name) \(verb) \(onWall ? target(usesFont: usesFont) : "this boulder")"
    }

    private func target(usesFont: Bool) -> String {
        guard let grade, !grade.trimmingCharacters(in: .whitespaces).isEmpty else {
            return boulder
        }
        return "\(boulder) (\(GradeScale.label(grade, usesFont: usesFont)))"
    }

    private var verb: String {
        switch type {
        case "AttemptLogged": ["Flash": "flashed", "Send": "sent"][tick ?? ""] ?? "tried"
        case "BoulderCreated": "set"
        case "BoulderRevised": "revised"
        case "BetaVideoUploaded": "added a beta video to"
        default: "commented on"
        }
    }
}
