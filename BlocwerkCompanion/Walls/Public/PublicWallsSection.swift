import SwiftUI

extension EnvironmentValues {
    @Entry var openPublicWall: ((PublicWall) -> Void)?

    var isPublicWall: Bool {
        wallDataSource is PublicWallDataSource
    }
}

/// Separate from the account list and its offline state. A directory failure never replaces either list.
struct PublicWallsSection: View {
    @Environment(InstanceStore.self) private var instances
    @Environment(\.openPublicWall) private var open

    var body: some View {
        if let api = DebugLaunch.samplePublicWalls ?? PublicWallsAPI(instance: instances.active), let open {
            Directory(api: api, open: open)
        }
    }

    private struct Directory: View {
        let api: PublicWallsAPI
        let open: (PublicWall) -> Void

        private enum StateOfList {
            case loading
            case loaded([PublicWall])
            case failed
            /// The instance has no public walls list (switch off): nothing is shown.
            case unavailable
        }

        @State private var state = StateOfList.loading
        @State private var retry = 0

        var body: some View {
            VStack(alignment: .leading, spacing: BWSpace.m) {
                if case .unavailable = state {
                } else {
                    Text("Public walls")
                        .bwFont(.sectionTitle)
                        .foregroundStyle(.bwTextHeading)
                        .accessibilityAddTraits(.isHeader)
                }
                switch state {
                case .loading:
                    BWLoadingText()
                case .unavailable:
                    EmptyView()
                case .failed:
                    BWEmptyState(message: "Public walls are not available right now.") {
                        Button("Try again") { retry += 1 }
                            .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    }
                case .loaded(let walls) where walls.isEmpty:
                    Text("No public walls yet.")
                        .bwFont(.secondary)
                        .foregroundStyle(.bwTextSecondary)
                case .loaded(let walls):
                    ForEach(walls) { wall in
                        Button { open(wall) } label: {
                            HStack(spacing: BWSpace.m) {
                                Image(systemName: "globe")
                                Text(wall.name)
                                    .bwFont(.itemName)
                                    .multilineTextAlignment(.leading)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundStyle(.bwTextSecondary)
                            }
                            .foregroundStyle(.bwTextHeading)
                            .padding(BWSpace.xl)
                            .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.card))
                            .overlay { RoundedRectangle(cornerRadius: BWRadius.card).strokeBorder(.bwBorderLight) }
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Browse this wall read-only")
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .task(id: retry) {
                state = .loading
                do {
                    let walls = try await api.walls()
                    if !Task.isCancelled {
                        state = walls.map { .loaded($0) } ?? .unavailable
                    }
                } catch {
                    if !Task.isCancelled {
                        state = .failed
                    }
                }
            }
        }
    }
}
