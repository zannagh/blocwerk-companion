import SwiftUI

/// The boulder's styles and hold types, as the web's panels on the boulder page. Whoever may edit the boulder gets every
/// style and type as a chip that saves on the tap; with no hold type set the holds decide, and the one they suggest is
/// named. Everyone else sees the styles set and the hold types the browser files the boulder under.
struct BoulderTagsCard: View {
    let boulder: BouldersDocumentBoulder
    let wallId: UUID
    /// The wall's holds by id, for the type the holds suggest.
    let holds: [UUID: HoldsDocumentHold]
    var canEdit: Bool?
    /// Reads the wall again after a save.
    var reload: () async -> Void = {}

    @Environment(\.wallDataSource) private var source
    /// A tap's value until the wall is read again.
    @State private var styles: Int?
    @State private var holdTypes: Int?
    @State private var isSaving = false
    @State private var failure: String?

    var body: some View {
        if canEdit == true {
            editable
        } else {
            readOnly
        }
    }

    private var editable: some View {
        VStack(alignment: .leading, spacing: BWSpace.l) {
            StyleChips(value: binding($styles, current: setStyles, save: { try await save(styles: $0) }), isDisabled: isSaving)
            StyleChips(
                title: "Hold types", options: BoulderHoldTypeFlags.all,
                value: binding($holdTypes, current: setHoldTypes, save: { try await save(holdTypes: $0) }),
                inferred: inferred, isDisabled: isSaving)
            if (holdTypes ?? setHoldTypes) == 0 {
                Text(inferredNote).bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            if let failure {
                Text(failure).bwFont(.small).foregroundStyle(.bwDangerText)
            }
        }
        .onChange(of: boulder) {
            styles = nil
            holdTypes = nil
        }
    }

    @ViewBuilder
    private var readOnly: some View {
        let types = BoulderHoldTypeFlags.labels(of: BoulderFacetIndex.holdTypes(of: boulder, holds: holds))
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
        BoulderStyleFlags.value(of: boulder.styles ?? [])
    }

    private var setHoldTypes: Int {
        BoulderHoldTypeFlags.value(of: boulder.holdTypes ?? [boulder.holdType].compactMap { $0 })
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

    /// A chip row's value: the tap shows at once and is saved; a refusal puts the old value back and says why.
    private func binding(
        _ shown: Binding<Int?>, current: Int, save: @escaping (Int) async throws -> Void
    ) -> Binding<Int> {
        Binding {
            shown.wrappedValue ?? current
        } set: { next in
            let previous = shown.wrappedValue
            shown.wrappedValue = next
            Task {
                isSaving = true
                failure = nil
                defer { isSaving = false }
                do {
                    try await save(next)
                    await reload()
                } catch {
                    shown.wrappedValue = previous
                    failure = (error as? BoulderActionError)?.errorDescription ?? "The change could not be saved. Try again."
                }
            }
        }
    }

    private func save(styles: Int) async throws {
        try await service().setTags(wallId, boulderId: boulder.id, styles: styles, holdTypes: nil)
    }

    private func save(holdTypes: Int) async throws {
        try await service().setTags(wallId, boulderId: boulder.id, styles: nil, holdTypes: BoulderHoldTypeFlags.labels(of: holdTypes))
    }

    private func service() throws -> any BoulderActionService {
        guard let source else {
            throw BoulderActionError.notAvailable
        }
        return BoulderActionServices.service(for: source)
    }
}
