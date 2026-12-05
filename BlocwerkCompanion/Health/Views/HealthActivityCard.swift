import SwiftUI

/// On an activity's page: "Length from Apple Health" with Undo, or the workouts that fit and can be picked.
struct HealthActivityCard: View {
    let detail: ActivityDetail
    let reload: () async -> Void

    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @Environment(\.healthSync) private var sync
    @State private var offer = HealthOffer.nothing
    @State private var isWorking = false
    @State private var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            switch offer {
            case .nothing:
                EmptyView()
            case .applied:
                title
                Text("Length from Apple Health").bwFont(.secondary).foregroundStyle(.bwTextHeading)
                Button("Undo") { Task { await act { try await sync.undo(detail.id, $0) } } }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
            case .choices(let spans):
                title
                ForEach(spans) { span in
                    choice(span)
                }
            case .noWorkout:
                title
                Text("No climbing workout found for this activity. A workout from an Apple Watch can take a while to reach Health on this device; also check the Health settings.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
            }
            if let error {
                Text(error).bwFont(.small).foregroundStyle(.bwDangerText)
            }
        }
        .disabled(isWorking)
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(HealthCardChrome(isShown: offer != .nothing || error != nil))
        .task(id: detail) { await refresh() }
    }

    private var title: some View {
        Text("Apple Health").bwFont(.overline).foregroundStyle(.bwTextSecondary).accessibilityAddTraits(.isHeader)
    }

    private func choice(_ span: WorkoutSpan) -> some View {
        HStack(spacing: BWSpace.m) {
            Text("Climbing workout \(span.start.formatted(date: .abbreviated, time: .shortened)) to \(span.end.formatted(date: .omitted, time: .shortened))")
                .bwFont(.small)
                .foregroundStyle(.bwTextHeading)
            Spacer(minLength: 0)
            Button("Use") { Task { await use(span) } }
                .buttonStyle(BWPrimaryButtonStyle(compact: true))
        }
    }

    private var service: (any HealthService)? {
        APIHealthService.current(instances, auth)
    }

    private func refresh() async {
        // Undo is there however old the activity is.
        if detail.timeSource == "Health" {
            offer = .applied
            return
        }
        guard let service else {
            offer = .nothing
            return
        }
        offer = (try? await sync.offer(for: detail.id, service)) ?? .nothing
    }

    private func use(_ span: WorkoutSpan) async {
        var refusal: String?
        await act { service in
            if case .refused(let reason) = try await sync.use(span, for: detail.id, service) {
                refusal = HealthMessage.refusal(reason)
            }
        }
        error = refusal ?? error
    }

    private func act(_ work: (any HealthService) async throws -> Void) async {
        guard let service, !isWorking else {
            return
        }
        isWorking = true
        error = nil
        defer { isWorking = false }
        do {
            try await work(service)
        } catch {
            self.error = ActivityError.message(for: error, doing: "change the workout times")
        }
        await reload()
        await refresh()
    }
}
