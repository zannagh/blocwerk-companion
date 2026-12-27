import SwiftUI

/// "Tick climbs" on an activity that has a length and nothing ticked. It is the button only, and no view at all while it is
/// hidden, so it takes no space; its sheet is `TickClimbsSheet`, hung on the page.
struct TickClimbsSection: View {
    let detail: ActivityDetail
    @Binding var presented: Bool

    @Environment(\.activityService) private var service
    @Environment(TabBarState.self) private var bar: TabBarState?

    var body: some View {
        if detail.canTickClimbs(whileLogging: bar?.logging.session), service != nil {
            Button("Tick climbs") { presented = true }
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
        }
    }
}
