import SwiftUI

/// "Answer in groups": the web look-over's group actions, each asked before it is done and acting only on the findings
/// it counted. Each finding on its own is answered on the web's look-over page.
struct LookOverGroupsPage: View {
    let wallId: UUID

    @Environment(InstanceStore.self) private var instances
    @Environment(\.openURL) private var openURL
    @Environment(\.dismiss) private var dismiss
    @State private var model: LookOverGroupsModel
    @State private var asking: LookOverGroupAction?

    init(wallId: UUID) {
        self.wallId = wallId
        _model = State(initialValue: LookOverGroupsModel(wallId: wallId))
    }

    var body: some View {
        NavigationStack {
            BWPage {
                BWPageTitle("Answer in groups")
                if let notice = model.notice {
                    BWNotice(text: notice, kind: .info)
                }
                if let failure = model.failure {
                    BWNotice(text: failure, kind: .danger)
                }
                if model.findings == nil, model.failure == nil {
                    BWLoadingText()
                } else if model.findings != nil {
                    groups
                }
            }
            .disabled(model.isBusy)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
            }
        }
        .accessibilityAction(.escape) { dismiss() }
        .task { await model.load(client) }
        .confirmationDialog(asking?.label ?? "", isPresented: Binding(get: { asking != nil }, set: { if !$0 { asking = nil } }), titleVisibility: .visible) {
            if let action = asking {
                Button(action.label, role: action.isDestructive ? .destructive : nil) {
                    Task { await model.run(action, client: client) }
                }
            }
        } message: {
            Text(asking?.question ?? "")
        }
    }

    @ViewBuilder
    private var groups: some View {
        let actions = model.actions
        if actions.isEmpty {
            Text("No group of findings to answer together. \(LookOverCopy.plural(model.openCount, "finding")) open.")
                .bwFont(.body).foregroundStyle(.bwTextSecondary)
        }
        ForEach(sections(actions), id: \.self) { section in
            BWCard(title: section) {
                ForEach(actions.filter { $0.section == section }) { action in
                    Button(action.label) { asking = action }
                        .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                }
            }
        }
        if let url = instances.pageURL("/walls/\(WallPaths.id(wallId))/look-over") {
            Button("Answer one by one on the web") { openURL(url) }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
        }
    }

    private func sections(_ actions: [LookOverGroupAction]) -> [String] {
        actions.reduce(into: [String]()) { sections, action in
            if !sections.contains(action.section) {
                sections.append(action.section)
            }
        }
    }

    private var client: APIClient? {
        #if DEBUG
        if DebugLaunch.usesWallFixtures {
            return FixtureLookOverProtocol.client()
        }
        #endif
        return instances.client
    }
}
