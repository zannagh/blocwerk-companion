import Foundation

/// Which mark a grade label gets, from the disputes the reader may see.
struct GradeMarks: Equatable, Sendable {
    private struct Dispute: Equatable {
        let set: String
        /// The Font grade it counts as; nil while that is still the set grade.
        let countsAs: String?
    }

    /// Per boulder and graded number of laps.
    private var disputes: [UUID: [Int: Dispute]] = [:]

    init() {}

    /// The marks of a list's disputes; a boulder without a set grade there gets none.
    init(_ found: [GradeDispute], boulders: [BouldersDocumentBoulder]) {
        let byId = Dictionary(boulders.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        add(found) { dispute in
            byId[dispute.boulderId].flatMap { LapGrades.grade($0.grade, lapGrades: $0.lapGrades, laps: dispute.lap) }
        }
    }

    /// The marks of a gym section's list, which has no circuits.
    init(_ found: [GradeDispute], section boulders: [SectionBoulder]) {
        let grades = Dictionary(boulders.map { ($0.id, $0.grade) }, uniquingKeysWith: { first, _ in first })
        add(found) { $0.lap == 1 ? grades[$0.boulderId] ?? nil : nil }
    }

    private mutating func add(_ found: [GradeDispute], setGrade: (GradeDispute) -> String?) {
        for dispute in found {
            if let set = setGrade(dispute), !set.isEmpty {
                disputes[dispute.boulderId, default: [:]][dispute.lap] = Dispute(set: set, countsAs: dispute.grade)
            }
        }
    }

    /// The marks of one boulder's vote answer.
    init(boulderId: UUID, blocks: [GradeVoteBlock], inBetween: Bool) {
        for block in blocks {
            if let set = block.setGrade, let average = GradeAverage.of(block, inBetween: inBetween) {
                disputes[boulderId, default: [:]][block.lap] = Dispute(set: set, countsAs: average.countsAs)
            }
        }
    }

    /// The mark on a label that stands for one boulder, or for it and its variants; a circuit's is a range.
    func on(_ shown: String?, boulder: UUID, lapGrades: [String]?, variants: [UUID] = []) -> GradeMark? {
        guard let shown, !shown.isEmpty else {
            return nil
        }
        if LapGrades.isCircuit(lapGrades) || !variants.isEmpty {
            return ([boulder] + variants).contains { disputes[$0] != nil } ? .oneOfSeveral(shown) : nil
        }
        return onLap(shown, boulder: boulder, lap: 1)
    }

    /// The mark on the grade of one number of laps. The bubble speaks in the scale of the label shown, which need not be
    /// the reader's.
    func onLap(_ shown: String, boulder: UUID, lap: Int) -> GradeMark? {
        disputes[boulder]?[lap].map { .exact(shown, countsAs: Self.label($0, inScaleOf: shown)) }
    }

    /// Nil while it reads like the set grade: on the V scale 5+ and 6A are both V2.
    private static func label(_ dispute: Dispute, inScaleOf shown: String) -> String? {
        guard let countsAs = dispute.countsAs else {
            return nil
        }
        let usesFont = GradeScale.isFont(shown) ?? true
        let label = GradeScale.label(countsAs, usesFont: usesFont)
        return label == GradeScale.label(dispute.set, usesFont: usesFont) ? nil : label
    }
}
