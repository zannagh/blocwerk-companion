import Foundation

/// What the "Mark Variant" page offers for one boulder, worked out from the wall's documents as the web's
/// `GetVariantChoicesAsync` does: the wall's current boulders (not drafts, archived or historic ones) but this one.
struct VariantChoices: Equatable, Sendable {
    let boulderName: String
    let parentId: UUID?
    let choices: [VariantChoice]
    /// Variants that are drafts, archived or historic: not listed, they stay linked.
    let unlistedVariants: Int
    /// The reader may change this boulder's variants (true when the instance did not say).
    let canEdit: Bool

    init(boulderId: UUID, boulders: [BouldersDocumentBoulder], meta: [UUID: BoulderMeta]?) {
        let me = boulders.first { $0.id == boulderId }
        let current = boulders.filter { !$0.isDraft && !$0.isArchived && !$0.isHistoric }
        let names = Dictionary(boulders.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        boulderName = me?.name ?? ""
        parentId = me?.parentBoulderId
        canEdit = meta?[boulderId]?.canEdit ?? true
        unlistedVariants = boulders.count { $0.parentBoulderId == boulderId && ($0.isDraft || $0.isArchived || $0.isHistoric) }
        choices = current.filter { $0.id != boulderId }.map { boulder in
            VariantChoice(
                id: boulder.id, name: boulder.name, grade: LapGrades.label(boulder.grade, lapGrades: boulder.lapGrades),
                isVariant: boulder.parentBoulderId == boulderId,
                isParent: me?.parentBoulderId == boulder.id,
                isSibling: me?.parentBoulderId != nil && boulder.parentBoulderId == me?.parentBoulderId,
                canMove: meta.map { $0[boulder.id]?.canEdit ?? false } ?? true,
                variantCount: current.count { $0.parentBoulderId == boulder.id },
                parentName: boulder.parentBoulderId.flatMap { $0 == boulderId ? nil : names[$0] })
        }
    }
}
