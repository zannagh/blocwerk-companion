import SwiftUI

/// What the boulder felt like, as the web page's grade votes: per graded number of laps what others say while the
/// setters have not decided, and one's own vote after a log.
struct GradeVoteCard: View {
    let model: GradeVotesModel
    let inBetween: Bool
    /// The average of a disputed grade is shown (not to a read-only guest).
    let showsMarks: Bool
    /// A boulder of a gym's section.
    var gym: GymVoteContext?
    /// Reads the page again: a decision may have moved the grade.
    let decided: () async -> Void

    @Environment(\.wallDataSource) private var source
    @Environment(\.seesGymLevels) private var seesLevels

    var body: some View {
        if model.isShown {
            VStack(alignment: .leading, spacing: BWSpace.m) {
                ForEach(model.blocks, id: \.lap) { block in
                    if let leading = block.leading {
                        let average = showsMarks ? GradeAverage.of(block, inBetween: inBetween) : nil
                        GradeVoteDispute(
                            block: block, leading: leading, average: average, isBusy: model.isBusy, gym: gym,
                            levels: seesLevels && gym != nil ? block.levels : nil
                        ) { grade in
                            Task {
                                if await model.decide(service, on: block, moveTo: grade) {
                                    await decided()
                                }
                            }
                        }
                    }
                    if block.canVote || model.onlyTakesBack(block) {
                        GradeVoteAsk(
                            block: block, inBetween: inBetween, isBusy: model.isBusy, onlyTakesBack: !block.canVote, gym: gym
                        ) { pick in
                            Task { await vote(pick, on: block) }
                        }
                    }
                }
                if let refusal = model.refusal {
                    BWNotice(text: refusal, kind: .danger)
                }
            }
            .onChange(of: gym?.isStale(model.blocks) == true, initial: true) { _, isStale in
                if isStale {
                    Task { await decided() }
                }
            }
        }
    }

    /// A refusal can mean the page is old (the gym's levels, the set grade): it is read again.
    private func vote(_ pick: GradeVotePick?, on block: GradeVoteBlock) async {
        if await !model.vote(service, on: block, pick: pick) {
            await decided()
        }
    }

    private var service: (any GradeVoteService)? {
        source.map(GradeVoteServices.service(for:))
    }
}
