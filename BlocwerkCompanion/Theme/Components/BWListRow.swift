import SwiftUI

extension View {
    /// A bare list row with the page's side padding and the gap between boulder rows.
    func bwListRow() -> some View {
        listRowInsets(EdgeInsets(
            top: BWSpace.xs, leading: BWSpace.xxl, bottom: BWSpace.xs, trailing: BWSpace.xxl))
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
    }
}
