import Foundation

/// Who wrote, uploaded or is a reported thing: the person "Also block" offers to block.
struct ReportAuthor: Hashable, Sendable {
    let id: UUID
    let name: String
}
