import SwiftUI

/// The rule chips under the photo: kickboard and footholds.
struct BoulderRuleChips: View {
    let boulder: BouldersDocumentBoulder

    var body: some View {
        HStack(spacing: BWSpace.m) {
            chip(
                boulder.kickboardFootholdsOn ? "All kickboard holds are on" : "Kickboard holds are off",
                isOn: boulder.kickboardFootholdsOn)
            chip(boulder.handsFollowFeet ? "Hands follow feet" : "Dedicated footholds", isOn: boulder.handsFollowFeet)
        }
    }

    private func chip(_ text: String, isOn: Bool) -> some View {
        Text(text)
            .bwFont(.caption)
            .foregroundStyle(isOn ? Color.bwText : .bwTextSecondary)
            .padding(.vertical, BWSpace.xs)
            .padding(.horizontal, BWSpace.l)
            .background(.bwBgSurface, in: .capsule)
            .overlay { Capsule().strokeBorder(.bwBorder) }
    }
}
