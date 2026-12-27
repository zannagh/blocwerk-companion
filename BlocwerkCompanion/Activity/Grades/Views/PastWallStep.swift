import SwiftUI

/// Step 3 for a home wall: the person's walls and the ones shared with them.
struct PastWallStep: View {
    let flow: PastFlowModel

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text("Which wall?")
                .bwFont(.sectionTitle)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            ForEach(flow.walls, id: \.id) { wall in
                Button {
                    Task { await flow.open(.wall(wall.id)) }
                } label: {
                    PlaceRow(symbol: "house", name: wall.name, detail: Self.detail(of: wall))
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .disabled(flow.isBusy)
        if let error = flow.error {
            BWNotice(text: error, kind: .danger)
        }
    }

    private static func detail(of wall: MeWall) -> String? {
        wall.isOwner.map { $0 ? "Yours" : "Shared with you" }
    }
}
