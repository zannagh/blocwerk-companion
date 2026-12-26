import SwiftUI

/// The comments, clips and activity of a public boulder. Comments and activity come in one answer, so a made-up name is
/// the same in both; an instance without it gives the comments of a visit, mostly without their text. The clips are read
/// through that visit, which is made when the boulder is opened. A section whose read gets no answer (not public now,
/// public walls off, too busy) is not shown at all. Nothing is written from here: a signed-out visitor's buttons only
/// ask for an account.
struct PublicVisitorSections: View {
    let boulderId: UUID
    private let isDraft: Bool
    @State private var visitor: PublicVisitorAPI
    /// Nil while loading and when the read got no answer: either way the section is not shown.
    @State private var comments: [VisitorComment]?
    @State private var clips: [VisitorClip]?
    @State private var people: VisitorBoulder?

    init(boulderId: UUID, isDraft: Bool, source: PublicWallDataSource) {
        self.boulderId = boulderId
        self.isDraft = isDraft
        _visitor = State(initialValue: source.makeVisitor())
    }

    var body: some View {
        VStack(spacing: BWSpace.xxl) {
            if let clips {
                PublicClipsSection(clips: clips, boulderId: boulderId, visitor: visitor)
            }
            VisitorBoulderButtons(part: .video, isDraft: isDraft)
            if let people {
                commentsSection(isEmpty: people.comments.isEmpty, note: VisitorNote.madeUpNames) {
                    ForEach(Array(people.comments.enumerated()), id: \.offset) { _, remark in
                        VisitorRemarkRow(remark: remark)
                    }
                }
                VisitorActivityCard(rows: people.activity, onWall: false)
            } else if let comments {
                commentsSection(isEmpty: comments.isEmpty) {
                    ForEach(Array(comments.enumerated()), id: \.offset) { _, comment in
                        VisitorCommentRow(comment: comment, visitor: visitor, boulderId: boulderId)
                    }
                }
            } else {
                VisitorBoulderButtons(part: .comment, isDraft: isDraft)
            }
            ReportProblemRow()
        }
        .task {
            await load()
            await reloadWhenTheVisitEnds()
        }
    }

    private func load() async {
        async let loadedPeople = visitor.people(on: boulderId)
        async let loadedClips = visitor.clips(on: boulderId)
        let found = await loadedPeople
        comments = found == nil ? await visitor.comments(on: boulderId) : nil
        people = found
        clips = await loadedClips
    }

    /// A visit that ends while the boulder stays open is renewed by the next read. The pictures' handles belong to the
    /// visit, so the lists are read again then, and the pictures with them.
    private func reloadWhenTheVisitEnds() async {
        while !Task.isCancelled, let end = await visitor.expiry(of: boulderId) {
            let wait = max(end.timeIntervalSinceNow - PublicVisits.margin + 1, 30)
            try? await Task.sleep(for: .seconds(wait))
            if !Task.isCancelled {
                await load()
            }
        }
    }

    private func commentsSection(
        isEmpty: Bool, note: String? = nil, @ViewBuilder rows: () -> some View
    ) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text("Comments")
                .bwFont(.sectionTitle)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            VisitorBoulderButtons(part: .comment, isDraft: isDraft)
            if isEmpty {
                Text(note == nil ? "No comments yet." : "No comments to show yet.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                    .padding(BWSpace.m)
            } else {
                rows()
            }
            if let note {
                Text(note).bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// "Beta Videos" for a visitor: poster frames with the uploader's name; a tap plays the clip full screen.
struct PublicClipsSection: View {
    let clips: [VisitorClip]
    let boulderId: UUID
    let visitor: PublicVisitorAPI
    @State private var playing: VisitorClip?

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text("Beta Videos")
                .bwFont(.sectionTitle)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            if clips.isEmpty {
                Text("No beta videos to show")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: BWSpace.l) {
                        ForEach(clips) { clip in
                            Button { playing = clip } label: { PublicClipTile(clip: clip, boulderId: boulderId, visitor: visitor) }
                                .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .fullScreenCover(item: $playing) { clip in
            PublicClipPlayer(clip: clip, visitor: visitor)
        }
    }
}

private struct PublicClipTile: View {
    let clip: VisitorClip
    let boulderId: UUID
    let visitor: PublicVisitorAPI
    @State private var poster: UIImage?

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xs) {
            ZStack {
                if let poster {
                    Image(uiImage: poster).resizable().scaledToFill()
                } else {
                    Rectangle().fill(.bwBgSurfaceAlt)
                }
                Image(systemName: "play.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(.black.opacity(0.55), in: .circle)
            }
            .frame(width: 112, height: 150)
            .clipShape(.rect(cornerRadius: BWRadius.small))
            HStack(spacing: BWSpace.xs) {
                Text(clip.author.name)
                    .bwFont(.caption)
                    .foregroundStyle(.bwTextSecondary)
                    .lineLimit(1)
                if clip.author.hidden {
                    BWBadge(text: "hidden", kind: .info)
                }
            }
            .frame(width: 112, alignment: .leading)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Beta by \(clip.author.name)")
        .accessibilityAddTraits(.isButton)
        .task { poster = await visitor.poster(of: clip).flatMap(UIImage.init(data:)) }
    }
}

private struct PublicClipPlayer: View {
    let clip: VisitorClip
    let visitor: PublicVisitorAPI
    @Environment(\.dismiss) private var dismiss
    @State private var playback: BetaPlayback?
    @State private var failed = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let playback {
                BetaPlayer(playback: playback)
            } else if failed {
                Text("This clip could not be opened.")
                    .bwFont(.secondary)
                    .foregroundStyle(.white.opacity(0.85))
            } else {
                ProgressView().tint(.white)
            }
        }
        .overlay(alignment: .topTrailing) {
            Button("Close", systemImage: "xmark") { dismiss() }
                .buttonStyle(BWIconButtonStyle(color: .white))
                .padding(BWSpace.xxl)
        }
        .preferredColorScheme(.dark)
        .task {
            playback = await visitor.playback(of: clip)
            failed = playback == nil
        }
    }
}
