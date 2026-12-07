import Foundation

/// The boulder page's byline, as the web's: "Set by A & B · added by C" with setters, "by C" without; the names come
/// from `boulder-meta`'s ids and the wall's members. Without them (an older instance, no members read) it is the
/// document's own "by {setBy}".
enum BoulderByline {
    /// The web's name for a creator who is gone, hidden or nameless (`PlaceholderIdentity.DisplayName`).
    static let placeholder = "Ghost"

    static func text(setBy: String, meta: BoulderMeta?, members: [WallMember]?) -> String {
        guard let meta, let members else {
            return "by \(setBy)"
        }
        // The members the reader may see (hidden accounts reach a wall admin only, as on the web).
        let names = Dictionary(members.map { ($0.userId, $0.name) }, uniquingKeysWith: { first, _ in first })
        // No creator id: the web's placeholder. A creator the members do not list (who left the wall) is still named
        // on the web, so the document's wording stands in.
        let creator = meta.createdByUserId.map { names[$0].flatMap(nonBlank) } ?? placeholder
        if meta.setterIds.isEmpty {
            return "by \(creator ?? setBy)"
        }
        let setters = meta.setterIds.compactMap { names[$0] }.compactMap(nonBlank)
        // A setter or creator the app cannot name: the document's own wording beats a partial byline.
        guard setters.count == meta.setterIds.count, let creator else {
            return "by \(setBy)"
        }
        return "Set by \(joined(setters)) · added by \(creator)"
    }

    /// "A", "A & B", "A, B & C".
    static func joined(_ names: [String]) -> String {
        guard let last = names.last else {
            return ""
        }
        return names.count == 1 ? last : names.dropLast().joined(separator: ", ") + " & " + last
    }

    private static func nonBlank(_ name: String) -> String? {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        return trimmed.isEmpty ? nil : trimmed
    }
}
