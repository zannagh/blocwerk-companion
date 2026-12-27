/// What a gym's boulder is like: the gym's word, and what climbers said beside it. What the gym named is never counted.
struct SectionTags: Codable, Hashable, Sendable {
    var styles: [String] = []
    var holdTypes: [String] = []
    var votedStyles: [SectionTagCount] = []
    var votedHoldTypes: [SectionTagCount] = []

    /// The gym's word, in the fixed order.
    var gym: [SectionTag] {
        SectionTag.ordered(
            styles.map { SectionTag(isStyle: true, name: $0) } + holdTypes.map { SectionTag(isStyle: false, name: $0) })
    }

    /// Those climbers said.
    var voted: [SectionTag] {
        votedStyles.filter { $0.count > 0 }.map { SectionTag(isStyle: true, name: $0.name) }
            + votedHoldTypes.filter { $0.count > 0 }.map { SectionTag(isStyle: false, name: $0.name) }
    }

    /// All the boulder has.
    var every: [SectionTag] {
        SectionTag.ordered(gym + voted)
    }

    func namedByGym(_ tag: SectionTag) -> Bool {
        (tag.isStyle ? styles : holdTypes).contains { SectionTag(isStyle: tag.isStyle, name: $0) == tag }
    }

    /// None where the gym named it.
    func climbers(_ tag: SectionTag) -> Int {
        guard !namedByGym(tag) else {
            return 0
        }
        let counts = tag.isStyle ? votedStyles : votedHoldTypes
        return counts.first { SectionTag(isStyle: tag.isStyle, name: $0.name) == tag }?.count ?? 0
    }

    func has(_ tag: SectionTag) -> Bool {
        namedByGym(tag) || climbers(tag) > 0
    }
}
