import SwiftUI

/// The Tools tab: the web's Tools and Guides pages, with the native tools opening in the app.
struct ToolsView: View {
    @State private var path: [AppTool] = DebugLaunch.tool.map { [$0] } ?? []
    @Environment(TabResets.self) private var resets

    var body: some View {
        NavigationStack(path: $path) {
            BWPage {
                BWPageTitle("Tools")
                ForEach(ToolSection.tools) { ToolSectionCard(section: $0) }
                BWPageTitle("Guides")
                ForEach(ToolSection.guides) { ToolSectionCard(section: $0) }
            }
            .bwTopBar()
            .toolbarVisibility(.hidden, for: .navigationBar)
            .systemSwipeBack()
            .navigationDestination(for: AppTool.self) { tool in
                destination(for: tool)
                    .toolbarVisibility(.hidden, for: .navigationBar)
                    .systemSwipeBack()
            }
        }
        .onChange(of: resets.count(.tools)) { path = [] }
    }

    /// Native tools only; web tools never get pushed.
    @ViewBuilder
    private func destination(for tool: AppTool) -> some View {
        switch tool {
        case .wallScan: WallScanView()
        case .volumeCalculator: VolumeCalculatorView()
        case .angleWedge: WedgeCalculatorView()
        case .imageStitcher: EmptyView()
        }
    }
}
