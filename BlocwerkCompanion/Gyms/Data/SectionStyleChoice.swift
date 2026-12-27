/// Styles and hold types named together, by name, as they are read and sent: one person's vote.
struct SectionStyleChoice: Codable, Hashable, Sendable {
    /// The most one person says about one boulder, styles and hold types together.
    static let most = 3

    let styles: [String]
    let holdTypes: [String]

    /// Always in the fixed order.
    init(_ tags: Set<SectionTag>) {
        let ordered = SectionTag.ordered(tags)
        styles = ordered.filter(\.isStyle).map(\.name)
        holdTypes = ordered.filter { !$0.isStyle }.map(\.name)
    }

    var tags: Set<SectionTag> {
        Set(styles.map { SectionTag(isStyle: true, name: $0) } + holdTypes.map { SectionTag(isStyle: false, name: $0) })
    }
}
