import Foundation

/// The boulder actions over the fixtures: everything succeeds, and one proposal can be made, accepted or rejected.
actor StubBoulderActionService: BoulderActionService {
    private var proposals: [UUID: GradeProposal] = [:]
    private var sampled: Set<UUID> = []

    func publish(_ wallId: UUID, boulderId: UUID) async throws {}

    func confirmReview(_ wallId: UUID, boulderId: UUID) async throws {
        await StubSignedOffBoulders.shared.add(boulderId)
    }

    func setArchived(_ wallId: UUID, boulderId: UUID, archived: Bool) async throws {}

    func setTags(_ wallId: UUID, boulderId: UUID, styles: BoulderStyleChange?, holdTypes: BoulderHoldTypeChange?) async throws {}

    func proposal(_ wallId: UUID, boulderId: UUID) async throws -> GradeProposalState {
        state(boulderId)
    }

    func propose(_ wallId: UUID, boulderId: UUID, grade: String, requestId: UUID) async throws -> GradeProposalState {
        proposals[boulderId] = GradeProposal(
            id: UUID(), proposedGrade: grade, proposedByUserId: nil, proposedByName: "You", createdAt: Date())
        return state(boulderId)
    }

    func accept(_ wallId: UUID, boulderId: UUID, proposal: GradeProposal) async throws -> GradeProposalState {
        guard proposals[boulderId]?.proposedGrade == proposal.proposedGrade else {
            throw BoulderActionError.changed("The proposal changed meanwhile.")
        }
        proposals[boulderId] = nil
        return state(boulderId)
    }

    func reject(_ wallId: UUID, boulderId: UUID, proposalId: UUID) async throws -> GradeProposalState {
        proposals[boulderId] = nil
        return state(boulderId)
    }

    private func state(_ boulderId: UUID) -> GradeProposalState {
        if DebugLaunch.proposalSample && !sampled.contains(boulderId) {
            sampled.insert(boulderId)
            proposals[boulderId] = GradeProposal(
                id: UUID(), proposedGrade: "7A", proposedByUserId: nil, proposedByName: "Sam Sender", createdAt: Date())
        }
        return GradeProposalState(proposal: proposals[boulderId], canPropose: true, canResolve: true)
    }
}
