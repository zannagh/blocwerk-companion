import Foundation

/// Where a scan's shape was sent: a hold product (one hold of its set) on one wall of one instance, with the words to
/// say so without asking the instance again.
struct HoldScanLink: Codable, Hashable, Sendable {
    /// The instance's cache partition, and its host for the words.
    var instance: String
    var host: String
    var wallId: UUID
    var wallName: String
    var productId: UUID
    var productName: String
    var setMemberId: UUID?
    var setMemberName: String?
    /// What the instance serves for it, to tell when somebody else has replaced it since.
    var sha256: String?
    /// True when the model on the iPhone was closed after it was sent.
    var isOfOlderShape: Bool?

    /// The same shape on the instance: wall, product and hold of the set.
    func isSamePlace(as other: HoldScanLink) -> Bool {
        instance == other.instance && wallId == other.wallId && productId == other.productId
            && setMemberId == other.setMemberId
    }

    var text: String {
        let member = setMemberName.map { ", \($0)," } ?? ""
        return "Linked to \(productName)\(member) on \(wallName)"
    }
}
