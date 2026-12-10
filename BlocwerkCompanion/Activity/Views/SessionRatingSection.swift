import SwiftUI

/// The session rating on an activity's page: the stars given when the session ended, changed or cleared here (tapping
/// the set star again clears it). Nothing on an instance without session ratings, beyond saying so when a save has
/// just found that out.
struct SessionRatingSection: View {
    let rating: SessionRating
    let model: ActivityDetailViewModel
    let save: (Int?) async -> Void

    var body: some View {
        if rating != .unsupported {
            card
        } else if let error = model.ratingError {
            Text(error).bwFont(.small).foregroundStyle(.bwTextSecondary)
        }
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            HStack(spacing: BWSpace.m) {
                Text("Session rating")
                    .bwFont(.overline)
                    .foregroundStyle(.bwTextSecondary)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                if model.isSavingRating {
                    Text("Saving...").bwFont(.small).foregroundStyle(.bwTextSecondary)
                }
            }
            RatingPicker(stars: rating.rating) { stars in
                Task { await save(stars) }
            }
            .disabled(model.isSavingRating)
            if let error = model.ratingError {
                Text(error).bwFont(.small).foregroundStyle(.bwDangerText)
            }
        }
        .bwCard(padding: BWSpace.xxl)
    }
}
