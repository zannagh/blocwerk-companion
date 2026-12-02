import SwiftUI

/// The activity's effort rating: ten buttons, nothing preselected; a tap saves, "Clear" takes the rating away.
struct EffortCard: View {
    let effort: ActivityEffort
    let isSaving: Bool
    let error: String?
    let save: (Int?) async -> Void

    private let columns = Array(repeating: GridItem(.flexible(), spacing: BWSpace.m), count: 5)

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text("Effort")
                .bwFont(.overline)
                .foregroundStyle(.bwTextSecondary)
                .accessibilityAddTraits(.isHeader)
            header
            LazyVGrid(columns: columns, spacing: BWSpace.m) {
                ForEach(Array(EffortScale.range), id: \.self) { rating in
                    EffortButton(rating: rating, isSelected: effort.rating == rating) {
                        Task { await save(rating) }
                    }
                }
            }
            .disabled(isSaving)
            Text("1–3 Easy · 4–6 Moderate · 7–8 Hard · 9–10 All Out")
                .bwFont(.caption)
                .foregroundStyle(.bwTextSecondary)
                .accessibilityLabel("1 to 3 Easy, 4 to 6 Moderate, 7 to 8 Hard, 9 to 10 All Out")
            if let error {
                Text(error).bwFont(.small).foregroundStyle(.bwDangerText)
            }
        }
        .bwCard(padding: BWSpace.xxl)
    }

    private var header: some View {
        HStack(spacing: BWSpace.m) {
            Text(effort.rating.map(EffortScale.title) ?? "Not rated")
                .bwFont(.stat)
                .foregroundStyle(effort.rating == nil ? .bwTextSecondary : .bwTextHeading)
                .accessibilityLabel(effort.rating.map(EffortScale.spoken) ?? "Effort not rated")
            Spacer(minLength: 0)
            if isSaving {
                Text("Saving...").bwFont(.small).foregroundStyle(.bwTextSecondary)
            } else if effort.rating != nil {
                Button("Clear") { Task { await save(nil) } }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    .accessibilityLabel("Clear effort rating")
            }
        }
        .frame(minHeight: 44)
    }
}
