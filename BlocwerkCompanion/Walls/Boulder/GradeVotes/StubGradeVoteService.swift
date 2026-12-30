import Foundation

/// The grade votes over the fixtures. Without a sample it is an instance that has no votes (the grade proposal card
/// shows); with one, the sample boulders are disputed, and the reader is a `climber` who voted, one who is asked
/// (`ask`), or a `setter`.
actor StubGradeVoteService: GradeVoteService {
    /// The sample boulders' set grades per lap; any other boulder has none of this.
    private static let sets: [String: [String]] = [
        "3684eda9-3d87-4a3d-aaae-45959a323298": ["6B"],
        "745cf9e7-78cd-40b7-bc70-6ce9f2e76e8e": ["6B", "6C", "7A"],
        // In a gym's section.
        "6b1b0c2e-1111-4a6f-9c11-00000000f001": ["5+"],
    ]

    private let sample: String?
    private var boulders: [String: [GradeVoteBlock]] = [:]

    init(sample: String?) {
        self.sample = sample
    }

    func votes(_ boulder: String) async throws -> GradeVotes {
        GradeVotes(laps: try blocks(boulder))
    }

    func vote(_ boulder: String, _ request: GradeVoteRequest) async throws -> GradeVotes {
        try change(boulder, lap: request.lap) { block in
            if let level = request.levelId {
                let chosen = block.levels?.votes.first { $0.id == level }
                block.levels?.mine = chosen.map { GradeLevelName(id: $0.id, name: $0.name) }
            }
            let grade = request.grade ?? block.setGrade ?? ""
            block.mine = GradeLabel(grade: GradeScale.toFont(grade) ?? grade, label: grade)
        }
    }

    func withdraw(_ boulder: String, lap: Int) async throws -> GradeVotes {
        try change(boulder, lap: lap) { $0.mine = nil }
    }

    func decide(_ boulder: String, _ request: GradeDecisionRequest) async throws -> GradeVotes {
        try change(boulder, lap: request.lap) { block in
            let kept = request.grade ?? block.setGrade
            block.setGrade = kept
            block.setLabel = kept
            block.disputed = false
            block.leading = nil
            block.canDecide = false
        }
    }

    private func change(_ boulder: String, lap: Int, _ edit: (inout GradeVoteBlock) -> Void) throws -> GradeVotes {
        var found = try blocks(boulder)
        if let at = found.firstIndex(where: { $0.lap == lap }) {
            edit(&found[at])
        }
        boulders[boulder] = found
        return GradeVotes(laps: found)
    }

    private func blocks(_ boulder: String) throws -> [GradeVoteBlock] {
        guard let sample else {
            throw APIError.status(404)
        }
        if let known = boulders[boulder] {
            return known
        }
        let sets = Self.sets[String(boulder.suffix(36))] ?? []
        // Only one of a circuit's grades is disputed: that of two laps.
        let made = sets.indices.map { block(lap: $0 + 1, set: sets[$0], disputed: sets.count == 1 || $0 == 1, sample: sample) }
        boulders[boulder] = made
        return made
    }

    private func block(lap: Int, set: String, disputed: Bool, sample: String) -> GradeVoteBlock {
        let ladder = GradeScale.fontGrades
        let at = ladder.firstIndex(of: set) ?? 0
        let step = { (offset: Int) -> GradeLabel in
            let grade = ladder[min(max(at + offset, 0), ladder.count - 1)]
            return GradeLabel(grade: grade, label: grade)
        }
        var block = GradeVoteBlock(lap: lap, setGrade: set, setLabel: set, below: step(-1), above: step(1))
        block.canVote = sample != "setter"
        if disputed {
            block.disputed = true
            block.votes = [
                GradeVoteCount(grade: step(2).grade, label: step(2).label, count: 3),
                GradeVoteCount(grade: step(3).grade, label: step(3).label, count: 1),
            ]
            block.leading = step(2)
            block.mine = sample == "climber" ? step(2) : nil
            block.canDecide = sample == "setter"
        }
        return block
    }
}
