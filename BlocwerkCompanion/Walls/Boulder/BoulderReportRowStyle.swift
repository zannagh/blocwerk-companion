import SwiftUI

/// The quiet, centred look of the boulder page's report row.
struct BoulderReportRowStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .bwFont(.secondary)
            .foregroundStyle(.bwTextSecondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, BWSpace.m)
    }
}
