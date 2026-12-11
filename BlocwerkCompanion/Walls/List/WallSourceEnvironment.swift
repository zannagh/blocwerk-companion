import SwiftUI

/// The source a page of the Walls tab reads, with the admin service kept for it. The demo wall offered below an empty
/// list gets its own, so its pages read with the share token and show read-only gates.
struct WallSourceEnvironment: ViewModifier {
    let source: any WallDataSource
    let readerId: UUID?

    func body(content: Content) -> some View {
        content
            .environment(\.wallDataSource, source)
            .environment(\.wallAdmin, WallAdmins.service(for: source, readerId: readerId))
    }
}
