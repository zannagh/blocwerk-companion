import SwiftUI

/// "Your rating": five stars to tap; tapping the set one again clears it.
struct RatingPicker: View {
    let stars: Int?
    let set: (Int?) -> Void

    var body: some View {
        HStack(spacing: BWSpace.m) {
            Text("Your rating").bwFont(.small).foregroundStyle(.bwTextSecondary)
            Spacer(minLength: 0)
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
