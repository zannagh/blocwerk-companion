import Foundation

/// The server-sent events wire format, line by line (WHATWG): `event:`, `data:` (several are joined with newlines),
/// `id:`, comments starting with `:` and `retry:` ignored; a blank line dispatches the event. An event without data is
/// dropped, as a browser does.
struct SSEParser: Sendable {
    private var pending = SSEEvent()
    private var hasData = false
    /// The last id seen, which a reconnect sends back.
    private(set) var lastEventId: String?

    /// Feeds one line (without its line break); returns the event a blank line completes.
    mutating func feed(_ line: String) -> SSEEvent? {
        if line.isEmpty {
            defer {
                pending = SSEEvent()
                hasData = false
            }
            guard hasData else {
                return nil
            }
            pending.id = lastEventId
            return pending
        }
        if line.hasPrefix(":") {
            return nil
        }
        let (field, value) = Self.split(line)
        switch field {
        case "event":
            pending.type = value.isEmpty ? "message" : value
        case "data":
            pending.data = hasData ? pending.data + "\n" + value : value
            hasData = true
        case "id" where !value.contains("\0"):
            lastEventId = value
        default:
            break
        }
        return nil
    }

    /// `field: value`, with one optional space after the colon; a line without a colon is a field with no value.
    private static func split(_ line: String) -> (String, String) {
        guard let colon = line.firstIndex(of: ":") else {
            return (line, "")
        }
        var value = line[line.index(after: colon)...]
        if value.hasPrefix(" ") {
            value = value.dropFirst()
        }
        return (String(line[..<colon]), String(value))
    }
}
