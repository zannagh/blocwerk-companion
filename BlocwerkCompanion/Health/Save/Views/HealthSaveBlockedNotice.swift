import SwiftUI

/// After a session and in the settings: nothing new is saved while Health shows no other workouts, and how to change it.
struct HealthSaveBlockedNotice: View {
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @Environment(\.healthSaver) private var saver
    @State private var isBlocked = false

    var body: some View {
        VStack(alignment: .leading) {
            if isBlocked {
                BWNotice(text: Self.text, kind: .danger)
            }
        }
        .task { await refresh() }
        .onReceive(NotificationCenter.default.publisher(for: .healthSaveChanged)) { _ in Task { await refresh() } }
    }

    static let text = "Not saved to Health: \(HealthMessage.cantSeeOthers)"

    private func refresh() async {
        guard let service = APIHealthService.current(instances, auth) else {
            isBlocked = false
            return
        }
        isBlocked = (try? await saver.status(service)) == .seesNoOthers
    }
}
