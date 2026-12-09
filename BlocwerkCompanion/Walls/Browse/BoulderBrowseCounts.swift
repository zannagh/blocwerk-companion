import Foundation

/// How many families each browser card holds, counted over the wall's listed families (not the filtered rows).
struct BoulderBrowseCounts: Equatable {
    var all = 0
    var withHoldTypes = 0
    var withStyles = 0
    /// Nil when the reader has no marks on this wall (a fresh member, the fixtures): no own-list cards then.
    var projects: Int?
    var favorites: Int?
    private var byScope: [BoulderScope: Int] = [:]

    init() {}

    /// `styles` and `holdTypes` are the cards the browser shows (a wall's hidden styles have none).
    init(
        families: [UUID: BoulderFamily], facets: [UUID: BoulderFacets], mine: MineMarks, hasMarks: Bool,
        styles: [BoulderStyleOption] = BoulderStyleFlags.all, holdTypes: [BoulderStyleOption] = BoulderHoldTypeFlags.all
    ) {
        let members = families.map { [$0.key] + $0.value.variantIds }
        all = families.count
        withHoldTypes = families.keys.count { (facets[$0]?.holdTypes ?? 0) != 0 }
        withStyles = families.keys.count { (facets[$0]?.styles ?? 0) != 0 }
        let scopes = holdTypes.map(BoulderScope.holdType) + styles.map(BoulderScope.style)
        for scope in scopes {
            byScope[scope] = families.keys.count { scope.matches([], facets: facets[$0], mine: mine) }
        }
        if hasMarks {
            projects = members.count { BoulderScope.projects.matches($0, facets: nil, mine: mine) }
            favorites = members.count { BoulderScope.favorites.matches($0, facets: nil, mine: mine) }
        }
    }

    func count(of scope: BoulderScope) -> Int {
        byScope[scope] ?? 0
    }
}
