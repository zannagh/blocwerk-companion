import Foundation
import Observation

/// The "Mark Variant" page, as the web's: two modes (this boulder's variants, or its parent), search, and confirm.
/// The instance answers with the links as stored; when they differ from the choice, the page shows them.
@MainActor
@Observable
final class MarkVariantModel {
    let wallId: UUID
    let boulderId: UUID
    private(set) var choices: VariantChoices?
    var asParent = true
    var checked: Set<UUID> = []
    var parentChoice: UUID?
    var search = ""
    private(set) var failure: String?
    private(set) var storedNote: String?
    private(set) var isSaving = false

    init(wallId: UUID, boulderId: UUID) {
        self.wallId = wallId
        self.boulderId = boulderId
    }

    func show(_ choices: VariantChoices) {
        self.choices = choices
        checked = Set(choices.choices.filter(\.isVariant).map(\.id))
        parentChoice = choices.parentId
        asParent = choices.parentId == nil
    }

    /// A boulder's own variants cannot be its parent, so the parent mode leaves them out; the variants mode lists
    /// the boulder's variants and those the reader may move, not its siblings.
    var visible: [VariantChoice] {
        let term = search.trimmingCharacters(in: .whitespaces)
        return (choices?.choices ?? [])
            .filter { asParent ? !$0.isSibling && ($0.isVariant || $0.canMove) : !$0.isVariant }
            .filter { term.isEmpty || $0.name.localizedCaseInsensitiveContains(term) }
    }

    var notMovable: Int {
        (choices?.choices ?? []).count { !$0.canMove && !$0.isVariant && !$0.isSibling }
    }

    var canConfirm: Bool {
        asParent || parentChoice != nil || choices?.parentId != nil
    }

    var confirmTitle: String {
        if isSaving {
            return "Saving..."
        }
        return asParent ? "Confirm \(checked.count) variant\(checked.count == 1 ? "" : "s")" : "Confirm parent"
    }

    /// True when the instance stored exactly the choice (the page can go back).
    func confirm(_ service: (any VariantService)?) async -> Bool {
        guard let service else {
            failure = BoulderActionError.notAvailable.errorDescription
            return false
        }
        isSaving = true
        failure = nil
        defer { isSaving = false }
        do {
            let asked = asParent ? checked : []
            let stored = asParent
                ? try await service.setVariants(wallId, boulderId: boulderId, variantIds: checked.sorted { $0.uuidString < $1.uuidString })
                : try await service.setParent(wallId, boulderId: boulderId, parentId: parentChoice)
            return took(stored, asked: asked)
        } catch {
            failure = (error as? LocalizedError)?.errorDescription ?? BoulderActionError.offline.errorDescription
            return false
        }
    }

    private func took(_ stored: VariantLinks, asked: Set<UUID>) -> Bool {
        let matches = asParent ? Set(stored.variantIds) == asked : stored.parentId == parentChoice
        guard !matches else {
            return true
        }
        checked = Set(stored.variantIds)
        parentChoice = stored.parentId
        storedNote = "The instance stored the links differently; this is what it kept."
        return false
    }
}
