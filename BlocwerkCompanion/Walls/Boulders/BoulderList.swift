import Foundation

/// The wall view's boulder list by the web app's rules: filter, sort, historic boulders sunk to the bottom of the
/// active list, the archive apart, a variant listed under its parent.
enum BoulderList {
    static func apply(
        _ boulders: [BouldersDocumentBoulder], mine: MineMarks, filter: BoulderFilter,
        families: [UUID: BoulderFamily], facets: [UUID: BoulderFacets] = [:], meta: BoulderMetaFilter = .none
    ) -> BoulderListResult {
        let listed = boulders.filter { families[$0.id] != nil }
        let shown = listed.filter { boulder in
            let family = families[boulder.id]!
            return matches(boulder, mine: mine, filter: filter, family: family)
                && filter.scope.matches([boulder.id] + family.variantIds, facets: facets[boulder.id], mine: mine)
                && meta.matches([boulder.id] + family.variantIds, filter: filter)
        }
        let active = sorted(shown.filter { !$0.isArchived }, mine: mine, sort: filter.sort, families: families)
        return BoulderListResult(
            active: active.filter { !$0.isHistoric } + active.filter(\.isHistoric),
            archived: sorted(shown.filter(\.isArchived), mine: mine, sort: filter.sort, families: families))
    }

    /// Every active boulder, a variant as much as a parent: the wall's "Boulders" count.
    static func activeCount(_ boulders: [BouldersDocumentBoulder]) -> Int {
        boulders.count { !$0.isArchived }
    }

    static func matches(
        _ boulder: BouldersDocumentBoulder, mine: MineMarks, filter: BoulderFilter, family: BoulderFamily
    ) -> Bool {
        let members = [boulder.id] + family.variantIds
        if !BoulderListSearch.matches(boulder, terms: BoulderListSearch.terms(filter.search), variantNames: family.variantNames) {
            return false
        }
        let marks: [(Bool, (UUID) -> Bool)] = [
            (filter.attempted, { mine.tick(for: $0) != nil }),
            (filter.done, mine.isSent),
            (filter.notDone, { !mine.isSent($0) }),
            (filter.favourites, mine.isFavourite),
        ]
        for (isOn, test) in marks where isOn && !members.contains(where: test) {
            return false
        }
        let min = score(filter.gradeMin)
        let max = score(filter.gradeMax)
        return (min == nil && max == nil) || BoulderFamilies.matchesGradeRange(family, min: min, max: max)
    }

    private static func sorted(
        _ boulders: [BouldersDocumentBoulder], mine: MineMarks, sort: BoulderSort, families: [UUID: BoulderFamily]
    ) -> [BouldersDocumentBoulder] {
        func lowest(_ boulder: BouldersDocumentBoulder) -> Int {
            families[boulder.id]?.lowestScore ?? 0
        }
        // Stable: equal keys keep the document's order, as LINQ's OrderBy does.
        let keyed: [(Int, BouldersDocumentBoulder, Double)] = boulders.enumerated().map { index, boulder in
            let key: Double = switch sort {
            case .newest: -boulder.createdAt.timeIntervalSince1970
            case .oldest: boulder.createdAt.timeIntervalSince1970
            case .gradeAscending: Double(lowest(boulder) == 0 ? Int.max : lowest(boulder))
            case .gradeDescending: -Double(lowest(boulder))
            case .rating: -(boulder.stats.ratingAverage ?? -1)
            case .myAttempts: -Double(mine.tick(for: boulder.id)?.attempts ?? 0)
            }
            return (index, boulder, key)
        }
        return keyed.sorted { ($0.2, $0.0) < ($1.2, $1.0) }.map(\.1)
    }

    private static func score(_ grade: String?) -> Int? {
        let score = GradeScoring.score(grade)
        return score == 0 ? nil : score
    }
}
