import Foundation

/// `GET …/boulders/{b}/grade-proposal`: the open proposal, and which buttons the reader gets (as the web page).
struct GradeProposalState: Codable, Hashable, Sendable {
    let proposal: GradeProposal?
    /// Anyone but the creator may propose.
    let canPropose: Bool
    /// The creator, a setter or a wall admin may accept or reject.
    let canResolve: Bool
}
