import SwiftUI

/// Keeps the climbs that are not in the map's read yet on its dots, and reads the map again once one has been applied.
struct GymMapWaitingClimbs: ViewModifier {
    let map: GymMapModel
    let queue: MarkQueue?

    @Environment(WallLiveCenter.self) private var live

    func body(content: Content) -> some View {
        content
            .onChange(of: queue?.climbs(since: map.readAt, onPastDay: map.day != nil) ?? [:], initial: true) { _, climbs in
                map.waiting = climbs
            }
            .onChange(of: map.sections.reduce(0) { $0 + live.revision(of: $1.id) }) { Task { await map.refresh() } }
    }
}
