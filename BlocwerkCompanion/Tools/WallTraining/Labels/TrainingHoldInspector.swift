import SwiftUI

/// The picked hold's labels: hand or foot, colour, size (a circle only), kickboard, and delete.
struct TrainingHoldInspector: View {
    let hold: TrainingLabelHold
    let model: TrainingLabelModel

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.l) {
            Picker("Kind", selection: binding(\.category)) {
                Text("Hand").tag("Hand")
                Text("Foot").tag("Foot")
            }
            .pickerStyle(.segmented)
            Menu {
                Button("No colour") { model.change(hold.id) { $0.color = nil } }
                ForEach(HoldPalette.all, id: \.key) { colour in
                    Button(colour.displayName) { model.change(hold.id) { $0.color = colour.key } }
                }
            } label: {
                HStack {
                    Circle().fill(HoldPalette.fill(hold.color, alpha: 1)).frame(width: 18, height: 18)
                    Text("Colour: \(HoldPalette.displayName(hold.color))").bwFont(.secondary).foregroundStyle(.bwText)
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down").foregroundStyle(.bwTextSecondary)
                }
            }
            if hold.shape == nil {
                VStack(alignment: .leading, spacing: BWSpace.xs) {
                    Text("Size").bwFont(.secondary).foregroundStyle(.bwText)
                    Slider(value: binding(\.radius), in: 0.004...0.08)
                }
            } else {
                Text("This hold has an outline; it moves with the hold. Reshape it on the web.")
                    .bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            Toggle("On the kickboard", isOn: binding(\.onKickboard)).bwFont(.secondary)
            HStack {
                if hold.detected {
                    Text(hold.volumeHint ? "Detected as a volume" : "Detected").bwFont(.small).foregroundStyle(.bwTextSecondary)
                }
                Spacer()
                Button("Delete hold", role: .destructive) { model.delete(hold.id) }
                    .buttonStyle(BWDangerButtonStyle(compact: true))
            }
        }
        .bwCard()
    }

    private func binding<Value>(_ key: WritableKeyPath<TrainingLabelHold, Value>) -> Binding<Value> {
        Binding(get: { hold[keyPath: key] }, set: { value in model.change(hold.id) { $0[keyPath: key] = value } })
    }
}
