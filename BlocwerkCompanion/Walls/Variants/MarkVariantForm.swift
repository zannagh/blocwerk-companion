import SwiftUI

/// The form part of "Mark Variant": the two modes, the search, the rows and the web's hints.
struct MarkVariantForm: View {
    @Bindable var model: MarkVariantModel
    let peek: (UUID) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text("How are they related?").bwFont(.button).foregroundStyle(.bwTextHeading)
            Picker("How are they related?", selection: $model.asParent) {
                Text("Variants of this boulder").tag(true)
                Text("A variant of…").tag(false)
            }
            .pickerStyle(.segmented)
            Text(modeHint).bwFont(.small).foregroundStyle(.bwTextSecondary)
            BWInputField(title: "Search boulders", text: $model.search)
        }
        VStack(spacing: 0) {
            if model.visible.isEmpty {
                Text("No boulders to choose from.").bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            if !model.asParent, model.choices?.parentId != nil {
                notAVariantRow
            }
            ForEach(model.visible) { choice in
                VariantRow(
                    choice: choice, asParent: model.asParent, isOn: isOn(choice.id),
                    toggle: { toggle(choice.id) }, peek: { peek(choice.id) })
                Divider()
            }
        }
        .bwCard(padding: BWSpace.l)
        if model.asParent && model.notMovable > 0 {
            Text("\(model.notMovable) more can't be listed here: you may only mark boulders you may edit.")
                .bwFont(.small).foregroundStyle(.bwTextSecondary)
        }
        if model.asParent, let unlisted = model.choices?.unlistedVariants, unlisted > 0 {
            Text("\(unlisted) more (drafts, archived or historic) are not listed and stay linked.")
                .bwFont(.small).foregroundStyle(.bwTextSecondary)
        }
    }

    private var notAVariantRow: some View {
        Button { model.parentChoice = nil } label: {
            HStack(spacing: BWSpace.m) {
                Image(systemName: model.parentChoice == nil ? "largecircle.fill.circle" : "circle")
                    .foregroundStyle(model.parentChoice == nil ? Color.bwAccent : .bwTextSecondary)
                Text("Not a variant").bwFont(.body).foregroundStyle(.bwTextHeading)
                Spacer(minLength: 0)
            }
            .padding(.vertical, BWSpace.s)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    private var modeHint: String {
        guard model.asParent else {
            return "The boulder you pick becomes the parent."
        }
        if let parent = model.choices?.choices.first(where: \.isParent)?.name {
            return "They join \(parent)'s family. Pick \(parent) itself to make this boulder the parent."
        }
        return "This boulder stays or becomes the parent."
    }

    private func isOn(_ id: UUID) -> Bool {
        model.asParent ? model.checked.contains(id) : model.parentChoice == id
    }

    private func toggle(_ id: UUID) {
        if model.asParent {
            if model.checked.contains(id) {
                model.checked.remove(id)
            } else {
                model.checked.insert(id)
            }
        } else {
            model.parentChoice = id
        }
    }
}
