import SwiftUI

/// The picker's list, and under it the offer to add what is typed.
struct HoldProductList: View {
    let model: HoldProductPickerModel
    let present: UUID?

    var body: some View {
        LazyVStack(alignment: .leading, spacing: BWSpace.s) {
            ForEach(model.shown) { entry in
                row(entry.name, isOn: entry.id == present) { model.pick(entry) }
            }
            if let name = model.newName {
                let isMaker = model.maker == nil
                row(isMaker ? "Add “\(name)” as a manufacturer" : "Add “\(name)”", isOn: false) {
                    Task { await model.addNew() }
                }
                if !isMaker {
                    Text(HoldEditorText.addedForAll).bwFont(.small).foregroundStyle(.bwTextSecondary)
                }
            }
        }
        .disabled(model.isSending)
    }

    private func row(_ title: String, isOn: Bool, tap: @escaping () -> Void) -> some View {
        Button(action: tap) {
            HStack(spacing: BWSpace.m) {
                Text(title).bwFont(.body).foregroundStyle(.bwTextHeading)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if isOn {
                    Image(systemName: "checkmark").foregroundStyle(.bwAccent).accessibilityHidden(true)
                }
            }
            .frame(minHeight: 44)
            .contentShape(.rect)
        }
        .buttonStyle(.bwRow)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
