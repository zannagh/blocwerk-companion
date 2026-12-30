import Foundation

/// What the question offers to one reader (the web's `GradeVoteAsk`): a gym's own levels for one who sees them, else
/// grades in their scale.
struct GradeVoteChoices {
    let block: GradeVoteBlock
    var gym: GymVoteContext?
    var reader = GradeReader()
    var inBetween = false

    /// The block's votes in levels, for a reader who sees them.
    var levels: GradeLevelVotes? {
        reader.seesLevels && gym != nil ? block.levels : nil
    }

    private var isOpenTop: Bool {
        gym?.isOpenTop == true
    }

    /// "Felt right!".
    var right: GradeVotePick? {
        if let levels {
            return levels.set.map { .level($0.id) }
        }
        return block.setGrade.map(GradeVotePick.grade)
    }

    var below: GradeVoteChoice? {
        levels.map { Self.choice($0.below) } ?? Self.choice(block.below)
    }

    /// At an open top no level is harder: the next grade is.
    var above: GradeVoteChoice? {
        if let levels, !isOpenTop {
            return Self.choice(levels.above)
        }
        return Self.choice(block.above)
    }

    /// The list behind "Other". At an open top the grades above the set one stand beside the levels.
    var others: [GradeVoteChoice] {
        let grades = GradeScale.offered(usesFont: reader.usesFont, inBetween: inBetween, keeping: [block.setGrade])
            .map { GradeVoteChoice(label: $0, pick: .grade($0)) }
        guard levels != nil else {
            return grades
        }
        let offered = (gym?.offered ?? []).map { GradeVoteChoice(label: $0.name, pick: .level($0.id)) }
        guard isOpenTop, let set = block.setGrade else {
            return offered
        }
        return offered + grades.filter { GradeScoring.score($0.label) > GradeScoring.score(set) }
    }

    var otherTitle: String {
        levels == nil ? "Another grade" : "Another level"
    }

    /// A vote given by grade, as in an older app, is said as that grade.
    func said(_ mine: GradeLabel) -> String {
        let feltRight = levels == nil ? mine.label == block.setLabel : mine.grade == block.setGrade
        let label = levels?.mine?.name ?? mine.label
        return "Your vote: \(label)\(feltRight ? ", felt right" : "")\(GradeVoteWords.laps(block))"
    }

    private static func choice(_ level: GradeLevelName?) -> GradeVoteChoice? {
        level.map { GradeVoteChoice(label: $0.name, pick: .level($0.id)) }
    }

    private static func choice(_ grade: GradeLabel?) -> GradeVoteChoice? {
        grade.map { GradeVoteChoice(label: $0.label, pick: .grade($0.grade)) }
    }
}
