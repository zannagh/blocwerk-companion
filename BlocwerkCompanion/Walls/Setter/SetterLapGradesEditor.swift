import SwiftUI

/// The switch that makes a boulder a circuit, with a grade for each number of laps, as the web's `LapGradesEditor`
/// under "Proposed Grade".
struct SetterLapGradesEditor: View {
    @Bindable var model: BoulderEditorModel

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Toggle("Circuit (climbed in laps)", isOn: circuit)
                .bwFont(.secondary)
                .foregroundStyle(.bwText)
                .frame(minHeight: 44)
                .disabled(model.grade?.isEmpty != false)
            if model.isCircuit {
                hint("The grade above is for one lap.")
                ForEach(model.lapGrades.indices, id: \.self) { index in
                    row(index)
                }
                buttons
                if model.lapGradesFall {
                    hint("More laps have an easier grade here. That is allowed, just check it is what you mean.")
                }
            } else if model.grade?.isEmpty != false {
                hint("Set the grade first: it is the one for one lap.")
            }
        }
    }

    private var circuit: Binding<Bool> {
        Binding {
            model.isCircuit
        } set: {
            model.setCircuit($0)
        }
    }

    private func row(_ index: Int) -> some View {
        let laps = LapGrades.count(index + 2)
        let shown = GradeScale.label(model.lapGrade(at: index), usesFont: model.usesFont)
        let selection = Binding {
            shown
        } set: { label in
            model.pickLapGrade(label, at: index)
        }
        return HStack(spacing: BWSpace.l) {
            Text(laps)
                .bwFont(.secondary)
                .fontWeight(.semibold)
                .foregroundStyle(.bwTextHeading)
                .frame(minWidth: 72, alignment: .leading)
                .accessibilityHidden(true)
            BWSelectField(title: laps, value: shown, selection: selection) {
                ForEach(model.offeredLapGrades(at: index), id: \.self) { grade in
                    Text(grade).tag(grade)
                }
            }
            .frame(maxWidth: 192)
        }
    }

    private var buttons: some View {
        FlowRow(spacing: BWSpace.m) {
            Button("Add a lap") { model.addLap() }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
                .disabled(!model.canAddLap)
            if model.lapGrades.count > 1 {
                Button("Remove the last lap") { model.removeLastLap() }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
        }
    }

    private func hint(_ text: String) -> some View {
        Text(text).bwFont(.small).foregroundStyle(.bwTextSecondary)
    }
}
