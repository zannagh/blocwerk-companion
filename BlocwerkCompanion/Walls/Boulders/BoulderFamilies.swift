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
        let scores = family.grades.map(GradeScoring.score).filter { $0 > 0 }
        return scores.isEmpty || scores.contains { (min == nil || $0 >= min!) && (max == nil || $0 <= max!) }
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
