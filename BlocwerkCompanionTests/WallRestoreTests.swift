import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct WallRestoreTests {
    private func boulder(archived: Bool) -> BouldersDocumentBoulder {
        BouldersDocumentBoulder(
            id: UUID(), name: "Old one", grade: nil, generation: 0, draft: nil, isHistoric: false,
            isArchived: archived, createdAt: Date(), publishedAt: nil,
            setBy: "Test", noMatch: false, kickboardFootholdsOn: true, handsFollowFeet: true, footColorOnly: nil,
            stats: BouldersDocumentStats(ascents: 0, ratingCount: 0, ratingAverage: nil),
            holds: [], customRule: nil, styles: nil, parentBoulderId: nil, holdType: nil, holdTypes: nil)
    }

    private func meta(_ id: UUID, canEdit: Bool) -> BoulderMeta {
        BoulderMeta(boulderId: id, createdByUserId: nil, setterIds: [], hasBetaVideo: false, needsReview: false, canEdit: canEdit)
    }

    @Test func restoreShowsOnArchivedBouldersTheReaderMayEdit() {
        let archived = boulder(archived: true)
        let live = boulder(archived: false)
        #expect(WallViewModel.offersRestore(archived, meta: meta(archived.id, canEdit: true)))
        #expect(!WallViewModel.offersRestore(archived, meta: meta(archived.id, canEdit: false)))
        #expect(!WallViewModel.offersRestore(archived, meta: nil))
        #expect(!WallViewModel.offersRestore(live, meta: meta(live.id, canEdit: true)))
    }

    @Test func aDoubleTapRestoresOnceAndSaysSo() async {
        let service = CountingRestoreService()
        let model = WallViewModel(wallId: UUID())
        let archived = boulder(archived: true)
        async let first: Void = model.restore(archived, using: service, source: nil)
        async let second: Void = model.restore(archived, using: service, source: nil)
        _ = await (first, second)
        #expect(await service.calls == 1)
        #expect(model.notice == "\"Old one\" restored")
        #expect(model.restoring.isEmpty)
    }

    @Test func aRefusedRestoreSaysWhy() async {
        let model = WallViewModel(wallId: UUID())
        await model.restore(boulder(archived: true), using: CountingRestoreService(refusal: "Not yours."), source: nil)
        #expect(model.notice == "Restore failed: Not yours.")
    }
}

/// Counts restores, each taking a moment, or refuses them.
private actor CountingRestoreService: BoulderActionService {
    private(set) var calls = 0
    private let refusal: String?

    init(refusal: String? = nil) {
        self.refusal = refusal
    }

    func setArchived(_ wallId: UUID, boulderId: UUID, archived: Bool) async throws {
        calls += 1
        try await Task.sleep(for: .milliseconds(50))
        if let refusal {
            throw BoulderActionError.refused(refusal)
        }
    }

    func publish(_ wallId: UUID, boulderId: UUID) async throws {}

    func confirmReview(_ wallId: UUID, boulderId: UUID) async throws {}

    func setTags(_ wallId: UUID, boulderId: UUID, styles: BoulderStyleChange?, holdTypes: BoulderHoldTypeChange?) async throws {}

    func proposal(_ wallId: UUID, boulderId: UUID) async throws -> GradeProposalState {
        throw BoulderActionError.notAvailable
    }

    func propose(_ wallId: UUID, boulderId: UUID, grade: String, requestId: UUID) async throws -> GradeProposalState {
        throw BoulderActionError.notAvailable
    }

    func accept(_ wallId: UUID, boulderId: UUID, proposal: GradeProposal) async throws -> GradeProposalState {
        throw BoulderActionError.notAvailable
    }

    func reject(_ wallId: UUID, boulderId: UUID, proposalId: UUID) async throws -> GradeProposalState {
        throw BoulderActionError.notAvailable
    }
}
