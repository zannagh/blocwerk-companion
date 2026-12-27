/// A boulder's styles after the reader voted, and the reader's own vote.
struct SectionStyleAnswer: Codable, Equatable, Sendable {
    /// Nil after taking back where the reader does not read the boulder any more.
    let tags: SectionTags?
    /// Nil when the reader took it all back.
    let mine: SectionStyleChoice?
}
