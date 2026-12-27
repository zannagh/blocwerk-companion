import SwiftUI

extension AppTab {
    /// The page registry. A page that is not native yet shows the web placeholder; making one
    /// native is a one-line change here plus the view.
    @ViewBuilder
    var screen: some View {
        switch self {
        case .session: SessionTab()
        case .logging: LoggingTab()
        case .walls: WallsTab()
        case .activity: ActivityTab()
        case .tools: ToolsView()
        case .profile: ProfileView()
        }
    }
}
