import Foundation

/// Which mark a grade label gets, from the disputes the reader may see.
struct GradeMarks: Equatable, Sendable {
    /// Per boulder and graded number of laps: the label it counts as, or nil while that reads like the set grade.
    private var disputes: [UUID: [Int: String?]] = [:]

    init() {}

    /// The marks of a list's disputes; a boulder without a set grade there gets none.
    init(_ found: [GradeDispute], boulders: [BouldersDocumentBoulder], usesFont: Bool) {
        let byId = Dictionary(boulders.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        for dispute in found {
            guard let boulder = byId[dispute.boulderId],
                  let set = LapGrades.grade(boulder.grade, lapGrades: boulder.lapGrades, laps: dispute.lap), !set.isEmpty
            else {
                continue
            }
            let counts = GradeScale.label(dispute.grade ?? set, usesFont: usesFont)
            add(boulder.id, lap: dispute.lap, counts == GradeScale.label(set, usesFont: usesFont) ? nil : counts)
        }
    }

    /// The marks of one boulder's vote answer.
    init(boulderId: UUID, blocks: [GradeVoteBlock], inBetween: Bool) {
        for block in blocks {
            if let average = GradeAverage.of(block, inBetween: inBetween) {
                add(boulderId, lap: block.lap, average.differs ? average.label : nil)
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

    /// The mark on the grade of one number of laps.
    func onLap(_ shown: String, boulder: UUID, lap: Int) -> GradeMark? {
        disputes[boulder]?[lap].map { .exact(shown, countsAs: $0) }
    }

    private mutating func add(_ boulder: UUID, lap: Int, _ counts: String?) {
        disputes[boulder, default: [:]].updateValue(counts, forKey: lap)
    }
}
