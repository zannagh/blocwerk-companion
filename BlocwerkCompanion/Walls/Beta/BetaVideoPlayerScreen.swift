import AVKit
import SwiftUI

/// The full-screen player for one clip: "Beta by …" and a close button over the system player. A clip still being
/// optimized shows its poster and says so instead of a player.
struct BetaVideoPlayerScreen: View {
    let wallId: UUID
    let video: BetaVideo
    let service: (any BetaVideoService)?
    var canDelete = false
    var onDelete: (() -> Void)?
    /// Report and Block for someone else's clip; nil for the reader's own.
    var report: ReportTarget?

    @Environment(\.dismiss) private var dismiss
    @State private var playback: BetaPlayback?
    @State private var failure: String?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            content
        }
        .overlay(alignment: .top) { bar }
        .preferredColorScheme(.dark)
        // A cover cannot present from the page below it: the report sheet comes from here.
        .moderationPresenter()
        .task { await prepare() }
    }

    @ViewBuilder
    private var content: some View {
        if !video.isPlayable {
            note("This clip is still being optimized for playback. Try again in a few minutes.")
        } else if let failure {
            note(failure)
        } else if let playback {
            VStack(spacing: BWSpace.m) {
                BetaPlayer(playback: playback)
                if let note = video.note ?? (video.failedToOptimize ? "Couldn't optimize this clip — playing the original." : nil) {
                    Text(note)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, BWSpace.xxl)
                        .bwFont(.small)
                        .foregroundStyle(.white.opacity(0.75))
                }
            }
        } else {
            ProgressView().tint(.white)
        }
    }

    private var bar: some View {
        HStack {
            Text(video.title).bwFont(.navTitle).foregroundStyle(.white).lineLimit(1)
            Spacer()
            if canDelete, let onDelete {
                Button("Delete", role: .destructive, action: onDelete)
                    .bwFont(.small)
                    .foregroundStyle(.white)
                    .padding(.horizontal, BWSpace.m)
            }
            if let report {
                ModerationMenu(target: report, tint: .white)
            }
            Button("Close", systemImage: "xmark") { dismiss() }
                .buttonStyle(BWIconButtonStyle(color: .white))
        }
        .padding(.horizontal, BWSpace.xxl)
        .padding(.vertical, BWSpace.m)
        .background(.black.opacity(0.45))
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .bwFont(.secondary)
            .foregroundStyle(.white.opacity(0.85))
            .multilineTextAlignment(.center)
            .padding(BWSpace.xxxl)
    }

    private func prepare() async {
        guard video.isPlayable, let service else {
            return
        }
        do {
            playback = try await service.playback(of: video)
        } catch {
            failure = "This clip could not be opened. Check your connection and try again."
        }
    }
}
