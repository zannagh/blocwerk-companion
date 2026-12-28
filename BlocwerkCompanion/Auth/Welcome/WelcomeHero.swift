import SwiftUI

/// The wall with its holds outlined, fading into the page, and the name over it.
struct WelcomeHero: View {
    var body: some View {
        ZStack(alignment: .bottomLeading) {
            Image("WelcomeWall")
                .resizable()
                .scaledToFill()
            Image("WelcomeHolds")
                .resizable()
                .scaledToFill()
            LinearGradient(
                stops: [
                    .init(color: .bwBg.opacity(0.8), location: 0),
                    .init(color: .bwBg.opacity(0.8), location: 0.55),
                    .init(color: .bwBg, location: 1),
                ],
                startPoint: .top, endPoint: .bottom)
            HStack(alignment: .lastTextBaseline, spacing: 2) {
                Text("Blocwerk")
                    .font(.system(size: 34, weight: .heavy))
                    .foregroundStyle(.bwTextHeading)
                Rectangle()
                    .fill(Color(red: 1, green: 0.353, blue: 0.459))
                    .frame(width: 9, height: 9)
            }
            .padding(.horizontal, BWSpace.xxl)
            .padding(.bottom, BWSpace.xl)
            .accessibilityElement(children: .combine)
        }
        .frame(height: 220)
        .frame(maxWidth: .infinity)
        .clipped()
        .accessibilityHidden(true)
    }
}
