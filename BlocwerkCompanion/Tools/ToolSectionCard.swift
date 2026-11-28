import SwiftUI

struct ToolSectionCard: View {
    let section: ToolSection

    @Environment(InstanceStore.self) private var instances
    @Environment(\.openURL) private var openURL

    var body: some View {
        BWCard(title: section.title) {
            if section.tools.isEmpty {
                Text("Coming soon")
                    .bwFont(.secondary)
                    .foregroundStyle(.bwTextSecondary)
            }
            ForEach(section.tools, id: \.self) { tool in
                row(for: tool)
            }
        }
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
