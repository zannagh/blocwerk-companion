import Foundation

/// The words for a hold's product.
extension HoldEditorText {
    static let addedForAll = "It is added for all walls right away, also if you discard the hold's changes."

    /// What the card says the hold is; `read` may still be another product's.
    static func product(_ id: UUID?, read: HoldProductRead?) -> String {
        guard let id else {
            return "Not set"
        }
        guard let read, read.id == id else {
            return "…"
        }
        return read.product.map { "\($0.manufacturer) · \($0.name)" } ?? "Set, but its name could not be read."
    }

    static func note(_ approval: HoldProductApproval) -> String? {
        switch approval {
        case .approved: nil
        case .waiting: "Waiting for approval: its picture and link are shown only to who added it."
        case .rejected: "Rejected."
        }
    }

    static func productMessage(for error: any Error) -> String {
        switch error {
        case APIError.rejected(let message): message
        case APIError.status(403): "You may not add products on this wall."
        case APIError.unauthorized: "This device was signed out. Sign in again."
        default: "The instance could not be reached."
        }
    }
}
