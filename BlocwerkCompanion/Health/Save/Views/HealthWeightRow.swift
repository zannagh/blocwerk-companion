import SwiftUI

/// In the settings: the body weight behind the energy estimate, used while Health has none.
struct HealthWeightRow: View {
    @Environment(\.healthSaver) private var saver
    @State private var weight = HealthBodyWeight.entered().map { HealthBodyWeight.number($0) } ?? ""
    @State private var fromHealth: Double?
    @State private var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text("Body weight for the energy estimate")
                .bwFont(.small)
                .foregroundStyle(.bwTextHeading)
            BWInputField(title: "Weight in \(HealthBodyWeight.unit().symbol)", text: $weight)
                .keyboardType(.decimalPad)
                .onChange(of: weight) { keep() }
            if let error {
                Text(error).bwFont(.small).foregroundStyle(.bwDangerText)
            }
            Text(caption)
                .bwFont(.caption)
                .foregroundStyle(.bwTextSecondary)
        }
        .task { fromHealth = await saver.bodyMassInHealth() }
    }

    private var caption: String {
        let rule = "Each saved workout gets an estimate of its active energy, from your attempts and the session's length."
        guard let fromHealth else {
            return "\(rule) Health has no body weight, so this one is used, or \(fallback) when it is empty."
        }
        return "\(rule) Health's newest weight, \(HealthBodyWeight.label(fromHealth)), is used before this one."
    }

    private var fallback: String {
        HealthBodyWeight.label(HealthBodyWeight.fallback)
    }

    /// Kept as it is typed; empty or out of range, 70 kg is used.
    private func keep() {
        do {
            try HealthBodyWeight.enter(HealthBodyWeight.parse(weight))
            error = nil
        } catch {
            self.error = "Could not keep the weight. The one entered before is still used."
        }
    }
}
