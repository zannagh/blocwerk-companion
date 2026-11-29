import Foundation

/// What the pill draws: its label and colour, whether it opens, the count of refused actions on it and its panel.
struct SyncPillState: Equatable {
    var tone: SyncTone
    var label: String
    var isOpenable: Bool
    /// Refused actions shown as a badge while another state holds the label.
    var badge = 0
    var detail = ""
    var errors: [String] = []
    /// The refused actions themselves, for a × on each in the panel.
    var rejections: [SyncRejection] = []
    var showsSignIn = false
    var showsDismiss = false

    /// The web's `viewOf`: a bubble takes the label unless an urgent state holds it; refused actions are a badge and
    /// the label only when nothing else is. Nil when there is nothing to show.
    static func make(snapshot: SyncSnapshot, bubble: SyncBubble?) -> SyncPillState? {
        let lasting = SyncSummary.make(from: snapshot)
        let rejected = snapshot.rejected.count
        let shownBubble = lasting?.isUrgent == true ? nil : bubble
        if let shownBubble, lasting == nil, rejected == 0 {
            return SyncPillState(tone: shownBubble.tone, label: shownBubble.label, isOpenable: false)
        }
        if lasting == nil, rejected == 0 {
            return nil
        }
        let conflict = SyncSummary(
            tone: .error, label: "\(SyncSummary.changes(rejected)) could not be saved",
            detail: "Some actions could not be saved. They are listed below.")
        let base = lasting ?? conflict
        return SyncPillState(
            tone: shownBubble?.tone ?? base.tone, label: shownBubble?.label ?? base.label, isOpenable: true,
            badge: lasting != nil && shownBubble?.kind != .conflict ? rejected : 0, detail: base.detail,
            errors: snapshot.rejected.map { "\($0.kind): \($0.message)" }, rejections: snapshot.rejected,
            showsSignIn: lasting?.needsSignIn == true,
            showsDismiss: rejected > 0)
    }
}
