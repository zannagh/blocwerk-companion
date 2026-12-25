import SwiftUI

/// What the heat's colours mean, from "Not used" to "Heavily used (max)", to lie on the photo.
struct HeatScale: View {
    /// The most boulders any hold is part of; nil while that is not known.
    let max: Int?
    /// The boulders could not be read.
    var isUnread = false

    var body: some View {
        Group {
            if let max {
                scale(max)
            } else {
                Text(isUnread ? "The boulders could not be read. Turn the heat map off and on again." : "One moment")
                    .font(.system(size: 12, weight: .medium))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .foregroundStyle(.white)
        .padding(BWSpace.s)
        .background(.black.opacity(0.5), in: .rect(cornerRadius: 8))
    }

    private func scale(_ max: Int) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            LinearGradient(
                colors: [0, 0.25, 0.5, 0.75, 1].map { value in
                    let (r, g, b, _) = HeatField.colour(value)
                    return Color(red: Double(r) / 255, green: Double(g) / 255, blue: Double(b) / 255)
                }, startPoint: .leading, endPoint: .trailing)
                .frame(width: 150, height: 6)
                .clipShape(.capsule)
            HStack {
                Text("Not used")
                Spacer(minLength: BWSpace.s)
                Text("Heavily used (\(max))")
            }
            .font(.system(size: 10, weight: .medium))
            .frame(width: 150)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Colour scale from not used to heavily used, up to \(max) boulders")
    }
}
