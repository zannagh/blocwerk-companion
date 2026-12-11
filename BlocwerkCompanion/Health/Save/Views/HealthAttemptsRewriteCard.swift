import SwiftUI

/// On a saved session's page: its attempts for the energy estimate, and writing its workout to Health again with them.
/// Shown only while "Save to Health" keeps the session's workout and may write energy.
struct HealthAttemptsRewriteCard: View {
    let activity: UUID
    /// The attempts logged in the session.
    let logged: Int

    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @Environment(\.healthSaver) private var saver
    @State private var isOffered = false
    @State private var attempts = ""
    @State private var note: String?
    @State private var isSaving = false

    var body: some View {
        VStack(alignment: .leading) {
            if isOffered {
                card
            }
        }
        .task(id: activity) { refresh() }
        .onReceive(NotificationCenter.default.publisher(for: .healthSaveChanged)) { _ in
            note = nil
            refresh()
        }
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text("Attempts for Apple Health")
                .bwFont(.overline)
                .foregroundStyle(.bwTextSecondary)
                .accessibilityAddTraits(.isHeader)
            Text("About how many attempts did you make? Count warm-ups and boulders you did not log. The workout in Health is written again with the energy estimated from it.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            BWInputField(title: "Attempts", text: $attempts)
                .keyboardType(.numberPad)
            if let note {
                Text(note).bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            Button("Write to Health again") { rewrite() }
                .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                .disabled(count == nil || isSaving)
        }
        .bwCard(padding: BWSpace.xxl)
    }

    private var count: Int? {
        Int(attempts.trimmingCharacters(in: .whitespaces)).flatMap { $0 >= 0 ? $0 : nil }
    }

    private func refresh() {
        guard let service = APIHealthService.current(instances, auth) else {
            isOffered = false
            return
        }
        isOffered = saver.offersAttempts(of: activity, service)
        if attempts.isEmpty {
            attempts = String(max(logged, saver.counted(activity, service) ?? 0))
        }
    }

    private func rewrite() {
        guard let count, let service = APIHealthService.current(instances, auth) else {
            return
        }
        isSaving = true
        Task {
            defer { isSaving = false }
            do {
                try await saver.rewrite(activity, attempts: count, service)
                note = "Writing it to Health again."
                // Runs "Save to Health" now.
                NotificationCenter.default.post(name: .activityEdited, object: nil)
            } catch {
                note = "Could not keep the attempts. Try again."
            }
        }
    }
}
