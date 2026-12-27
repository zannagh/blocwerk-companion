import SwiftUI

/// The red dot, the day and time of a past session being logged, its place and length.
struct LoggingCard: View {
    let session: ClimbingSession

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(alignment: .top, spacing: BWSpace.xl) {
            Image(systemName: "circle.fill")
                .font(.system(size: 14))
                .foregroundStyle(.bwAccent)
                .symbolEffect(.breathe, options: .repeat(.continuous), isActive: !reduceMotion)
                .padding(.top, BWSpace.xs)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: BWSpace.xs) {
                Text("\(session.shortDay), \(session.timeRange)")
                    .bwFont(.itemName)
                    .foregroundStyle(.bwTextHeading)
                Text(session.placeAndLength)
                    .bwFont(.secondary)
                    .foregroundStyle(.bwTextSecondary)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .bwCard(padding: BWSpace.xxl)
        .accessibilityElement(children: .combine)
    }
}
