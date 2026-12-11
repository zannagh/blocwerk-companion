import SwiftUI

/// The areas, as the web's area editor: what a drawn box is, the list with "Checked again" and Remove, the whole-image
/// statement, and Save areas.
struct TrainingAreasPanel: View {
    let model: TrainingLabelModel

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.l) {
            if model.editable {
                Picker("Draw", selection: Bindable(model).drawKind) {
                    ForEach(TrainingAreaKind.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                if model.drawKind == .ignore {
                    Picker("Why ignore it", selection: Bindable(model).drawReason) {
                        ForEach(TrainingIgnoreReason.allCases, id: \.self) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.menu)
                }
                Text("Drag on the photo to draw a box.").bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            ForEach(model.areas) { area in
                HStack(spacing: BWSpace.m) {
                    Circle().fill(TrainingLabelCanvas.color(area.kind)).frame(width: 10, height: 10)
                    Text(area.title).bwFont(.secondary).foregroundStyle(.bwText)
                    if area.needsCheck {
                        Text("changed since it was checked").bwFont(.small).italic().foregroundStyle(.bwTextSecondary)
                    }
                    Spacer()
                    if model.editable {
                        if area.needsCheck {
                            Button("Checked again") { model.recheckArea(area.id) }
                                .buttonStyle(BWSecondaryButtonStyle(compact: true))
                        }
                        Button("Remove") { model.removeArea(area.id) }
                            .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    }
                }
            }
            Toggle("Whole image checked: every hold outside the ignored parts is labelled.",
                   isOn: Binding(get: { model.wholeImageChecked }, set: { model.setWholeImageChecked($0) }))
                .bwFont(.small)
                .disabled(!model.editable)
            if model.editable {
                Button("Save areas") { Task { await model.saveAreas() } }
                    .buttonStyle(BWPrimaryButtonStyle(compact: true))
                    .disabled(!model.areasChanged || model.isSaving)
            }
        }
        .bwCard()
    }
}
