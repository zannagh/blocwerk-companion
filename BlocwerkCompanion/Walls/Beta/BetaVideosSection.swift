import SwiftUI

/// "Beta Videos" on the boulder page: a row of poster frames with the uploader's name under each; a tap plays the
/// clip full screen. The section stays away where the instance cannot list the clips.
struct BetaVideosSection: View {
    let place: BoulderPlace
    let boulderId: UUID
    /// The reader administers the wall (or moderates the gym): they may delete anyone's clip.
    var isWallAdmin = false
    /// False where the reader may not take part: no "Add video".
    var mayAdd = true
    /// A change reads the clips again.
    var reload = 0

    @Environment(InstanceStore.self) private var instances
    @State private var model = BetaVideosModel()
    @State private var playing: BetaVideo?
    @State private var isExpanded = true
    @Environment(UploadCenter.self) private var uploads
    @State private var pendingDelete: BetaVideo?
    @State private var notice: String?
    @Environment(ModerationStore.self) private var moderation

    var body: some View {
        // A stack, not a Group: a Group with nothing in it takes no `.task` (it is never on screen to start it).
        VStack(spacing: 0) {
            if model.isAvailable {
                section
            } else if let message = model.failure {
                failed(message)
            }
        }
        .task(id: "\(service?.cacheIdentity ?? "")#\(uploads.storedCount)#\(reload)") {
            await model.load(at: place, boulderId: boulderId, from: service)
            if model.videos.isEmpty {
                isExpanded = false
            }
        }
        .fullScreenCover(item: $playing) { video in
            BetaVideoPlayerScreen(
                wallId: place.wallId, video: video, service: service, canDelete: video.mine || isWallAdmin, onDelete: {
                    pendingDelete = video
                    playing = nil
                }, report: video.mine ? nil : report(video))
        }
        .bwToast($notice)
        .confirmationDialog(
            "Delete this beta video?", isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }),
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let video = pendingDelete {
                    Task { await delete(video) }
                }
            }
        } message: {
            Text(place.isInGym ? "It is removed for everyone." : "It is removed for everyone on the wall.")
        }
    }

    /// The clips without those the reader reported and those of people they blocked.
    private var videos: [BetaVideo] {
        moderation.visible(model.videos)
    }

    private func report(_ video: BetaVideo) -> ReportTarget {
        ReportTarget(
            kind: .betaVideo, targetId: video.id, wallId: place.reportWallId, author: video.uploader,
            isInGym: place.isInGym)
    }

    private var service: (any BetaVideoService)? {
        BetaVideoServices.current(instances: instances)
    }

    private func failed(_ message: String) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text("Beta Videos").bwFont(.sectionTitle).foregroundStyle(.bwTextHeading)
            Text(message).bwFont(.small).foregroundStyle(.bwTextSecondary)
            Button("Try again") {
                Task { await model.load(at: place, boulderId: boulderId, from: service) }
            }
            .buttonStyle(BWSecondaryButtonStyle(compact: true))
        }
        .bwCard(padding: BWSpace.xxl)
    }

    private func delete(_ video: BetaVideo) async {
        pendingDelete = nil
        do {
            try await GalleryWriteServices.current(instances: instances)?.deleteClip(at: place, boulderId: boulderId, videoId: video.id)
            await model.load(at: place, boulderId: boulderId, from: service)
        } catch {
            notice = GalleryWriteServices.message(for: error, what: "video")
        }
    }

    private var section: some View {
        DisclosureGroup(isExpanded: $isExpanded) {
            if mayAdd {
                HStack {
                    Spacer()
                    AddClipButton(place: place, boulderId: boulderId)
                }
            }
            UploadListView(wallId: place.wallId, boulderId: boulderId)
            if videos.isEmpty {
                Text("No beta videos yet.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                    .padding(.vertical, BWSpace.m)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: BWSpace.l) {
                        ForEach(videos) { video in
                            Button { playing = video } label: { BetaVideoTile(wallId: place.wallId, video: video, service: service) }
                                .buttonStyle(.plain)
                                .moderationContextMenu(video.mine ? nil : report(video))
                                .overlay(alignment: .topTrailing) {
                                    if video.mine || isWallAdmin {
                                        Button("Delete beta video", systemImage: "xmark") { pendingDelete = video }
                                            .labelStyle(.iconOnly)
                                            .font(.system(size: 11, weight: .bold))
                                            .foregroundStyle(.white)
                                            .frame(width: 24, height: 24)
                                            .background(.black.opacity(0.55), in: .circle)
                                            .padding(BWSpace.s)
                                    }
                                }
                                .overlay(alignment: .topLeading) {
                                    if !video.mine {
                                        ModerationMenu(target: report(video), tint: .white)
                                            .background(.black.opacity(0.55), in: .circle)
                                            .padding(BWSpace.xs)
                                    }
                                }
                        }
                    }
                    .padding(.vertical, BWSpace.m)
                }
            }
        } label: {
            HStack(spacing: BWSpace.m) {
                Text("Beta Videos").bwFont(.sectionTitle).foregroundStyle(.bwTextHeading)
                if !videos.isEmpty {
                    Text("\(videos.count)")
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
