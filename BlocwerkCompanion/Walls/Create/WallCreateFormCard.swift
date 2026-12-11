import SwiftUI

/// The create form's name, description and angle, as the web's: the angle slider with its word and the scale below.
struct WallCreateFormCard: View {
    @Binding var form: WallCreateForm

    var body: some View {
        BWCard(title: "Wall") {
            field("Wall Name") {
                BWInputField(title: "e.g. Garage Wall", text: $form.name)
                    .textInputAutocapitalization(.words)
            }
            field("Description (optional)") {
                BWInputField(title: "Describe your wall...", text: $form.description)
            }
            angle
        }
    }

    private var angle: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text("Wall Angle: \(form.angleText)")
                .bwFont(.secondary)
                .foregroundStyle(.bwText)
            Slider(value: degrees, in: 0...90, step: 1)
                .accessibilityLabel("Wall angle")
                .accessibilityValue("\(form.clampedAngle) degrees, \(WallAngleLabel.text(form.clampedAngle))")
            HStack {
                Text("0° Vertical")
                Spacer()
                Text("45° Overhang")
                Spacer()
                Text("90° Roof")
            }
            .bwFont(.small)
            .foregroundStyle(.bwTextSecondary)
            .accessibilityHidden(true)
            Text("The angle of the wall as a whole. If your wall is built from planes at different angles, draw a "
                + "segment per plane later, in the wall's settings on the web. This value then only applies where no "
                + "segment covers the wall.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
        }
    }

    private var degrees: Binding<Double> {
        Binding(get: { Double(form.angle) }, set: { form.angle = Int($0.rounded()) })
    }

    private func field(_ label: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text(label).bwFont(.small).foregroundStyle(.bwTextSecondary)
            content()
        }
    }
}
