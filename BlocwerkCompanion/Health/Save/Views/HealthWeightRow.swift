import SwiftUI

/// In the settings: the body weight behind the energy estimate, used while Health has none.
struct HealthWeightRow: View {
    @Environment(\.healthSaver) private var saver
    @State private var weight = HealthBodyWeight.entered().map { $0.formatted(.number.precision(.fractionLength(0...1))) } ?? ""
    @State private var fromHealth: Double?

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text("Body weight for the energy estimate")
                .bwFont(.small)
                .foregroundStyle(.bwTextHeading)
            BWInputField(title: "Weight in kg", text: $weight)
                .keyboardType(.decimalPad)
                .onChange(of: weight) { keep() }
            Text(caption)
                .bwFont(.caption)
                .foregroundStyle(.bwTextSecondary)
        }
        .task { fromHealth = await saver.bodyMassInHealth() }
    }

    private var caption: String {
        let rule = "Each saved workout gets an estimate of its active energy, from your attempts and the session's length."
        guard let fromHealth else {
            return "\(rule) Health has no body weight, so this one is used, or 70 kg when it is empty."
        }
        return "\(rule) Health's newest weight, \(fromHealth.formatted(.number.precision(.fractionLength(0...1)))) kg, is used before this one."
    }

    /// Kept as it is typed; empty or out of range, 70 kg is used.
    private func keep() {
        HealthBodyWeight.enter(HealthBodyWeight.parse(weight))
    }
}
