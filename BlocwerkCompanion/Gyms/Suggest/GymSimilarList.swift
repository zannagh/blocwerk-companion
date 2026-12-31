import SwiftUI

/// The gyms that are there already with a similar name in the town, to open instead of suggesting one twice.
struct GymSimilarList: View {
    let gyms: [Gym]
    let town: String

    /// What VoiceOver says when the answer arrives.
    static func spoken(count: Int) -> String {
        switch count {
        case 0: "No gym with a similar name in this town yet."
        case 1: "One gym with a similar name is listed. Is it this one?"
        default: "\(count) gyms with a similar name are listed. Is it one of these?"
        }
    }

    var body: some View {
        if gyms.isEmpty {
            Text("No gym with a similar name in \(town.trimmingCharacters(in: .whitespacesAndNewlines)) yet.")
                .bwFont(.secondary).foregroundStyle(.bwTextSecondary)
        } else {
            VStack(alignment: .leading, spacing: BWSpace.m) {
                Text("Is it one of these?").bwFont(.sectionTitle).foregroundStyle(.bwTextHeading)
                    .accessibilityAddTraits(.isHeader)
                ForEach(gyms) { gym in
                    NavigationLink(value: WallRoute.gym(gym.id)) {
                        VStack(alignment: .leading, spacing: BWSpace.xs) {
                            Text(gym.name).bwFont(.body).foregroundStyle(.bwText)
                            Text(gym.address).bwFont(.small).foregroundStyle(.bwTextSecondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .bwCard(padding: BWSpace.xl)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
