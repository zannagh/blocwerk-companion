import SwiftUI

/// What the moderation menus can do, given by `ModerationPresenter` to the screens below it; nil where the reader has
/// no account (the signed-out demo), so no menu shows there.
struct ModerationActions {
    /// The signed-in reader: their own content has no menu.
    let readerId: UUID?
    let report: (ReportTarget) -> Void
    let block: (ReportAuthor) -> Void
    let unblock: (ReportAuthor) -> Void

    /// Whether the reader may report or block what `author` wrote: not their own.
    func offers(for author: UUID?) -> Bool {
        author == nil || author != readerId
    }
}

extension EnvironmentValues {
    @Entry var moderation: ModerationActions?
}
