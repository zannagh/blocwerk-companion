import SwiftUI

/// The boulder page's action notices under the header: the draft notice, the review notice, the archive's
/// notices and the grade proposal, with any refusal. A publish, sign-off or archive reads the wall again so the page
/// shows the new state.
struct BoulderActionsSection: View {
    let boulder: BouldersDocumentBoulder
    /// `boulder-meta`'s `canEdit`; nil when the instance did not say (the buttons show, a refusal comes back here).
    let canEdit: Bool?
    /// Why the boulder needs review; nil when it does not, or when the instance did not say.
    let review: BoulderReviewState?
    /// The wall allows grades in between.
    let inBetween: Bool
    /// The instance has no grade votes: the grade proposal card stands for them.
    let offersProposal: Bool
    let reload: () async -> Void

    @Environment(\.wallDataSource) private var source
    @State private var model: BoulderActionsModel

    init(
        boulder: BouldersDocumentBoulder, wallId: UUID, canEdit: Bool?, review: BoulderReviewState?, inBetween: Bool,
        offersProposal: Bool, reload: @escaping () async -> Void
    ) {
        self.boulder = boulder
        self.canEdit = canEdit
        self.review = review
        self.inBetween = inBetween
        self.offersProposal = offersProposal
        self.reload = reload
        _model = State(initialValue: BoulderActionsModel(wallId: wallId, boulderId: boulder.id))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            if let failure = model.failure {
                BWNotice(text: failure, kind: .danger)
            }
            if boulder.isDraft {
                BoulderDraftNotice(boulder: boulder, wallId: model.wallId, mayEdit: canEdit != false, isBusy: model.isBusy) {
                    Task { if await model.publish(service) { await reload() } }
                }
            }
            if let review {
                BoulderReviewNotice(
                    state: review, boulderId: boulder.id, wallId: model.wallId, mayEdit: canEdit != false, isBusy: model.isBusy,
                    confirm: { Task { if await model.confirmReview(service) { await reload() } } },
                    archive: { setArchived(true) })
            }
            if boulder.isArchived && !boulder.isHistoric && canEdit != false {
                BoulderArchivedNotice(isBusy: model.isBusy) { setArchived(false) }
            }
            if boulder.isHistoric && canEdit != false {
                BoulderHistoricNotice(boulder: boulder, wallId: model.wallId, isBusy: model.isBusy, setArchived: setArchived)
            }
            if let state = model.proposal, offersProposal, !boulder.isDraft {
                GradeProposalCard(
                    state: state, currentGrade: boulder.grade, inBetween: inBetween, isBusy: model.isBusy,
                    accept: { Task { await model.accept(service); await reload() } },
                    reject: { Task { await model.reject(service) } },
                    propose: { await model.propose(service, grade: $0) })
            }
        }
        .task(id: offersProposal ? source?.cacheIdentity : nil) {
            if offersProposal {
                await model.loadProposal(service)
            }
        }
    }

    private func setArchived(_ archived: Bool) {
        Task { if await model.setArchived(service, archived) { await reload() } }
    }

    private var service: (any BoulderActionService)? {
        source.map(BoulderActionServices.service(for:))
    }
}
