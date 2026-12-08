import SwiftUI

extension View {
    /// Swipe the row left to show a red bin that deletes it (`SwipeToDeleteRow`); VoiceOver gets `label` as an action.
    /// With `confirmation`, the bin asks first in a destructive dialog. With `perform` nil the row stays as it is (an
    /// instance that cannot delete). Put `swipeRowGroup()` on the list so only one row opens at a time.
    @ViewBuilder
    func swipeToDelete(_ label: String, confirmation: String? = nil, perform: (() -> Void)?) -> some View {
        if let perform {
            SwipeToDeleteRow(label: label, confirmation: confirmation, delete: perform) { self }
        } else {
            self
        }
    }
}
