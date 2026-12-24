/// What a read of a section's boulder brought: what the queue applied before it is in there.
enum SectionBoulderRead {
    case nothing
    /// The boulder with the reader's logs, but not its comments.
    case boulderOnly
    case all
}
