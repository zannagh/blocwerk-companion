import SwiftUI

/// Profile, App tab: the Apple Health switches. Nothing shows without Health or on an instance without the routes.
struct HealthSettingsCard: View {
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @Environment(\.healthSync) private var sync
    @Environment(\.healthSaver) private var saver
    @State private var status = HealthStatus.unavailable
    @State private var timed: String?
    /// Since when the ratings from Health count in the effort statistics, if they do.
    @State private var countsSince: Date?
    @State private var isWorking = false
    @State private var confirmsOff = false
    @State private var error: String?

    var body: some View {
        Group {
            if status != .unavailable {
                card
            } else {
                // An empty group never appears, so its task would never run.
                Color.clear.frame(height: 0)
            }
        }
        .task(id: service?.partition) { await refresh() }
        .onReceive(NotificationCenter.default.publisher(for: .healthTimesChanged)) { _ in
            Task { await refresh() }
        }
        .confirmationDialog("Switch off Apple Health?", isPresented: $confirmsOff, titleVisibility: .visible) {
            Button("Switch off and delete", role: .destructive) { Task { await switchOff() } }
        } message: {
            Text("The workout times and ratings taken from Apple Health are deleted from your instance. Health itself is not changed.")
        }
    }

    private var card: some View {
        BWCard(title: "Apple Health") {
            Toggle("Use workouts from Health", isOn: Binding(
                get: { status == .on },
                set: { on in
                    if on {
                        Task { await switchOn() }
                    } else {
                        confirmsOff = true
                    }
                }))
                .tint(.bwAccent)
                .disabled(isWorking)
            Text("A climbing workout from your Apple Watch sets the length of the matching activity; you can undo it there. For this, Blocwerk reads climbing workouts and their effort on this device and sends your instance only their start, end and effort.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            if let note = HealthMessage.note(status) {
                Text(note).bwFont(.small).foregroundStyle(.bwTextHeading)
                // Deletes without switching on first, which would send workouts again.
                Button("Delete from instance now") { confirmsOff = true }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    .disabled(isWorking)
            }
            if status == .on {
                if let timed {
                    Text(timed).bwFont(.small).foregroundStyle(.bwTextHeading)
                }
                if let countsSince {
                    Text("Its ratings count in your effort statistics since \(ActivityFormat.formatted(countsSince, "MMM d, yyyy")).")
                        .bwFont(.small)
                        .foregroundStyle(.bwTextHeading)
                    Button("Don't count its ratings") { Task { await stopCounting() } }
                        .buttonStyle(BWSecondaryButtonStyle(compact: true))
                        .disabled(isWorking)
                }
                Text("End your session in Blocwerk and open the app after your Watch has synced. No workouts found? Check Health > Sharing > Apps > Blocwerk.")
                    .bwFont(.caption)
                    .foregroundStyle(.bwTextSecondary)
            }
            if let error {
                Text(error).bwFont(.small).foregroundStyle(.bwDangerText)
            }
            Divider()
            HealthSaveSection()
        }
    }

    private var service: (any HealthService)? {
        APIHealthService.current(instances, auth)
    }

    private func refresh() async {
        guard let service else {
            status = .unavailable
            return
        }
        if let found = try? await sync.status(service) {
            status = found
        } else {
            // Unreachable: still show the card while saving is on, so it can be switched off.
            status = saver.isOn(service) ? .off : .unavailable
        }
        let count = status == .on ? try? await sync.timedActivities(service) : nil
        timed = count.map { HealthMessage.timed($0.count, since: $0.since) }
        countsSince = status == .on ? (try? await service.optIn())?.ratingsCountSince : nil
    }

    /// The times stay; only the ratings stop counting in the effort statistics.
    private func stopCounting() async {
        await change("stop counting the ratings") { service in
            _ = try await service.setRatingsCount(false)
        }
    }

    private func switchOn() async {
        await change("switch on Apple Health") { service in
            try await sync.switchOn(service)
            if try await sync.run(service) > 0 {
                NotificationCenter.default.post(name: .healthTimesChanged, object: nil)
            }
        }
    }

    private func switchOff() async {
        await change("switch off Apple Health") { service in
            try await sync.switchOff(service)
            NotificationCenter.default.post(name: .healthTimesChanged, object: nil)
        }
    }

    private func change(_ doing: String, _ work: (any HealthService) async throws -> Void) async {
        guard let service, !isWorking else {
            return
        }
        isWorking = true
        error = nil
        defer { isWorking = false }
        do {
            try await work(service)
        } catch {
            self.error = ActivityError.message(for: error, doing: doing)
        }
        await refresh()
    }
}
