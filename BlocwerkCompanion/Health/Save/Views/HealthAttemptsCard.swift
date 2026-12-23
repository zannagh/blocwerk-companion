import SwiftUI

/// After a session ended here, with "Save to Health" on: about how many attempts it had, for the energy estimate, and,
/// once, the climber's weight while Health has none. Leaving it unanswered keeps what was logged, and 70 kg.
struct HealthAttemptsCard: View {
    let ended: HealthEndedSession
    /// Called once the answer is kept.
    let done: () -> Void

    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @Environment(\.healthSaver) private var saver
    @State private var attempts = ""
    @State private var weight = ""
    @State private var asksWeight = false
    @State private var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text("Attempts for Apple Health")
                .bwFont(.overline)
                .foregroundStyle(.bwTextSecondary)
                .accessibilityAddTraits(.isHeader)
            Text("About how many attempts did you make? Count warm-ups and boulders you did not log. Blocwerk estimates the energy for your Move ring from it.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            BWInputField(title: "Attempts", text: $attempts)
                .keyboardType(.numberPad)
            if asksWeight {
                Text("Health has no body weight. Enter yours for a better estimate, or leave it empty to use \(HealthBodyWeight.label(HealthBodyWeight.fallback)). You can change it in the Health settings.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                BWInputField(title: "Weight in \(HealthBodyWeight.unit().symbol) (optional)", text: $weight)
                    .keyboardType(.decimalPad)
            }
            if let error {
                Text(error).bwFont(.small).foregroundStyle(.bwDangerText)
            }
            Button("Save") { save() }
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
        }
        .bwCard(padding: BWSpace.xxl)
        .onAppear {
            if attempts.isEmpty, let logged = ended.logged {
                attempts = String(logged)
            }
        }
        .task {
            if !HealthBodyWeight.wasAsked() {
                let fromHealth = await saver.bodyMassInHealth()
                asksWeight = fromHealth == nil
            }
        }
        .onDisappear {
            // Asked once: closed without a weight, 70 kg it is.
            if asksWeight {
                do {
                    try HealthBodyWeight.declined()
                } catch {
                    HealthSaver.log.error("Could not note that the weight was asked for: \(error.localizedDescription, privacy: .public)")
                }
            }
        }
    }

    private func save() {
        if asksWeight {
            do {
                try HealthBodyWeight.enter(HealthBodyWeight.parse(weight))
            } catch {
                self.error = "Could not keep the weight. Try again."
                return
            }
        }
        guard let service = APIHealthService.current(instances, auth),
              let count = Int(attempts.trimmingCharacters(in: .whitespaces)), count >= 0
        else {
            done()
            return
        }
        do {
            let asked = try saver.noteAttempts(count, of: ended, service)
            // The count is kept: the card answers now, not after a run that is still writing.
            done()
            Task {
                // Already saved: written again with the new estimate. Failing, the ask stays noted for the next run.
                do {
                    try await asked.value
                    NotificationCenter.default.post(name: .activityEdited, object: nil)
                } catch {
                    HealthSaver.log.error("Could not ask to write the workout again: \(error.localizedDescription, privacy: .public)")
                }
            }
        } catch {
            self.error = "Could not keep the attempts. Try again."
        }
    }
}
