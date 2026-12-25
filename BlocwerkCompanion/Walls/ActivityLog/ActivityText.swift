import Foundation

/// The web's words for activity rows (`WallActivityText` on the wall, `BoulderActivityFeed` on a boulder).
enum ActivityText {
    private static let holdTypes: Set<String> = [
        "HoldAdded", "HoldMoved", "HoldDeleted", "HoldColorChanged", "HoldShapeChanged", "HoldNamed",
        "HoldMarkedModified", "HoldMerged",
    ]
    private static let photoTypes: Set<String> = [
        "WallPhotoUploaded", "WallPhotoStaged", "WallPhotoConfirmed", "WallPhotoDiscarded",
    ]
    private static let memberTypes: Set<String> = ["MemberJoined", "MemberRoleChanged", "MemberRemoved", "MemberLeft"]

    /// The word on the row's chip.
    static func chip(_ type: String) -> String {
        if holdTypes.contains(type) { return "Hold" }
        if photoTypes.contains(type) { return "Photo" }
        if memberTypes.contains(type) { return "Member" }
        switch type {
        case "BoulderCreated": return "New"
        case "BoulderRevised": return "Revised"
        case "WallRecreated", "WallReset", "WallMadePublic", "WallMadePrivate", "VisitorLeaderboardShown",
             "VisitorLeaderboardHidden": return "Wall"
        case "AttemptLogged": return "Attempt"
        case "CommentAdded", "CommentRemoved": return "Comment"
        case "BetaVideoUploaded", "BetaVideoRemoved": return "Video"
        default: return "Other"
        }
    }

    /// The chip's tone: attempts, boulders and members tinted; nil for the neutral rest.
    static func tone(_ type: String) -> BWNoticeKind? {
        switch type {
        case "AttemptLogged": .success
        case "BoulderCreated", "BoulderRevised": .accent
        case _ where memberTypes.contains(type): .info
        default: nil
        }
    }

    /// "<author> <verb>" on the wall's list; "removed Max" when the row names the member.
    static func wallLine(_ entry: ActivityEntry) -> String {
        if entry.type == "MemberRemoved", let subject = entry.subjectUserName, !subject.isEmpty {
            return "\(entry.userName) removed \(subject)"
        }
        return "\(entry.userName) \(verbs[entry.type] ?? "did something")"
    }

    /// The boulder page's line: "Sam sent this", "Sam commented", …
    static func boulderLine(_ entry: ActivityEntry) -> String {
        let name = entry.userName
        switch entry.type {
        case "AttemptLogged":
            return go(entry.details, by: name, laps: entry.laps)
        case "CommentAdded": return "\(name) commented"
        case "CommentRemoved": return "\(name) removed a comment"
        case "BoulderCreated": return "\(name) created this"
        case "BoulderRevised": return "\(name) revised this"
        case "BetaVideoUploaded": return "\(name) added a beta video"
        case "BetaVideoRemoved": return "\(name) removed a beta video"
        default: return "\(name) made a change"
        }
    }

    /// "Sam sent this", from `Flash`, `Send` or `Attempt`; ", 3 laps" on a circuit.
    static func go(_ type: String?, by name: String, laps: Int? = nil) -> String {
        let verb = ["Flash": "flashed", "Send": "sent", "Attempt": "attempted"][type ?? ""] ?? "tried"
        return "\(name) \(verb) this" + (laps.map { ", \(LapGrades.count($0))" } ?? "")
    }

    /// "climbed Nov 28, 2026" for a go logged on another day than it was climbed.
    static func climbed(_ entry: ActivityEntry) -> String? {
        if let day = entry.climbedOn {
            return "climbed " + ActivityFormat.formatted(day.date, "MMM d, yyyy", in: .gmt)
        }
        return entry.climbedAt.map { "climbed " + ActivityFormat.formatted($0, "MMM d, yyyy") }
    }

    /// The same for a go still on the phone: nil when it was climbed the day it was logged.
    static func climbed(at moment: Date, loggedAt: Date, calendar: Calendar = .current) -> String? {
        calendar.isDate(moment, inSameDayAs: loggedAt)
            ? nil : "climbed " + ActivityFormat.formatted(moment, "MMM d, yyyy", in: calendar.timeZone)
    }

    private static let verbs: [String: String] = [
        "HoldAdded": "added a hold", "HoldMoved": "moved a hold", "HoldDeleted": "removed a hold",
        "HoldColorChanged": "changed a hold colour", "HoldShapeChanged": "refined a hold shape", "HoldNamed": "named a hold",
        "BoulderCreated": "created a boulder", "BoulderRevised": "revised a boulder",
        "WallPhotoUploaded": "uploaded a photo", "WallPhotoStaged": "staged a new photo",
        "WallPhotoConfirmed": "confirmed the new photo", "WallPhotoDiscarded": "discarded the staged photo",
        "WallRecreated": "recreated the wall", "HoldMarkedModified": "marked a hold as modified",
        "HoldMerged": "merged holds across photos", "WallReset": "reset the wall", "MemberJoined": "joined the wall",
        "MemberRoleChanged": "role was changed", "MemberRemoved": "removed a member", "MemberLeft": "left the wall",
        "AttemptLogged": "logged an attempt", "CommentAdded": "commented on a boulder",
        "CommentRemoved": "removed a comment", "BetaVideoUploaded": "added a beta video",
        "BetaVideoRemoved": "removed a beta video", "WallMadePublic": "made the wall public",
        "WallMadePrivate": "made the wall private", "VisitorLeaderboardShown": "showed the leaderboard to visitors",
        "VisitorLeaderboardHidden": "hid the leaderboard from visitors",
    ]
}
