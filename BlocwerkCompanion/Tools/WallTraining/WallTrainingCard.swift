import SwiftUI

/// The Guides page's "Wall Training" card, as on the web: only for an account that sees Wall Training (switched on, or
/// still holding projects), and never against an instance without the app's routes.
struct WallTrainingCard: View {
    @Environment(InstanceStore.self) private var instances
    @State private var visible = false

    var body: some View {
        Group {
            if visible {
                BWCard(title: TrainingText.title) {
                    NavigationLink(value: AppTool.wallTraining) {
                        HStack {
                            Label("Label photos to train the hold detector", systemImage: AppTool.wallTraining.symbol)
                                .bwFont(.button)
                                .foregroundStyle(.bwTextHeading)
                            Spacer()
                            Image(systemName: "chevron.right").foregroundStyle(.bwTextSecondary)
                        }
                        .frame(minHeight: 44)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .task(id: instances.client?.baseURL) {
            guard let client = instances.client else {
                visible = false
                return
            }
            visible = (try? await HTTPWallTrainingService(client: client).overview())?.visible ?? false
        }
    }
}
