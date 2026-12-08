import Foundation

/// One group action as the web's look-over list offers it: its button, the question asked first, and what it sends.
struct LookOverGroupAction: Identifiable, Equatable, Sendable {
    /// The section it stands in.
    let section: String
    let label: String
    let question: String
    let kind: LookOverBulkKind
    let request: LookOverBulkRequest
    /// Removing holds is the one action shown as destructive.
    var isDestructive = false

    var id: String {
        "\(kind.rawValue)|\(label)"
    }
}
