/// A list filtered to one style or hold type: what the gym says is it, then what only climbers say, the most first.
struct SectionTagGroup: Identifiable, Equatable, Sendable {
    let byGym: Bool
    let heading: String
    let boulders: [SectionBoulder]

    var id: Bool { byGym }

    /// Equal ones keep the order they came in; an empty group is left out.
    static func groups(of boulders: [SectionBoulder], like: SectionTag) -> [SectionTagGroup] {
        let gym = boulders.filter { $0.tags?.namedByGym(like) == true }
        let counts = boulders.map { $0.tags?.climbers(like) ?? 0 }
        let places = boulders.indices.filter { counts[$0] > 0 }
            .sorted { a, b in counts[a] != counts[b] ? counts[a] > counts[b] : a < b }
        let climbers = places.map { boulders[$0] }
        let word = like.name.lowercased()
        return [
            SectionTagGroup(byGym: true, heading: "The gym says \(word)", boulders: gym),
            SectionTagGroup(byGym: false, heading: "Climbers say \(word)", boulders: climbers),
        ].filter { !$0.boulders.isEmpty }
    }

    /// The number a row of this group says; none for the gym's word.
    func climbers(of boulder: SectionBoulder, like: SectionTag) -> Int {
        byGym ? 0 : boulder.tags?.climbers(like) ?? 0
    }
}
