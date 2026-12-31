/// Everything that waits, in the server's order: grouped, the longest waiting first.
struct AttentionList: Codable, Equatable, Sendable {
    var count = 0
    var entries: [AttentionEntry] = []
    var moreReports = 0

    /// The groups that have entries, with the website's headings, in the website's order.
    var groups: [AttentionGroup] {
        AttentionGroup.headings.compactMap { key, title in
            let found = entries.filter { $0.group == key && $0.known != nil }
            return found.isEmpty ? nil : AttentionGroup(title: title, entries: found)
        }
    }
}
