import SwiftUI

/// "Your rating": five stars to tap; tapping the set one again clears it. With large text the stars stand under the words.
struct RatingPicker: View {
    let stars: Int?
    let set: (Int?) -> Void

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let layout = textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: BWSpace.s)) : AnyLayout(HStackLayout(spacing: BWSpace.m))
        layout {
            Text("Your rating").bwFont(.small).foregroundStyle(.bwTextSecondary)
            if !textSize.isAccessibilitySize {
                Spacer(minLength: 0)
            }
            fiveStars
        }
    }

    private var fiveStars: some View {
        HStack(spacing: BWSpace.m) {
            ForEach(1...5, id: \.self) { value in
                Button {
                    set(stars == value ? nil : value)
                } label: {
                    Image(systemName: value <= (stars ?? 0) ? "star.fill" : "star")
                        .font(.system(size: 24))
                        .foregroundStyle(value <= (stars ?? 0) ? Color.bwStarGold : .bwStarOff)
                        .frame(width: 36, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(value) star\(value == 1 ? "" : "s")")
                .accessibilityAddTraits(stars == value ? .isSelected : [])
            }
        }
    }
}
