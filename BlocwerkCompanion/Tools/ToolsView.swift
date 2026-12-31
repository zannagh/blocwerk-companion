import SwiftUI

/// The Tools tab: the web's Tools and Guides pages, with the native tools opening in the app.
struct ToolsView: View {
    @State private var path: [AppTool] = DebugLaunch.tool.map { [$0] } ?? []
    @State private var seesTraining = false
    @Environment(TabResets.self) private var resets
    @Environment(InstanceStore.self) private var instances

    var body: some View {
        NavigationStack(path: $path) {
            BWPage {
                BWPageTitle("Tools")
                ForEach(ToolSection.tools(scansHolds: signedInInstance != nil && HoldScanView.canCapture)) { ToolSectionCard(section: $0) }
                BWPageTitle("Guides")
                // Only for an account that sees Wall Training, as on the web.
                if seesTraining {
                    WallTrainingCard()
                }
                ForEach(ToolSection.guides) { ToolSectionCard(section: $0) }
            }
            .task(id: signedInInstance) { await WallTrainingCard.read(training, on: signedInInstance, into: $seesTraining) }
            .bwTopBar()
            .toolbarVisibility(.hidden, for: .navigationBar)
            .systemSwipeBack()
            .navigationDestination(for: AppTool.self) { tool in
                destination(for: tool)
                    .toolbarVisibility(.hidden, for: .navigationBar)
                    .systemSwipeBack()
            }
        }
        .onChange(of: resets.count(.tools)) { ToolsLeaveGuard.run { path = [] } }
    }

    private var signedInInstance: URL? {
        Self.instanceToAsk(
            isSignedIn: instances.auth.state.isSignedIn, keyReadFor: instances.auth.keyReadFor, active: instances.active)
    }

    /// The active instance, once the key held is its own: during a switch the old key is still there.
    static func instanceToAsk(isSignedIn: Bool, keyReadFor: URL?, active: URL?) -> URL? {
        isSignedIn && keyReadFor == active ? active : nil
    }

    private var training: (any WallTrainingService)? {
        DebugLaunch.trainingSample ? FixtureWallTrainingService() : instances.client.map(HTTPWallTrainingService.init)
    }

    /// Native tools only; web tools never get pushed.
    @ViewBuilder
    private func destination(for tool: AppTool) -> some View {
        switch tool {
        case .wallScan: WallScanView()
        case .holdScan: HoldScanView()
        case .volumeCalculator: VolumeCalculatorView()
        case .angleWedge: WedgeCalculatorView()
        case .wallTraining:
            // A page opened before the key is read would keep a client without it.
            if !DebugLaunch.trainingSample, instances.auth.keyReadFor != instances.active {
                BWPage { BWLoadingText() }
            } else if let training {
                WallTrainingListView(service: training)
            } else {
                BWPage { BWNotice(text: "Sign in to use Wall Training.", kind: .info) }
            }
        }
    }
}
