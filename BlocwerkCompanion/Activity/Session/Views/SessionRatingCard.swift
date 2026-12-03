import SwiftUI

/// How good the session was, in stars; tapping the set one again clears it.
struct SessionRatingCard: View {
    let model: SessionEndModel
    let service: (any ActivityService)?

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text("How was the session?")
                .bwFont(.overline)
                .foregroundStyle(.bwTextSecondary)
                .accessibilityAddTraits(.isHeader)
            RatingPicker(stars: model.rating.rating) { stars in
                Task { await model.save(rating: stars, to: service) }
            }
            .disabled(model.isSaving)
            if let error = model.ratingError {
                Text(error).bwFont(.small).foregroundStyle(.bwDangerText)
            }
        }
        .bwCard(padding: BWSpace.xxl)
    }
}
