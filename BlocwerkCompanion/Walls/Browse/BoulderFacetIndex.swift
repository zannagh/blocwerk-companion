import Foundation

/// The browser's facets per listed boulder, by the server's rules (`BoulderFamilies`, `BoulderHoldTypes.Effective`): a
/// family has every style and hold type of its head and variants, and a boulder's hold types are the ones set on it,
/// else the one grip its gripped holds show.
enum BoulderFacetIndex {
    static func facets(
        _ boulders: [BouldersDocumentBoulder], families: [UUID: BoulderFamily], holds: HoldsDocument?,
        styles: BoulderStyleCatalog = .builtIn, holdTypes catalog: BoulderHoldTypeCatalog = .builtIn
    ) -> [UUID: BoulderFacets] {
        let byId = Dictionary(boulders.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let holdsById = Dictionary((holds?.holds ?? []).map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var result: [UUID: BoulderFacets] = [:]
        for (id, family) in families {
            let members = ([id] + family.variantIds).compactMap { byId[$0] }
            result[id] = BoulderFacets(
                styles: members.reduce(0) { $0 | styles.value(of: $1.styles ?? []) },
                holdTypes: members.reduce(0) { $0 | holdTypes(of: $1, holds: holdsById, catalog: catalog) })
        }
        return result
    }

    /// The types set on the boulder (its `holdTypes`, or the single `holdType` of an older server), else the inferred grip.
    /// A wall's own type is only ever set, never inferred; nor is a grip when the only types set are ones the app cannot
    /// read (the server files the boulder under those).
    static func holdTypes(
        of boulder: BouldersDocumentBoulder, holds: [UUID: HoldsDocumentHold], catalog: BoulderHoldTypeCatalog = .builtIn
    ) -> Int {
        let names = setHoldTypeNames(of: boulder)
        return names.isEmpty ? inferredHoldType(of: boulder, holds: holds) : catalog.value(of: names)
    }

    /// The types set on the boulder that the wall's catalog can read (0 for none).
    static func setHoldTypes(of boulder: BouldersDocumentBoulder, catalog: BoulderHoldTypeCatalog = .builtIn) -> Int {
        catalog.value(of: setHoldTypeNames(of: boulder))
    }

    /// The names the boulder's hold types are set by: its `holdTypes`, or the single `holdType` of an older server.
    static func setHoldTypeNames(of boulder: BouldersDocumentBoulder) -> [String] {
        boulder.holdTypes ?? [boulder.holdType].compactMap { $0 }
    }

    /// The grip the boulder's gripped holds show (hand holds not used as footholds only), whatever is set on it.
    static func inferredHoldType(of boulder: BouldersDocumentBoulder, holds: [UUID: HoldsDocumentHold]) -> Int {
        let gripped = boulder.holds.compactMap { mark -> Int? in
            guard let hold = holds[mark.holdId], hold.category == "Hand", mark.usage != HoldUsage.footOnly.rawValue else {
                return nil
            }
            return BoulderHoldTypeFlags.grip(ofHand: hold.handType)
        }
        return inferred(gripped)
    }

    /// The most common grip, when at least half the gripped holds have one and it beats every other (a tie tells
    /// nothing); 0 means none.
    static func inferred(_ gripped: [Int]) -> Int {
        let typed = gripped.filter { $0 != 0 }
        guard !typed.isEmpty, typed.count * 2 >= gripped.count else {
            return 0
        }
        let ranked = Dictionary(grouping: typed, by: { $0 }).map { ($0.key, $0.value.count) }.sorted { $0.1 > $1.1 }
        return ranked.count > 1 && ranked[0].1 == ranked[1].1 ? 0 : ranked[0].0
    }
}
