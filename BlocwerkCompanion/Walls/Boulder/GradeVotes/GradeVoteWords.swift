import Foundation

/// The web card's words.
enum GradeVoteWords {
    static func heading(_ block: GradeVoteBlock) -> String {
        block.lap == 1 ? "Grade votes" : "Grade votes for \(block.lap) laps"
    }

    /// On the V scale 5+ and 6A are both V2: then only the Font grade says what would change.
    static func move(_ block: GradeVoteBlock, to grade: GradeLabel) -> String {
        "\(block.setLabel == nil ? "Make it" : "Move to") \(grade.label == block.setLabel ? grade.grade : grade.label)"
    }

    static func keep(_ block: GradeVoteBlock) -> String {
        block.setLabel.map { "Keep \($0)" } ?? "Leave it without"
    }

    /// A decision is a grade beside the gym's level, which it never moves.
    static func move(_ block: GradeVoteBlock, to grade: GradeLabel, in levels: GradeLevelVotes?) -> String {
        guard let levels else {
            return move(block, to: grade)
        }
        let shown = grade.label == block.setLabel ? grade.grade : grade.label
        return levels.set.map { "Set \(shown), stays level \($0.name)" } ?? "Set \(shown)"
    }

    static func keep(_ block: GradeVoteBlock, in levels: GradeLevelVotes?, isOpenTop: Bool) -> String {
        if isOpenTop, let set = block.setLabel {
            return "Keep ≥ \(set)"
        }
        return levels?.set.map { "Keep \($0.name)" } ?? keep(block)
    }

    static func question(_ block: GradeVoteBlock) -> String {
        (block.setLabel == nil ? "Which grade?" : "Felt like…") + laps(block)
    }

    static func laps(_ block: GradeVoteBlock) -> String {
        block.lap == 1 ? "" : " (\(block.lap) laps)"
    }
}
