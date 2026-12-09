import Foundation

/// The hold types of one wall, as the server's `BoulderHoldTypeCatalog`: the built-in ones (`BoulderHoldTypeFlags`),
/// then the wall's own from the boulders document, in flag order. Whatever shows, offers, reads or sends a boulder's hold
/// types asks the wall's catalog. A name it does not know (a newer built-in type, a type of the wall the app cannot read)
/// is kept as a name: shown as it is, never sent, and `known` tells the server to leave it alone on a save.
struct BoulderHoldTypeCatalog: Hashable, Sendable {
    /// The icon of a wall's own hold type (the web's circled plus).
    static let customIcon = "hold-custom"
    static let builtIn = BoulderHoldTypeCatalog()

    /// Every hold type of the wall in display order, hidden ones included.
    let definitions: [BoulderStyleOption]
    /// The flags of the wall's hidden types.
    let hiddenFlags: Int

    init(own: [BouldersDocumentHoldType] = []) {
        let custom = own.filter { BoulderStyleCatalog.isCustom($0.flag) }.sorted { $0.flag < $1.flag }
        definitions = BoulderHoldTypeFlags.all + custom.map {
            BoulderStyleOption(flag: $0.flag, label: $0.name, icon: Self.customIcon, description: "A hold type of this wall")
        }
        hiddenFlags = custom.filter(\.hidden).reduce(0) { $0 | $1.flag }
    }

    /// Every flag the app can show and switch off on this wall: the revise's `knownHoldTypes` (127 plus the wall's own
    /// flags). A stored type outside it survives the save.
    var known: Int {
        definitions.reduce(0) { $0 | $1.flag }
    }

    /// The types to offer: all but the hidden ones, plus any hidden one `current` already has (so it can be switched off).
    func offered(current: Int = 0) -> [BoulderStyleOption] {
        definitions.filter { current & $0.flag != 0 || hiddenFlags & $0.flag == 0 }
    }

    /// The flags of the types the document names; a name the wall does not have is left out.
    func value(of names: [String]) -> Int {
        names.reduce(0) { $0 | (flag(named: $1) ?? 0) }
    }

    /// The names the catalog cannot read, as the document spells them, in its order.
    func unknownNames(in names: [String]) -> [String] {
        names.filter { flag(named: $0) == nil }
    }

    /// What a save sends for `flags`, in display order: a built-in type's name, a wall's own type's `custom-<bit>`
    /// (which still names it after a rename). A flag the wall does not have is not sent.
    func keys(of flags: Int) -> [String] {
        definitions.filter { flags & $0.flag != 0 }.map { option in
            BoulderStyleCatalog.isCustom(option.flag) ? Self.slug(of: option.flag) : option.label
        }
    }

    /// The set types by name, in display order (what the boulder page lists).
    func labels(of flags: Int) -> [String] {
        definitions.filter { flags & $0.flag != 0 }.map(\.label)
    }

    /// `custom-<bit>` for a wall's own flag (`custom-16` for 65536).
    static func slug(of flag: Int) -> String {
        "custom-\(flag.trailingZeroBitCount)"
    }

    /// A wall's own type by its name (any case) or its slug, else a built-in one by any spelling.
    private func flag(named name: String) -> Int? {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        let own = definitions.filter { BoulderStyleCatalog.isCustom($0.flag) }
        if let match = own.first(where: {
            $0.label.caseInsensitiveCompare(trimmed) == .orderedSame || Self.slug(of: $0.flag) == trimmed.lowercased()
        }) {
            return match.flag
        }
        let builtIn = BoulderHoldTypeFlags.value(of: [trimmed])
        return builtIn != 0 ? builtIn : nil
    }
}
