import SwiftUI

/// "Where are you climbing?": starts a session on one of the reader's walls or in a gym they climb in, as the web does.
struct StartSessionSheet: View {
    let model: ActivityViewModel
    /// For somebody on no wall; the page opens "Log by grade" once this sheet has closed.
    let logByGrade: () -> Void
    /// "All gyms" and "Find a gym", followed once this sheet has closed; nil where there are no tabs.
    var showGyms: (() -> Void)?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openSession) private var openSession
    @Environment(InstanceStore.self) private var instances
    @State private var places = StartSessionModel()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: BWSpace.xl) {
                Text("Where are you climbing?")
                    .bwFont(.sectionTitle)
                    .foregroundStyle(.bwTextHeading)
                    .accessibilityAddTraits(.isHeader)
                walls
                if places.hasAskedForWalls {
                    gyms
                    elsewhere
                }
            }
            .padding(BWSpace.xxxl)
        }
        // It stays where it is while the gyms come in.
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Button("Cancel") { dismiss() }
                .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                .padding(.horizontal, BWSpace.xxxl)
                .padding(.vertical, BWSpace.m)
                .background(.bwBgSurface)
        }
        .scrollBounceBehavior(.basedOnSize)
        .presentationDetents([.medium, .large])
        .presentationBackground(.bwBgSurface)
        .task { await places.load(from: model, gyms: GymServices.service(for: instances)) }
    }

    @ViewBuilder
    private var walls: some View {
        if let error = places.wallsError {
            BWNotice(text: error, kind: .danger)
            Button("Try again") { Task { await places.loadWalls(from: model) } }
                .buttonStyle(BWPrimaryButtonStyle(compact: true))
        } else if let walls = places.walls {
            if !walls.isEmpty {
                heading("Your walls")
                VStack(spacing: BWSpace.m) {
                    ForEach(walls, id: \.id) { wall in
                        place(wall.name) { start { await model.startSession(on: wall) } }
                    }
                }
            } else if places.offersGyms == nil {
                BWLoadingText()
            } else if places.gyms.isEmpty {
                Text(noWallText)
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(BWSpace.xl)
            }
        } else {
            BWLoadingText()
        }
    }

    @ViewBuilder
    private var gyms: some View {
        if !places.gyms.isEmpty {
            // At large text the link goes below the heading.
            ViewThatFits(in: .horizontal) {
                HStack {
                    heading("Gyms you climb in")
                    Spacer(minLength: BWSpace.xl)
                    allGyms
                }
                VStack(alignment: .leading, spacing: 0) {
                    heading("Gyms you climb in")
                    allGyms
                }
            }
            VStack(spacing: BWSpace.m) {
                ForEach(places.gyms) { gym in
                    place(gym.name, detail: gym.address) { start { await model.startSession(in: gym) } }
                }
            }
        }
    }

    @ViewBuilder
    private var allGyms: some View {
        if let showGyms {
            Button("All gyms \u{2192}") {
                showGyms()
                dismiss()
            }
            .bwFont(.button)
            .foregroundStyle(.bwAccent)
            .frame(minHeight: 44)
            .accessibilityLabel("All gyms")
        }
    }

    @ViewBuilder
    private var elsewhere: some View {
        if places.gyms.isEmpty, places.offersGyms == true, let showGyms {
            place("Find a gym") {
                showGyms()
                dismiss()
            }
        }
        if places.walls?.isEmpty == true, model.takesGrades == true {
            place("Log by grade") {
                logByGrade()
                dismiss()
            }
        }
    }

    private var noWallText: String {
        let none = "You're not a member of any wall yet."
        let takesGrades = model.takesGrades == true
        if places.offersGyms == true {
            return none + (takesGrades ? " Pick a gym, or log what you climb by its grade." : " You can pick a gym.")
        }
        return none + (takesGrades ? " You can still log what you climb by its grade." : "")
    }

    private func heading(_ text: String) -> some View {
        Text(text)
            .bwFont(.itemName)
            .foregroundStyle(.bwTextHeading)
            .accessibilityAddTraits(.isHeader)
    }

    private func place(_ name: String, detail: String? = nil, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: BWSpace.xs) {
                Text(name)
                    .bwFont(.button)
                    .foregroundStyle(.bwText)
                if let detail {
                    Text(detail)
                        .bwFont(.small)
                        .foregroundStyle(.bwTextSecondary)
                }
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, minHeight: 24, alignment: .leading)
            .padding(.vertical, BWSpace.xl)
            .padding(.horizontal, 14)
            .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.md))
            .overlay { RoundedRectangle(cornerRadius: BWRadius.md).strokeBorder(.bwBorder) }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    /// The session page opens once the session runs.
    private func start(_ session: @escaping () async -> Bool) {
        dismiss()
        Task {
            if await session() {
                openSession?()
            }
        }
    }
}
