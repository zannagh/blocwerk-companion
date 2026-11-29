import SwiftUI

struct ToolSectionCard: View {
    let section: ToolSection

    @Environment(InstanceStore.self) private var instances
    @Environment(\.openURL) private var openURL

    var body: some View {
        BWCard(title: section.tools.isEmpty ? "\(section.title) · coming soon" : section.title) {
            ForEach(section.tools, id: \.self) { tool in
                row(for: tool)
            }
        }
        .opacity(section.tools.isEmpty ? 0.6 : 1)
    }

    @ViewBuilder
    private func row(for tool: AppTool) -> some View {
        switch tool.destination {
        case .native:
            NavigationLink(value: tool) { ToolRow(tool: tool) }
        case .web(let path):
            Button {
                if let url = instances.pageURL(path) {
                    openURL(url)
                }
            } label: {
                ToolRow(tool: tool)
            }
        }
    }
}
