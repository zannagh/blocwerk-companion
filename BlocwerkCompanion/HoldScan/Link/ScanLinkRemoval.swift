import Foundation

/// Takes a linked shape off the wall again, and only the one this scan sent.
enum ScanLinkRemoval {
    enum Outcome: Equatable {
        case removed
        /// Another shape is there now, or it cannot be told: it stays.
        case replaced
    }

    /// `keeping` is the scan's link of now: after a merge of products the old place can be that one, and then there is
    /// nothing to remove. Throws when the wall cannot be read or does not let go; the link is to be kept then.
    static func remove(
        _ link: HoldScanLink, source: ScanLinkSource, keeping: HoldScanLink? = nil
    ) async throws -> Outcome {
        let product = try await source.wallProduct(link.wallId, link.productId)
        if let keeping, keeping.instance == link.instance, keeping.wallId == link.wallId, keeping.productId == product.id,
           keeping.setMemberId == link.setMemberId {
            return .removed
        }
        let own = product.models?.first { $0.setMember == link.setMemberId && $0.ownOfThisWall }
        guard let own else {
            return .removed
        }
        guard let sent = link.sha256, own.sha256 == sent else {
            return .replaced
        }
        // The server compares once more: somebody may send another between the read and this.
        return try await source.remove(link) ? .removed : .replaced
    }
}
