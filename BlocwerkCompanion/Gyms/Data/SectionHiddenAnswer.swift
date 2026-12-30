/// A boulder's styles after the gym changed what of them it shows.
struct SectionHiddenAnswer: Codable, Equatable, Sendable {
    /// Without the hidden ones. Both are nil when the boulder is gone meanwhile.
    let tags: SectionTags?
    /// All that is hidden now.
    let hidden: SectionStyleChoice?
}
