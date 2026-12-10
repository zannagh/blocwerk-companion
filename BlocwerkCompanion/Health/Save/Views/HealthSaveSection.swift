import SwiftUI

/// The "Save to Health" switch, and removing what was saved.
struct HealthSaveSection: View {
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @Environment(\.healthSaver) private var saver
    @State private var status = HealthSaveStatus.off
    @State private var isWorking = false
    @State private var confirmsRemoval = false
    @State private var message: String?
    @State private var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Toggle("Save to Health", isOn: Binding(
                get: { status.isOn },
                set: { on in Task { await toggle(on) } }))
                .tint(.bwAccent)
            Text("Climbing sessions you end on this device are saved as indoor workouts with their start, end and effort, but only when no climbing workout of your Watch or another app shares any time with them; one that appears later replaces Blocwerk's. To check that, Blocwerk reads the workouts on this device; nothing about them leaves it. Starts with today's sessions.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            hint
            if status.isOn {
                HealthSaveLastRun()
            }
            Button("Remove Blocwerk workouts from Health") { confirmsRemoval = true }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
            if let message {
                Text(message).bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            if let error {
                Text(error).bwFont(.small).foregroundStyle(.bwDangerText)
            }
        }
        .disabled(isWorking)
        .task(id: service?.partition) { await refresh() }
        .onReceive(NotificationCenter.default.publisher(for: .healthSaveChanged)) { _ in Task { await refresh() } }
        .confirmationDialog("Remove Blocwerk workouts?", isPresented: $confirmsRemoval, titleVisibility: .visible) {
            Button("Remove from Health", role: .destructive) { Task { await removeAll() } }
        } message: {
            Text("Every workout Blocwerk saved to Health is deleted there, for all your instances, and not saved again. Your Blocwerk history stays.")
        }
    }

    @ViewBuilder private var hint: some View {
        switch status {
        case .notAllowed:
            caption("Health does not let Blocwerk save workouts. Allow it in Health > Sharing > Apps > Blocwerk.")
        case .seesNoOthers:
            BWNotice(text: HealthSaveBlockedNotice.text, kind: .danger)
            Button("I record no other workouts") { Task { await confirmNoOthers() } }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
        case .unavailable, .off, .on:
            EmptyView()
        }
    }

    private func caption(_ text: String) -> some View {
        Text(text).bwFont(.caption).foregroundStyle(.bwTextSecondary)
    }

    private var service: (any HealthService)? {
        APIHealthService.current(instances, auth)
    }

    private func refresh() async {
        guard let service else {
            status = .unavailable
            return
        }
        status = (try? await saver.status(service)) ?? .unavailable
    }

    private func toggle(_ on: Bool) async {
        await change(on ? "switch on saving to Health" : "switch off saving to Health") { service in
            if on {
                try await saver.switchOn(service)
            } else {
                try await saver.switchOff(service)
            }
        }
        if on {
            HealthKitWorkoutObserver.shared.startIfAllowed()
            NotificationCenter.default.post(name: .activityEdited, object: nil)
        }
    }

    private func confirmNoOthers() async {
        await change("save to Health") { try await saver.confirmNoOtherWorkouts($0) }
        NotificationCenter.default.post(name: .activityEdited, object: nil)
    }

    private func removeAll() async {
        await change("remove the workouts") { service in
            let count = try await saver.removeAll(service)
            message = count == 1 ? "1 workout removed." : "\(count) workouts removed."
        }
    }

    private func change(_ doing: String, _ work: (any HealthService) async throws -> Void) async {
        guard let service, !isWorking else {
            return
        }
        isWorking = true
        error = nil
        message = nil
        defer { isWorking = false }
        do {
            try await work(service)
        } catch {
            self.error = "Could not \(doing). Try again."
        }
        await refresh()
    }
}
