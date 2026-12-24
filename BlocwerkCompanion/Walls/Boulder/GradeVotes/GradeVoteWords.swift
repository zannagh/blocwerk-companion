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

    static func said(_ mine: GradeLabel, on block: GradeVoteBlock) -> String {
        "Your vote: \(mine.label)\(mine.label == block.setLabel ? ", felt right" : "")\(laps(block))"
    }

    static func question(_ block: GradeVoteBlock) -> String {
        (block.setLabel == nil ? "Which grade?" : "Felt like…") + laps(block)
    }

    private static func laps(_ block: GradeVoteBlock) -> String {
        block.lap == 1 ? "" : " (\(block.lap) laps)"
    }
}
