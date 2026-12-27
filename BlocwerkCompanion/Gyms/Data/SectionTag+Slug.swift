import Foundation

extension SectionTag {
    /// How the instance names it in a kept filter: "dynamic", "two-finger-pocket".
    var slug: String {
        name.lowercased().replacingOccurrences(of: " ", with: "-")
    }

    /// The tag a slug names. One this app does not know is a tag of its own, which no boulder here has: the filter drops it.
    init(slug: String) {
        if let known = Self.all.first(where: { $0.slug == slug.lowercased() }) {
            self = known
        } else {
            self.init(isStyle: true, name: slug)
        }
    }
}
