import SwiftUI

/// Below an empty wall list: the instance's demo wall, to look around before the first wall of one's own. It opens
/// read-only, through the demo's own source (`WallsTabRules.routeSource`).
struct DemoWallOffer: View {
    static let title = "Look around the demo wall"

    @Environment(DemoWallReader.self) private var demoWall

    var body: some View {
        if let demo = demoWall.demo {
            NavigationLink(value: WallRoute.wall(demo.wallId)) {
                HStack(spacing: BWSpace.l) {
                    VStack(alignment: .leading, spacing: BWSpace.xs) {
                        Text(Self.title).bwFont(.button).foregroundStyle(.bwTextHeading)
                        Text("\(demo.name): a wall with made-up climbers, only to look at.")
                            .bwFont(.small)
                            .foregroundStyle(.bwTextSecondary)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right").foregroundStyle(.bwTextSecondary).accessibilityHidden(true)
                }
                .bwCard()
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("demoWallOffer")
        }
    }
}
