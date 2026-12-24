import SwiftUI

/// What the boulder felt like, as the web page's grade votes: per graded number of laps what others say while the
/// setters have not decided, and one's own vote after a log.
struct GradeVoteCard: View {
    let model: GradeVotesModel
    let inBetween: Bool
    /// The average of a disputed grade is shown (not to a read-only guest).
    let showsMarks: Bool
    /// Reads the page again: a decision may have moved the grade.
    let decided: () async -> Void

    @Environment(\.wallDataSource) private var source

    var body: some View {
        if model.isShown {
            VStack(alignment: .leading, spacing: BWSpace.m) {
                ForEach(model.blocks, id: \.lap) { block in
                    if let leading = block.leading {
                        let average = showsMarks ? GradeAverage.of(block, inBetween: inBetween) : nil
                        GradeVoteDispute(block: block, leading: leading, average: average, isBusy: model.isBusy) { grade in
                            Task {
                                if await model.decide(service, on: block, moveTo: grade) {
                                    await decided()
                                }
                            }
                        }
                    }
                    if block.canVote || model.onlyTakesBack(block) {
                        GradeVoteAsk(
                            block: block, inBetween: inBetween, isBusy: model.isBusy, onlyTakesBack: !block.canVote
                        ) { grade in
                            Task { await model.vote(service, on: block, grade: grade) }
                        }
                    }
                }
                if let refusal = model.refusal {
                    BWNotice(text: refusal, kind: .danger)
                }
            }
        }
    }

    private var service: (any GradeVoteService)? {
        source.map(GradeVoteServices.service(for:))
    }
}
