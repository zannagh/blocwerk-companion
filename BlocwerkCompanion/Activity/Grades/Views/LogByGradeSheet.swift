import SwiftUI

/// "Log by grade": starts a session in no place, after saying which one it would end, or adds one that is over.
struct LogByGradeSheet: View {
    let model: ActivityViewModel
    let logPast: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openSession) private var openSession
    @State private var live: ClimbingSession?
    @State private var hasRead = false
    @State private var loadError: String?

    var body: some View {
        ScrollView {
            content
        }
        .scrollBounceBehavior(.basedOnSize)
        .presentationDetents([.medium, .large])
        .presentationBackground(.bwBgSurface)
        .task { await load() }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: BWSpace.xl) {
            Text("Log by grade")
                .bwFont(.sectionTitle)
                .foregroundStyle(.bwTextHeading)
            if let loadError {
                BWNotice(text: loadError, kind: .danger)
                Button("Try again") { Task { await load() } }
                    .buttonStyle(BWPrimaryButtonStyle(compact: true))
            } else if hasRead {
                Text(Self.note(for: live))
                    .bwFont(.secondary)
                    .foregroundStyle(.bwTextSecondary)
                choice
                Button("Log a past session") {
                    logPast()
                    dismiss()
                }
                .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            } else {
                BWLoadingText()
            }
            Button("Cancel") { dismiss() }
                .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
        }
        .padding(BWSpace.xxxl)
    }

    @ViewBuilder
    private var choice: some View {
        if let live, live.isByGrade {
            Button("Go to session") {
                dismiss()
                openSession?()
            }
            .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
        } else {
            Button(live == nil ? "Climbing now" : "End it and start here") {
                let shown = live
                dismiss()
                Task {
                    // The session page opens once the session runs.
                    if await model.startGradeSession(replacing: shown) {
                        openSession?()
                    }
                }
            }
            .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
        }
    }

    static func note(for live: ClimbingSession?) -> String {
        guard let live else {
            return "Climb anywhere, without a wall in Blocwerk: tap the grade of each climb and how it went."
        }
        if live.isByGrade {
            return "You're in a session by grade."
        }
        return live.placeName.map { "You're in a session at \($0)." } ?? "You're in a session."
    }

    private func load() async {
        loadError = nil
        do {
            live = try await model.service.activeSession()
            hasRead = true
        } catch {
            loadError = ActivityError.message(for: error, doing: "check for a running session")
        }
    }
}
