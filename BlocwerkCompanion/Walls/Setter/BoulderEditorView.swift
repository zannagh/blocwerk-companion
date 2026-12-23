import SwiftUI

/// The setter page, as the web's Create Boulder, Add Variant, Revise Boulder and Edit Draft pages: the variant
/// notice, name and grade, the hold picker, rules, styles and the save buttons. Saving queues the boulder.
struct BoulderEditorView: View {
    @Environment(\.wallDataSource) private var source
    @Environment(MarkQueue.self) private var queue
    @Environment(\.dismiss) private var dismiss
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @State private var model: BoulderEditorModel
    /// "Hold to see original": whether the old photo covers the picker.
    @State private var original = ReviseOriginalPress()

    init(wallId: UUID, mode: BoulderEditorMode) {
        _model = State(initialValue: BoulderEditorModel(wallId: wallId, mode: mode))
    }

    var body: some View {
        BWPage {
            BWPageTitle(model.title)
            switch model.state {
            case .loading:
                BWLoadingText()
            case .failed(let message):
                BWEmptyState(title: "This can't be set here", message: message)
            case .ready:
                if let grid = model.grid {
                    form(grid: grid)
                }
            }
        }
        .bwTopBar()
        .defaultScrollAnchor(DebugLaunch.scrollsToBottom ? .bottom : nil)
        .task(id: source?.cacheIdentity) {
            model.forgetReference(unlessFrom: source?.cacheIdentity)
            if model.state != .ready {
                await model.load(from: source)
            }
            await loadSetters()
            if let source, model.state == .ready {
                model.refuseIfNotEditable(await BoulderMetas.refresh(model.wallId, in: source))
            }
            if let source, model.state == .ready {
                let reads = SetterReads.service(for: source)
                await model.applyPrefill(from: reads)
                await model.preTickSetters(from: reads)
            }
            await model.loadReference(from: GenerationReads.service(forReader: source), identity: source?.cacheIdentity)
        }
    }

    @ViewBuilder
    private func form(grid: WallPanelGrid) -> some View {
        if let origin = model.variantOrigin {
            BWNotice(
                text: "Starting from all holds of \(origin). Remove or add holds and set the grade; the original stays as it is.",
                kind: .info)
        }
        BoulderNameField(name: $model.name) { model.shuffleName() }
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text("Proposed Grade").bwFont(.small).foregroundStyle(.bwTextSecondary)
            SetterGradePicker(grade: $model.grade, inBetween: model.inBetweenGrades) { model.usesFont = $0 }
            SetterLapGradesEditor(model: model)
        }
        RevisePrefillNotices(model: model)
        // While the old photo is up the picker takes no touch and is not read out: no hold is picked unseen under it.
        let oldPhoto = model.referencePanel
        HoldPickerView(model: model, grid: grid)
            .allowsHitTesting(original.pickerTakesInput(hasPhoto: oldPhoto != nil))
            .accessibilityHidden(original.covers(hasPhoto: oldPhoto != nil))
            .overlay {
                if original.isShown, let reference = model.reference, let oldPhoto {
                    ReviseOriginalPeek(wallId: model.wallId, original: reference, panel: oldPhoto)
                }
            }
        // Without a photo to show there is no button, so the picker is never disabled under an empty cover.
        if oldPhoto != nil {
            ReviseOriginalButton(press: $original)
        }
        if model.isRevise {
            ReviseOffPanelRow(model: model)
        }
        SetterRulesCard(model: model)
        StyleChips(options: model.styleOptions, value: $model.styles, kept: model.keptStyleNames)
        if model.isRevise {
            // As the web's revise page: with none set, the holds decide (the type they suggest is outlined).
            StyleChips(
                title: "Hold types", options: model.holdTypeOptions, value: $model.holdTypes, inferred: model.inferredHoldType,
                kept: model.keptHoldTypeNames)
        }
        SetterSettersCard(model: model)
        SetterSubmitRow(model: model) { isDraft in save(isDraft: isDraft) }
    }

    /// The wall's members for the "Setter(s)" card; without them the card stays hidden and the server decides.
    private func loadSetters() async {
        guard model.setterOptions.isEmpty, let service = WallMembersServices.current(instances: instances),
              let members = try? await service.members(of: model.wallId)
        else {
            return
        }
        var reader: UUID?
        if case .signedIn(let account?) = auth.state {
            reader = account.id
        }
        model.offerSetters(members, reader: reader)
    }

    private func save(isDraft: Bool) {
        let draft = model.draft(isDraft: isDraft)
        let action: MarkAction = model.isRevise
            ? .reviseBoulder(draft, original: model.original, requestId: UUID()) : .createBoulder(draft, requestId: UUID())
        queue.add(QueuedMark(wallId: model.wallId, boulderId: draft.id, action: action))
        if action.offersNotifications {
            PushCenter.shared.noteMeaningfulAction()
        }
        dismiss()
    }
}
