import Foundation

/// One server-sent event: its type (`message` by default), its id (a feed cursor) and its data lines joined.
struct SSEEvent: Hashable, Sendable {
    var type = "message"
    var id: String?
    var data = ""
}
