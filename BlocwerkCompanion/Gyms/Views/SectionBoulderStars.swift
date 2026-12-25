import SwiftUI

/// The average and count, and the reader's own stars: to tap for who takes part, else to look at and clear.
struct SectionBoulderStars: View {
    let boulder: SectionBoulderDetail
    let stars: Int?
    let set: (Int?) -> Void

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        BoulderRatingCard(average: boulder.rating.average, count: boulder.rating.count) {
            if boulder.mayTakePart {
                RatingPicker(stars: stars, set: set)
            } else if let stars {
                let layout = textSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: BWSpace.s)) : AnyLayout(HStackLayout(spacing: BWSpace.m))
                layout {
                    Text("Your rating").bwFont(.small).foregroundStyle(.bwTextSecondary)
                    StarRating(value: Double(stars), size: 20)
                        .accessibilityLabel("\(stars) star\(stars == 1 ? "" : "s")")
                    if !textSize.isAccessibilitySize {
                        Spacer(minLength: 0)
                    }
                    Button("Clear") { set(nil) }
                        .buttonStyle(BWSecondaryButtonStyle(compact: true))
                        .accessibilityLabel("Clear your rating")
                }
            }
        }
    }
}
