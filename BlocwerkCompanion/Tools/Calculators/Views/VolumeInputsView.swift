import SwiftUI

/// The fields of the chosen volume.
struct VolumeInputsView: View {
    @Bindable var model: VolumeCalculatorModel

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xl) {
            switch model.mode {
            case .pyramid:
                sides
                CalculatorField(title: "Base Edge (mm)", text: $model.baseEdge)
                CalculatorField(title: "Height (mm)", text: $model.height)
            case .byAngle:
                sides
                CalculatorField(title: "Face Angle (°)", text: $model.faceAngle)
                CalculatorField(title: "Edge Length (mm)", text: $model.edgeLength)
            case .diamond:
                CalculatorField(title: "Width (mm)", text: $model.diamondWidth)
                CalculatorField(title: "Length (mm)", text: $model.diamondLength)
                CalculatorField(title: "Tip Height (mm)", text: $model.diamondHeight)
            case .roof:
                CalculatorField(title: "Base Length (mm)", text: $model.roofLength)
                CalculatorField(title: "Base Width (mm)", text: $model.roofWidth)
                CalculatorField(
                    title: "Ridge Length (mm)", text: $model.roofRidge,
                    hint: "The horizontal top edge. Shorter than the base length; equal to it gives vertical ends.")
                CalculatorField(title: "Height (mm)", text: $model.roofHeight)
            }
            CalculatorField(title: "Wood Thickness (mm)", text: $model.thickness)
        }
    }

    private var sides: some View {
        HStack {
            Text("Sides").bwFont(.body).foregroundStyle(.bwText)
            Spacer()
            Picker("Sides", selection: $model.sides) {
                ForEach(3...8, id: \.self) { Text("\($0) sides").tag($0) }
            }
            .pickerStyle(.menu)
            .tint(.bwTextHeading)
        }
    }
}
