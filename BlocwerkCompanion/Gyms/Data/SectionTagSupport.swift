/// Which instances are known to have styles and hold types: an older one sends no `tags`, and the form then asks for none.
@MainActor
enum SectionTagSupport {
    private static var known: Set<String> = []

    static func note(_ read: [SectionTags?], from instance: String) {
        if read.contains(where: { $0 != nil }) {
            known.insert(instance)
        }
    }

    static func isKnown(_ instance: String) -> Bool {
        known.contains(instance)
    }
}
