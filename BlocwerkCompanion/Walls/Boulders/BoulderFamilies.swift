import Foundation

/// Groups variants under their parent, as the server's `BoulderFamilies`: a published variant of a published,
/// current parent has no row of its own.
enum BoulderFamilies {
    static func rows(_ boulders: [BouldersDocumentBoulder]) -> [UUID: BoulderFamily] {
        let byId = Dictionary(boulders.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var variants: [UUID: [BouldersDocumentBoulder]] = [:]
        for boulder in boulders where isUnderParent(boulder, byId) {
            variants[boulder.parentBoulderId!, default: []].append(boulder)
        }
        var rows: [UUID: BoulderFamily] = [:]
        for boulder in boulders where !isUnderParent(boulder, byId) {
            rows[boulder.id] = row(of: boulder, variants: variants[boulder.id] ?? [])
        }
        return rows
    }

    /// "6A–6C" over the scored grades, the one grade when they agree, else the first unscored one.
    static func gradeRange(_ grades: [String?]) -> String? {
        let all = grades.compactMap { $0 }.filter { !$0.isEmpty }
        let scored = all.filter { GradeScoring.score($0) > 0 }.sorted { GradeScoring.score($0) < GradeScoring.score($1) }
        guard let lowest = scored.first, let highest = scored.last else {
            return all.first
        }
        return GradeScoring.score(lowest) == GradeScoring.score(highest) ? lowest : "\(lowest)–\(highest)"
    }

    /// Ungraded families always match; otherwise one grade must lie in the range.
    static func matchesGradeRange(_ family: BoulderFamily, min: Int?, max: Int?) -> Bool {
        let spans = family.grades.map(span).filter { $0.highest > 0 }
        return spans.isEmpty || spans.contains { (min == nil || $0.highest >= min!) && (max == nil || $0.lowest <= max!) }
    }

    /// The lowest score of a grade filter, for `matchesGradeRange`; nil for no bound.
    static func lowestOf(_ easiest: String?) -> Int? {
        bound(easiest)
    }

    /// The highest score of a grade filter: up to V2 reaches 6A, which is V2 as well as 5+ is.
    static func highestOf(_ hardest: String?) -> Int? {
        bound(hardest.map(GradeScale.hardestFont))
    }

    private static func bound(_ grade: String?) -> Int? {
        let score = GradeScoring.score(grade)
        return score == 0 ? nil : score
    }

    /// An in-between grade reaches from one neighbour to the other, so a filter for either finds it.
    private static func span(_ grade: String?) -> (lowest: Int, highest: Int) {
        let between = grade.flatMap(InBetweenGrades.neighbours)
        return (GradeScoring.score(between?.lower ?? grade), GradeScoring.score(between?.upper ?? grade))
    }

    private static func isPublishedCurrent(_ boulder: BouldersDocumentBoulder) -> Bool {
        !boulder.isDraft && !boulder.isArchived && !boulder.isHistoric
    }

    private static func isUnderParent(_ boulder: BouldersDocumentBoulder, _ byId: [UUID: BouldersDocumentBoulder]) -> Bool {
        guard isPublishedCurrent(boulder), let parentId = boulder.parentBoulderId, let parent = byId[parentId] else {
            return false
        }
        return isPublishedCurrent(parent)
    }

    private static func row(of head: BouldersDocumentBoulder, variants: [BouldersDocumentBoulder]) -> BoulderFamily {
        let oneLap = [head.grade] + variants.map(\.grade)
        let grades = oneLap + ([head] + variants).flatMap { $0.lapGrades ?? [] }
        let scores = oneLap.map(GradeScoring.score).filter { $0 > 0 }
        let circuits = variants.filter { LapGrades.isCircuit($0.lapGrades) }.map(\.name)
        return BoulderFamily(
            variantCount: variants.count, gradeRange: gradeRange(grades), lowestScore: scores.min() ?? 0,
            grades: grades, variantNames: variants.map(\.name), variantIds: variants.map(\.id),
            circuit: circuitTag(head, circuits), circuitVariants: circuits)
    }

    private static func circuitTag(_ head: BouldersDocumentBoulder, _ variantNames: [String]) -> String? {
        if LapGrades.isCircuit(head.lapGrades) {
            return "circuit"
        }
        guard let first = variantNames.first else {
            return nil
        }
        return variantNames.count == 1 ? "circuit: \(first)" : "\(variantNames.count) circuit variants"
    }
}
