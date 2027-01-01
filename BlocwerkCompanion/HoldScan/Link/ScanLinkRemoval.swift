import Foundation

/// Takes a linked shape off the wall again, unless somebody else has replaced it since.
enum ScanLinkRemoval {
    enum Outcome: Equatable {
        case removed
        /// Another shape is there now: it stays.
        case replaced
    }

    static func remove(_ link: HoldScanLink, source: ScanLinkSource) async throws -> Outcome {
        do {
            let product = try await source.search(link.wallId).product(link.productId)
            let own = product.models?.first { $0.setMember == link.setMemberId && $0.ownOfThisWall }
            guard let own else {
                return .removed
            }
            if let sent = link.sha256, own.sha256 != sent {
                return .replaced
            }
            try await source.remove(link)
        } catch APIError.status(404) {
            // The wall, the product or the shape is gone already.
        }
        return .removed
    }
}
