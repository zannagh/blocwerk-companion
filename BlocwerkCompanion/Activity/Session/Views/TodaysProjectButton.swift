import SwiftUI

/// "Today's project" on a boulder's page, while a session is live on its wall; tapping the set one clears it.
struct TodaysProjectButton: View {
    let wallId: UUID
    let boulder: BouldersDocumentBoulder

    @Environment(InstanceStore.self) private var instances
    @Environment(TabBarState.self) private var bar: TabBarState?

    var body: some View {
        if let bar, let session = bar.session, Self.isOffered(for: boulder, on: wallId, in: session) {
            let isOn = session.project.project?.boulderId == boulder.id
            VStack(alignment: .leading, spacing: BWSpace.m) {
                Button {
                    Task { await bar.setProject(isOn ? nil : boulder.id, with: SessionServices.service(for: instances)) }
                } label: {
                    Text(isOn ? "Today's project ✓" : "Today's project")
                        .bwFont(.button)
                        .foregroundStyle(isOn ? Color.bwLabelSend : .bwTextHeading)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.md))
                        .overlay {
                            RoundedRectangle(cornerRadius: BWRadius.md).strokeBorder(isOn ? Color.bwLabelSend : .bwBorder)
                        }
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .disabled(bar.isSettingProject)
                .accessibilityLabel("Today's project")
                .accessibilityAddTraits(isOn ? .isSelected : [])
                if let notice = bar.sessionNotice {
                    BWNotice(text: notice, kind: .danger)
                }
            }
            .onAppear { bar.sessionNotice = nil }
        }
    }

    static func isOffered(for boulder: BouldersDocumentBoulder, on wallId: UUID, in session: ClimbingSession) -> Bool {
        session.wallId == wallId && session.project != .unsupported && !boulder.isDraft && !boulder.isArchived
    }
}
