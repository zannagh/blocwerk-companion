import SwiftUI

/// Presents the report sheet and the block question for the menus below it (`\.moderation`). Put it on each screen
/// that shows other people's content, and again inside a full-screen cover, which cannot present from its parent.
struct ModerationPresenter: ViewModifier {
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @Environment(ModerationStore.self) private var store
    @State private var reporting: ReportTarget?
    @State private var blocking: ReportAuthor?
    @State private var notice: String?

    func body(content: Content) -> some View {
        content
            .sheet(item: $reporting) { target in
                ReportSheet(model: ReportModel(target: target))
            }
            .confirmationDialog(
                blocking.map { "Block \($0.name)?" } ?? "", isPresented: isAsking, titleVisibility: .visible, presenting: blocking
            ) { person in
                Button("Block", role: .destructive) { Task { await block(person) } }
            } message: { _ in
                Text(BlockText.consequence)
            }
            .bwToast($notice)
            // Last, so the sheet and the question see the actions too.
            .environment(\.moderation, actions)
    }

    private var isAsking: Binding<Bool> {
        Binding(get: { blocking != nil }, set: { if !$0 { blocking = nil } })
    }

    /// None until the reader is known: their own content must never offer Report or Block.
    private var actions: ModerationActions? {
        guard let reader = ModerationAccounts.reader(auth: auth, instance: instances.client?.baseURL),
              ModerationServices.current(instances: instances) != nil
        else {
            return nil
        }
        return ModerationActions(
            readerId: reader, report: { reporting = $0 }, block: { blocking = $0 },
            unblock: { person in Task { await unblock(person) } })
    }

    private func block(_ person: ReportAuthor) async {
        guard let service = ModerationServices.current(instances: instances) else {
            return
        }
        do {
            try await store.block(person, with: service)
            notice = "You blocked \(person.name)."
        } catch {
            notice = ModerationServices.message(for: error, doing: "block \(person.name)")
        }
    }

    private func unblock(_ person: ReportAuthor) async {
        guard let service = ModerationServices.current(instances: instances) else {
            return
        }
        do {
            try await store.unblock(person.id, with: service)
            notice = "You unblocked \(person.name)."
        } catch {
            notice = ModerationServices.message(for: error, doing: "unblock \(person.name)")
        }
    }
}

extension View {
    /// The report sheet and block question for the moderation menus on this screen.
    func moderationPresenter() -> some View {
        modifier(ModerationPresenter())
    }
}
