import SwiftUI

/// A tool link as the web draws it: icon, name, and an arrow out for web-only tools.
struct ToolRow: View {
    let tool: AppTool

    var body: some View {
        HStack(spacing: BWSpace.xl) {
            Image(systemName: tool.symbol)
                .frame(width: 24)
                .foregroundStyle(.bwAccent)
            Text(tool.title)
                .bwFont(.body)
                .foregroundStyle(.bwText)
                .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            Image(systemName: isNative ? "chevron.right" : "arrow.up.right")
                .foregroundStyle(.bwTextSecondary)
                .accessibilityHidden(true)
        }
        .frame(minHeight: 36)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityHint(isNative ? "" : "Opens on the web")
    }

    private var isNative: Bool {
        if case .native = tool.destination { true } else { false }
    }
}
