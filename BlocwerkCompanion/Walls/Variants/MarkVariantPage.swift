import SwiftUI

/// "Mark Variant", as the web's page: how the boulders are related, a search, the boulders to tick or pick (each with
/// Peek), the web's hints, and Cancel or Confirm. Only who may edit the boulder gets the form.
struct MarkVariantPage: View {
    @Environment(\.wallDataSource) private var source
    @Environment(\.dismiss) private var dismiss
    @State private var model: MarkVariantModel
    @State private var data: WallData?
    @State private var peek: BouldersDocumentBoulder?

    init(wallId: UUID, boulderId: UUID) {
        _model = State(initialValue: MarkVariantModel(wallId: wallId, boulderId: boulderId))
    }

    var body: some View {
        BWPage {
            BWBackTitle(title: "Mark Variant")
            if let choices = model.choices {
                Text(choices.boulderName).bwFont(.secondary).foregroundStyle(.bwTextSecondary)
                if choices.canEdit {
                    MarkVariantForm(model: model) { id in peek = data?.visibleBoulders.first { $0.id == id } }
                    submitRow
                } else {
                    BWEmptyState(message: "Only the creator, a setter, or a wall admin can change this boulder's variants.")
                }
            } else {
                BWLoadingText()
            }
        }
        .bwTopBar()
        .task(id: source?.cacheIdentity) { await load() }
        .sheet(item: $peek) { boulder in
            if let data {
                VariantPeekSheet(wallId: model.wallId, boulder: boulder, data: data)
            }
        }
    }

    private var submitRow: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            if let note = model.storedNote {
                BWNotice(text: note, kind: .info)
            }
            if let failure = model.failure {
                BWNotice(text: failure, kind: .danger)
            }
            HStack(spacing: BWSpace.m) {
                Button("Cancel") { dismiss() }
                    .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                Button(model.confirmTitle) {
                    Task {
                        if await model.confirm(source.map(VariantServices.service(for:))) {
                            dismiss()
                        }
                    }
                }
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                .disabled(model.isSaving || !model.canConfirm)
            }
        }
    }

    private func load() async {
        guard let source, model.choices == nil, let wall = try? await source.wall(model.wallId) else {
            return
        }
        data = wall
        let meta = await BoulderMetas.refresh(model.wallId, in: source)
        model.show(VariantChoices(boulderId: model.boulderId, boulders: wall.visibleBoulders, meta: meta))
    }
}
