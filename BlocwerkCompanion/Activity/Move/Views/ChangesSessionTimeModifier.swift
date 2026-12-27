import SwiftUI

extension EnvironmentValues {
    /// Opens "Change day or length" for a session added afterwards; nil where the instance cannot do it.
    @Entry var changeSessionTime: ((SessionTimeTarget) -> Void)?
}

/// What a page with a session added afterwards adds so it can change its day or length: the sheet, then the pill, with
/// "Undo" only when the instance says it puts everything back. `reload` reads the page's own data again after a move or
/// an Undo.
struct ChangesSessionTimeModifier: ViewModifier {
    /// What the pill says, and the answer that Undo takes back; nil once Undo was used or when it cannot.
    private struct Notice: Equatable {
        let message: String
        let undo: SessionTimeMove?
        let id: UUID
    }

    let reload: () async -> Void

    @State private var target: SessionTimeTarget?
    @State private var notice: Notice?

    @Environment(InstanceStore.self) private var instances
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var service: (any ActivityService)? {
        SessionServices.service(for: instances)
    }

    func body(content: Content) -> some View {
        content
            .environment(\.changeSessionTime, opens)
            .sheet(item: $target) { target in
                if let service {
                    ChangeSessionTimeSheet(
                        model: ChangeSessionTimeModel(target: target, service: service),
                        moved: { moved($0, id: target.id) },
                        unreadable: { unreadable(id: target.id) }, cancelled: { self.target = nil })
                }
            }
            .overlay(alignment: .bottom) {
                if let notice {
                    ClimbMovedToast(
                        message: notice.message,
                        undo: notice.undo.map { move in { Task { await undo(move, id: notice.id) } } },
                        close: { self.notice = nil })
                    .transition(reduceMotion ? .opacity : .opacity.combined(with: .offset(y: 6)))
                }
            }
            .animation(.timingCurve(0.2, 0, 0, 1, duration: 0.24), value: notice)
            .task(id: notice) {
                guard let shown = notice else {
                    return
                }
                AccessibilityNotification.Announcement(shown.message).post()
                try? await Task.sleep(for: .seconds(MovesClimbsModifier.pillSeconds))
                if !Task.isCancelled {
                    notice = nil
                }
            }
    }

    /// Nil hides the button: no instance, or one that answered that it has no such route.
    private var opens: ((SessionTimeTarget) -> Void)? {
        guard let service, !SessionTimeSupport.shared.isOlder(service) else {
            return nil
        }
        return { target = $0 }
    }

    private func moved(_ move: SessionTimeMove, id: UUID) {
        target = nil
        notice = Notice(message: move.message, undo: move.undoOffer, id: id)
        Task { await changed() }
    }

    /// The PUT was answered but the answer cannot be read: treat it as moved, without Undo, and read the page again.
    private func unreadable(id: UUID) {
        target = nil
        notice = Notice(message: "Moved. Reload to see the new times.", undo: nil, id: id)
        Task { await changed() }
    }

    private func undo(_ move: SessionTimeMove, id: UUID) async {
        guard let service else {
            return
        }
        notice = nil
        let said = await ChangeSessionTimeModel.moveBack(move, of: id, using: service)
        notice = Notice(message: said.text, undo: nil, id: id)
        await changed()
    }

    private func changed() async {
        await reload()
        NotificationCenter.default.post(name: .climbingSessionChanged, object: nil)
    }
}

extension View {
    func changesSessionTime(reload: @escaping () async -> Void) -> some View {
        modifier(ChangesSessionTimeModifier(reload: reload))
    }
}
