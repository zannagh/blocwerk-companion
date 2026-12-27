import SwiftUI

/// "Change" on one of the reader's own climbs; the sheet opens from the page. Nothing where the instance cannot do it.
struct ChangeDayButton: View {
    let target: ClimbMoveTarget

    @Environment(\.changeClimbDay) private var change

    var body: some View {
        if let change {
            Button("Change") { change(target) }
                .bwFont(.small)
                .foregroundStyle(.bwAccent)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(.rect)
                .buttonStyle(.plain)
                .accessibilityLabel(target.buttonName)
        }
    }
}
