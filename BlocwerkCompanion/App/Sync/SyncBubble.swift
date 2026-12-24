import Foundation

/// A passing message in the pill: the connection changed, the waiting changes went out, or some were refused.
struct SyncBubble: Equatable {
    enum Kind: Equatable {
        case offline
        case online
        case uploading
        case uploaded
        case conflict
        /// The instance's sentence about a change it stored differently.
        case notice
    }

    let kind: Kind
    let label: String
    let tone: SyncTone
    let detail: String
    let lifetime: TimeInterval

    static let offline = SyncBubble(
        kind: .offline, label: "Switched to offline mode", tone: .warn,
        detail: "No connection. Ascents, ratings and comments still work and sync later.", lifetime: 4)
    static let online = SyncBubble(kind: .online, label: "Switched to online mode", tone: .ok, detail: "Connected again.", lifetime: 3)

    static func uploading(_ count: Int) -> SyncBubble {
        SyncBubble(
            kind: .uploading, label: "Uploading \(SyncSummary.changes(count))", tone: .info,
            detail: "Sending what you did while offline.", lifetime: 4)
    }

    static func uploaded(_ count: Int) -> SyncBubble {
        SyncBubble(
            kind: .uploaded, label: "\(SyncSummary.changes(count).capitalizedFirst) uploaded", tone: .ok,
            detail: "Everything you did while offline is saved.", lifetime: 3)
    }

    static func notice(_ sentence: String) -> SyncBubble {
        SyncBubble(kind: .notice, label: sentence, tone: .warn, detail: "", lifetime: 10)
    }

    static func conflict(_ count: Int) -> SyncBubble {
        SyncBubble(
            kind: .conflict, label: "\(SyncSummary.changes(count).capitalizedFirst) could not be uploaded", tone: .error,
            detail: "Some actions could not be saved. They are listed below.", lifetime: 6)
    }
}

private extension String {
    var capitalizedFirst: String {
        prefix(1).uppercased() + dropFirst()
    }
}
