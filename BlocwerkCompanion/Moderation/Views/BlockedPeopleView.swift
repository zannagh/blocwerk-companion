import SwiftUI

/// Settings › Blocked people: whom the reader blocked, newest first, each with Unblock. The list is read again when
/// the page opens; offline it shows the one stored on this iPhone.
struct BlockedPeopleView: View {
    @Environment(InstanceStore.self) private var instances
    @Environment(ModerationStore.self) private var moderation
    @State private var working: UUID?
    @State private var notice: String?

    var body: some View {
        BWPage {
            BWBackTitle(title: "Blocked people")
            Text(BlockText.consequence)
                .bwFont(.secondary)
                .foregroundStyle(.bwTextSecondary)
            if let failure = moderation.refreshFailure {
                BWNotice(text: failure, kind: .info)
            }
            if moderation.blocked.isEmpty {
                BWEmptyState(title: "Nobody blocked", message: "Block someone from the ⋯ menu on their comment, beta video or profile.")
            } else {
                VStack(spacing: BWSpace.m) {
                    ForEach(moderation.blocked) { person in
                        BlockedPersonRow(person: person, isWorking: working == person.userId) {
                            Task { await unblock(person) }
                        }
                    }
                }
            }
        }
        .bwTopBar()
        .bwToast($notice)
        .task { await moderation.refresh(from: service) }
        .refreshable { await moderation.refresh(from: service) }
    }

    private var service: (any ModerationService)? {
        ModerationServices.current(instances: instances)
    }

    private func unblock(_ person: BlockedPerson) async {
        guard let service, working == nil else {
            return
        }
        working = person.userId
        defer { working = nil }
        do {
            try await moderation.unblock(person.userId, with: service)
            notice = "You unblocked \(person.name)."
        } catch {
            notice = ModerationServices.message(for: error, doing: "unblock \(person.name)")
        }
    }
}
