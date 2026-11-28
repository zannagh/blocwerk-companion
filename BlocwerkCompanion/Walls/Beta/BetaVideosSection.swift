import SwiftUI

/// "Beta Videos" on the boulder page: a row of poster frames with the uploader's name under each; a tap plays the
/// clip full screen. The section stays away where the instance cannot list the clips.
struct BetaVideosSection: View {
    let wallId: UUID
    let boulderId: UUID

    @Environment(InstanceStore.self) private var instances
    @State private var model = BetaVideosModel()
    @State private var playing: BetaVideo?
    @State private var isExpanded = true

    var body: some View {
        // A stack, not a Group: a Group with nothing in it takes no `.task` (it is never on screen to start it).
        VStack(spacing: 0) {
            if model.isAvailable {
                section
            } else if let message = model.failure {
                failed(message)
            }
        }
        .task(id: service?.cacheIdentity) {
            await model.load(wallId: wallId, boulderId: boulderId, from: service)
            if model.videos.isEmpty {
                isExpanded = false
            }
        }
        .fullScreenCover(item: $playing) { video in
            BetaVideoPlayerScreen(wallId: wallId, video: video, service: service)
        }
    }

    private var service: (any BetaVideoService)? {
        BetaVideoServices.current(instances: instances)
    }

    private func failed(_ message: String) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text("Beta Videos").bwFont(.sectionTitle).foregroundStyle(.bwTextHeading)
            Text(message).bwFont(.small).foregroundStyle(.bwTextSecondary)
            Button("Try again") {
                Task { await model.load(wallId: wallId, boulderId: boulderId, from: service) }
            }
            .buttonStyle(BWSecondaryButtonStyle(compact: true))
        }
        .bwCard(padding: BWSpace.xxl)
    }

    private var section: some View {
        DisclosureGroup(isExpanded: $isExpanded) {
            if model.videos.isEmpty {
                Text("No beta videos yet.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                    .padding(.vertical, BWSpace.m)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: BWSpace.l) {
                        ForEach(model.videos) { video in
                            Button { playing = video } label: { BetaVideoTile(wallId: wallId, video: video) }
                                .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, BWSpace.m)
                }
            }
        } label: {
            HStack(spacing: BWSpace.m) {
                Text("Beta Videos").bwFont(.sectionTitle).foregroundStyle(.bwTextHeading)
                if !model.videos.isEmpty {
                    Text("\(model.videos.count)")
                        .bwFont(.chip)
                        .foregroundStyle(.bwAccent)
                        .padding(.horizontal, BWSpace.m)
                        .padding(.vertical, 1)
                        .background(.bwAccentSoft, in: .capsule)
                }
            }
        }
        .tint(.bwTextSecondary)
        .bwCard(padding: BWSpace.xxl)
    }
}
