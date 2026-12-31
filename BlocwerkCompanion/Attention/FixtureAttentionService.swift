/// Invented entries for screenshots and UI tests (`-bwAttention full|empty|many`); answering takes the entry away.
actor FixtureAttentionService: AttentionService {
    @MainActor private static var kept: [String: FixtureAttentionService] = [:]

    @MainActor
    static func shared(_ sample: String) -> FixtureAttentionService {
        let service = kept[sample] ?? FixtureAttentionService(sample: sample)
        kept[sample] = service
        return service
    }

    private var entries: [AttentionEntry]
    private let extra: Int
    /// As an instance without the routes.
    private let isOld: Bool

    init(sample: String) {
        isOld = sample == "old"
        entries = sample == "empty" ? [] : AttentionSamples.entries
        extra = sample == "many" ? 120 : 0
    }

    func list() -> AttentionList? {
        if isOld {
            return nil
        }
        return AttentionList(count: entries.count + extra, entries: entries, moreReports: extra)
    }

    func count() -> Int? {
        isOld ? nil : entries.count + extra
    }

    func answer(_ entry: AttentionEntry, _ answer: AttentionAnswer) {
        entries.removeAll { $0.id == entry.id }
    }
}
