import SwiftUI

/// The boulder's styles and hold types, as the web's panels on the boulder page. Whoever may edit the boulder gets every
/// style and type as a chip that saves on the tap; with no hold type set the holds decide, and the one they suggest is
/// named. Everyone else sees the styles set and the hold types the browser files the boulder under.
struct BoulderTagsCard: View {
    let boulder: BouldersDocumentBoulder
    let wallId: UUID
    /// The wall's holds by id, for the type the holds suggest.
    let holds: [UUID: HoldsDocumentHold]
    /// The wall's styles and hold types.
    var styles = BoulderStyleCatalog.builtIn
    var holdTypes = BoulderHoldTypeCatalog.builtIn
    var canEdit: Bool?
    /// Reads the wall again after a save.
    var reload: () async -> Void = {}

    @Environment(\.wallDataSource) private var source
    @State private var edits = BoulderTagEdits()

    var body: some View {
        if canEdit == true {
            editable
        } else {
            readOnly
        }
    }

    private var editable: some View {
        VStack(alignment: .leading, spacing: BWSpace.l) {
            StyleChips(
                options: styles.offered(current: setStyles),
                value: binding(.styles, current: setStyles, save: { try await save(styles: $0) }),
                isDisabled: edits.isSaving, kept: styles.unknownNames(in: boulder.styles ?? []))
            StyleChips(
                title: "Hold types", options: holdTypes.offered(current: setHoldTypes),
                value: binding(.holdTypes, current: setHoldTypes, save: { try await save(holdTypes: $0) }),
                inferred: inferred, isDisabled: edits.isSaving,
                kept: holdTypes.unknownNames(in: BoulderFacetIndex.setHoldTypeNames(of: boulder)))
            if (edits.shown(.holdTypes) ?? setHoldTypes) == 0 {
                Text(inferredNote).bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            if let failure = edits.failure {
                Text(failure).bwFont(.small).foregroundStyle(.bwDangerText)
            }
        }
        .onChange(of: boulder) { edits.reset() }
    }

    @ViewBuilder
    private var readOnly: some View {
        let types = holdTypes.labels(of: BoulderFacetIndex.holdTypes(of: boulder, holds: holds, catalog: holdTypes))
            + holdTypes.unknownNames(in: BoulderFacetIndex.setHoldTypeNames(of: boulder))
        if let styles = boulder.styles, !styles.isEmpty {
            section("Styles", styles)
        }
        if !types.isEmpty {
            section("Hold types", types)
        }
    }

    private func section(_ title: String, _ names: [String]) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text(title).bwFont(.overline).foregroundStyle(.bwTextSecondary)
            FlowRow(spacing: BWSpace.m) {
                ForEach(names, id: \.self) { BWChip(text: $0) }
            }
        }
    }

    private var setStyles: Int {
        styles.value(of: boulder.styles ?? [])
    }

    private var setHoldTypes: Int {
        BoulderFacetIndex.setHoldTypes(of: boulder, catalog: holdTypes)
    }

    /// The type the holds suggest (what the browser uses while none is set).
    private var inferred: Int {
        BoulderFacetIndex.inferredHoldType(of: boulder, holds: holds)
    }

    private var inferredNote: String {
        if let type = BoulderHoldTypeFlags.labels(of: inferred).first {
            return "\(type) · from holds. Tap types to set them."
        }
        return "None yet. Tap types to set them."
    }

    /// A chip row's value: the tap shows at once and is saved (see `BoulderTagEdits`).
    private func binding(
        _ field: BoulderTagEdits.Field, current: Int, save: @escaping (Int) async throws -> Void
    ) -> Binding<Int> {
        Binding {
            edits.shown(field) ?? current
        } set: { next in
            guard let previous = edits.begin(field, to: next) else {
                return
            }
            Task { await edits.finish(field, next, previous: previous, save: save, reload: reload) }
        }
    }

    private func save(styles: Int) async throws {
        try await service().setTags(
            wallId, boulderId: boulder.id, styles: BoulderStyleChange(value: styles, known: self.styles.known), holdTypes: nil)
    }

    private func save(holdTypes: Int) async throws {
        let change = BoulderHoldTypeChange(keys: self.holdTypes.keys(of: holdTypes), known: self.holdTypes.known)
        try await service().setTags(wallId, boulderId: boulder.id, styles: nil, holdTypes: change)
    }

    private func service() throws -> any BoulderActionService {
        guard let source else {
            throw BoulderActionError.notAvailable
        }
        return BoulderActionServices.service(for: source)
    }
}
