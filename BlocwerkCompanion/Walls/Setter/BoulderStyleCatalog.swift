import Foundation

/// The styles of one wall, as the server's `BoulderStyleCatalog`: the built-in ones (`BoulderStyleFlags`), then the wall's
/// own from the boulders document, in flag order. Whatever shows, offers or reads a boulder's styles asks the wall's
/// catalog. A name the catalog does not know (a newer built-in style, a style of the wall the app cannot read) is kept
/// as a name: it is shown as it is and never sent, and `known` tells the server to leave it alone on a save.
struct BoulderStyleCatalog: Hashable, Sendable {
    /// The icon of a wall's own style (the web's tag).
    static let customIcon = "style-custom"
    static let builtIn = BoulderStyleCatalog()

    /// Every style of the wall in display order, hidden ones included.
    let definitions: [BoulderStyleOption]
    /// The flags of the wall's hidden styles.
    let hiddenFlags: Int

    init(own: [BouldersDocumentStyle] = []) {
        let custom = own.filter { Self.isCustom($0.flag) }.sorted { $0.flag < $1.flag }
        definitions = BoulderStyleFlags.all + custom.map {
            BoulderStyleOption(flag: $0.flag, label: $0.name, icon: Self.customIcon, description: "A style of this wall")
        }
        hiddenFlags = custom.filter(\.hidden).reduce(0) { $0 | $1.flag }
    }

    /// Every flag the app can show and switch off on this wall: the revise's `knownStyles`. A stored style outside it
    /// survives the save.
    var known: Int {
        definitions.reduce(0) { $0 | $1.flag }
    }

    /// The styles to offer: all but the hidden ones, plus any hidden one `current` already has (so it can be switched off).
    func offered(current: Int = 0) -> [BoulderStyleOption] {
        definitions.filter { current & $0.flag != 0 || hiddenFlags & $0.flag == 0 }
    }

    /// The flags of the styles the document names (case-insensitive); a name the wall does not have is left out.
    func value(of names: [String]) -> Int {
        names.reduce(0) { $0 | (definition(named: $1)?.flag ?? 0) }
    }

    /// The names the catalog cannot read, as the document spells them, in its order.
    func unknownNames(in names: [String]) -> [String] {
        names.filter { definition(named: $0) == nil }
    }

    private func definition(named name: String) -> BoulderStyleOption? {
        definitions.first { $0.label.caseInsensitiveCompare(name) == .orderedSame }
    }

    /// Whether `flag` is exactly one bit of the range a wall's own styles take (bits 16 to 30).
    static func isCustom(_ flag: Int) -> Bool {
        flag & 0x7FFF_0000 == flag && flag != 0 && flag & (flag - 1) == 0
    }
}
