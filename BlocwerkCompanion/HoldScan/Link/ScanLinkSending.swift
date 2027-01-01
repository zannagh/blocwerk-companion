import Foundation

/// Sends a scan's shape. When the answer does not come, the product is read again before anything is said.
enum ScanLinkSending {
    /// The answer did not come and the shape is not seen there.
    struct Unanswered: Error {}

    /// `before` is the wall's own shape at that place before the send. Returns the link as the wall has it.
    static func send(
        _ glb: Data, link: HoldScanLink, before: String?, source: ScanLinkSource
    ) async throws -> HoldScanLink {
        do {
            return arrived(link, as: try await source.send(glb, link))
        } catch where mayHaveArrived(error) {
            let product = try? await source.wallProduct(link.wallId, link.productId)
            if let product, let sha = own(link, in: product), sha != before {
                return arrived(link, as: product)
            }
            // A server's failure or an unreadable answer has words of its own; silence has not.
            throw error is URLError ? Unanswered() : error
        }
    }

    /// False where nothing can have reached the server, or it answered with a refusal.
    static func mayHaveArrived(_ error: any Error) -> Bool {
        switch error {
        case let error as URLError:
            ![.notConnectedToInternet, .cannotConnectToHost, .cannotFindHost, .dnsLookupFailed, .dataNotAllowed,
              .secureConnectionFailed].contains(error.code)
        case is DecodingError: true
        case APIError.status(let code): code >= 500
        default: false
        }
    }

    private static func arrived(_ link: HoldScanLink, as product: HoldProduct) -> HoldScanLink {
        var link = link
        // A merged product answers with the one it became.
        (link.productId, link.productName) = (product.id, product.name)
        link.sha256 = own(link, in: product)
        return link
    }

    private static func own(_ link: HoldScanLink, in product: HoldProduct) -> String? {
        product.models?.first { $0.setMember == link.setMemberId && $0.ownOfThisWall }?.sha256
    }
}
