import SwiftUI

/// The five tools. The active one tapped again opens its relatives.
struct HoldEditorToolBar: View {
    let session: HoldEditorSession

    @State private var showsRelatives = false

    var body: some View {
        HStack(spacing: BWSpace.xs) {
            ForEach(session.barTools, id: \.self) { tool in
                button(tool)
            }
        }
        .padding(.horizontal, BWSpace.m)
        .padding(.vertical, BWSpace.xs)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .background(.bwNavBg)
        .disabled(session.isToolBusy)
        .sheet(isPresented: $showsRelatives) {
            HoldEditorRelativesSheet(session: session)
        }
    }

    private func button(_ tool: HoldEditorTool) -> some View {
        let isOn = tool == session.tool
        let hasRelatives = session.hasRelatives(tool)
        return Button {
            if !isOn {
                session.choose(tool)
            } else if hasRelatives {
                showsRelatives = true
            }
        } label: {
            VStack(spacing: BWSpace.xxs) {
                Image(systemName: tool.symbol).font(.system(size: 20, weight: .semibold)).accessibilityHidden(true)
                Text(tool.title).bwFont(.caption).lineLimit(1).minimumScaleFactor(0.7)
                    // The corner's mark has its place beside the word, not on it.
                    .padding(.horizontal, hasRelatives ? 13 : 0)
            }
            .foregroundStyle(isOn ? Color.bwOnAccent : .bwText)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(isOn ? Color.bwAccentFill : .clear, in: .rect(cornerRadius: BWRadius.md))
            .overlay(alignment: .bottomTrailing) {
                if hasRelatives {
                    RelativesMark().fill(isOn ? Color.bwOnAccent : .bwText).frame(width: 6, height: 6).padding(4)
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityHint(isOn && hasRelatives ? "Shows more tools like this one" : "")
    }
}
