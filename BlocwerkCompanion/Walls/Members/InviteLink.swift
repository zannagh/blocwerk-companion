import Foundation

/// An invite as pasted or opened: its token and, for a web link, the host it names (nil for a bare token or the app's
/// own `blocwerk-companion://join/…` link, which belong to the instance in use).
struct InviteLink: Equatable, Sendable {
    let token: String
    let host: String?
}
