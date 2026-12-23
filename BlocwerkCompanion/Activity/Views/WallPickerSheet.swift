import SwiftUI

/// "Which wall are you on?": starts a session on the chosen wall.
struct WallPickerSheet: View {
    let model: ActivityViewModel

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openSession) private var openSession
    @State private var walls: [MeWall]?
    @State private var loadError: String?

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xl) {
            Text("Which wall are you on?")
                .bwFont(.sectionTitle)
                .foregroundStyle(.bwTextHeading)
            if let loadError {
                BWNotice(text: loadError, kind: .danger)
                Button("Try again") { Task { await load() } }
                    .buttonStyle(BWPrimaryButtonStyle(compact: true))
            } else if let walls {
                list(walls)
            } else {
                BWLoadingText()
            }
            Button("Cancel") { dismiss() }
                .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
        }
        .padding(BWSpace.xxxl)
        .presentationDetents([.medium])
        .presentationBackground(.bwBgSurface)
        .task { await load() }
    }

    private func load() async {
        loadError = nil
        do {
            walls = try await model.loadWalls()
        } catch {
            loadError = ActivityError.message(for: error, doing: "load your walls")
        }
    }

    @ViewBuilder
    private func list(_ walls: [MeWall]) -> some View {
        if walls.isEmpty {
            Text("You're not a member of any wall yet." + (model.takesGrades == true ? " \"Log by grade\" works without one." : ""))
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
                .frame(maxWidth: .infinity)
                .padding(BWSpace.xl)
        } else {
            ScrollView {
                VStack(spacing: BWSpace.m) {
                    ForEach(walls, id: \.id) { wall in
                        Button {
                            dismiss()
                            Task {
                                // The session page opens once the session runs.
                                if await model.startSession(on: wall) {
                                    openSession?()
                                }
                            }
                        } label: {
                            Text(wall.name)
                                .bwFont(.button)
                                .foregroundStyle(.bwText)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, BWSpace.xl)
                                .padding(.horizontal, 14)
                                .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.md))
                                .overlay { RoundedRectangle(cornerRadius: BWRadius.md).strokeBorder(.bwBorder) }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}
