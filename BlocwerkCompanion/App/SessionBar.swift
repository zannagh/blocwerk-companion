import SwiftUI

/// The live session on the Session item: which wall it is on, End session, and a way to Activity, so a session can be
/// ended without leaving the wall.
struct SessionBar: View {
    let session: ClimbingSession
    let isEnding: Bool
    let error: String?
    let showActivity: () -> Void
    let end: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.l) {
            HStack(spacing: BWSpace.m) {
                Image(systemName: "circle.fill").font(.system(size: 10)).foregroundStyle(.bwAccent)
                Text(session.wallName.map { "Session on \($0)" } ?? "Session live")
                    .bwFont(.body)
                    .foregroundStyle(.bwTextHeading)
            }
            HStack(spacing: BWSpace.l) {
                Button("Activity", action: showActivity)
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
                Button("End session", action: end)
                    .buttonStyle(BWDangerButtonStyle(compact: true))
                    .disabled(isEnding)
            }
            if let error {
                Text(error).bwFont(.small).foregroundStyle(.bwDangerText)
            }
        }
        .padding(.horizontal, BWSpace.xxl)
        .padding(.vertical, BWSpace.xl)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.bwBgSurface)
        .overlay(alignment: .top) { Rectangle().fill(.bwBorderLight).frame(height: 1) }
        .accessibilityElement(children: .contain)
    }
}
