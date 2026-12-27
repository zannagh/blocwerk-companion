import SwiftUI

extension EnvironmentValues {
    /// Opens "When was this send?" for one of the reader's climbs; nil where the instance cannot move climbs.
    @Entry var changeClimbDay: ((ClimbMoveTarget) -> Void)?
}

/// What a page that lists the reader's own climbs adds so each can change its day: the sheet, then the pill with Undo.
/// `reload` reads the page's list again after a move, an Undo, or a climb that was gone.
struct MovesClimbsModifier: ViewModifier {
    /// What the pill says, and the move that Undo takes back; nil once Undo was used.
    private struct Notice: Equatable {
        let message: String
        let undo: ClimbMove?
        let target: ClimbMoveTarget
    }

    static let pillSeconds = 8.0

    let reload: () async -> Void

    @State private var target: ClimbMoveTarget?
    @State private var notice: Notice?

    @Environment(InstanceStore.self) private var instances
    @Environment(TabBarState.self) private var bar: TabBarState?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var service: (any ActivityService)? {
        SessionServices.service(for: instances)
    }

    func body(content: Content) -> some View {
        content
            .environment(\.changeClimbDay, opens)
            .sheet(item: $target) { target in
                if let service {
                    MoveClimbSheet(
                        model: MoveClimbModel(target: target, service: service, zone: bar?.dayZone ?? .current),
                        moved: { moved($0, of: target) }, cancelled: { self.target = nil },
                        gone: { Task { await changed() } })
                }
            }
            .overlay(alignment: .bottom) {
                if let notice {
                    ClimbMovedToast(
                        message: notice.message,
                        undo: notice.undo.map { move in { Task { await undo(move, of: notice.target) } } },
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
                try? await Task.sleep(for: .seconds(Self.pillSeconds))
                if !Task.isCancelled {
                    notice = nil
                }
            }
    }

    /// Nil hides "Change": no instance, or one that answered that it has no such routes.
    private var opens: ((ClimbMoveTarget) -> Void)? {
        guard let service, !ClimbMoveSupport.shared.isOlder(service) else {
            return nil
        }
        return { target = $0 }
    }

    private func moved(_ move: ClimbMove, of climb: ClimbMoveTarget) {
        target = nil
        notice = Notice(message: move.message, undo: move, target: climb)
        Task { await changed() }
    }

    private func undo(_ move: ClimbMove, of climb: ClimbMoveTarget) async {
        guard let service else {
            return
        }
        notice = nil
        let said = await MoveClimbModel.moveBack(move, of: climb, using: service)
        notice = Notice(message: said, undo: nil, target: climb)
        await changed()
    }

    private func changed() async {
        await reload()
        NotificationCenter.default.post(name: .climbingSessionChanged, object: nil)
    }
}

extension View {
    func movesClimbs(reload: @escaping () async -> Void) -> some View {
        modifier(MovesClimbsModifier(reload: reload))
    }
}
