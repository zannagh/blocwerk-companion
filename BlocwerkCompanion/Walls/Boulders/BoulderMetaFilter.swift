import Foundation

/// The web's meta filters over `boulder-meta`: a family stays when any member was created by the reader, has a
/// beta video, or needs review.
struct BoulderMetaFilter {
    let entries: [UUID: BoulderMeta]
    let readerId: UUID?

    static let none = BoulderMetaFilter(entries: [:], readerId: nil)

    func matches(_ members: [UUID], filter: BoulderFilter) -> Bool {
        let rows = members.compactMap { entries[$0] }
        if filter.createdByMe && !rows.contains(where: { $0.createdByUserId != nil && $0.createdByUserId == readerId }) {
            return false
        }
        if filter.hasBetaVideo && !rows.contains(where: \.hasBetaVideo) {
            return false
        }
        return !filter.needsReview || rows.contains(where: \.needsReview)
    }
}
