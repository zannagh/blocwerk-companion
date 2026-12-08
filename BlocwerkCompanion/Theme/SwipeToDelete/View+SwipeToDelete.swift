import SwiftUI

extension View {
    /// Swipe the row left to show a red bin that deletes it (`SwipeToDeleteRow`); VoiceOver gets `label` as an action.
    /// With `perform` nil the row stays as it is, for a list whose instance cannot delete.
    @ViewBuilder
    func swipeToDelete(_ label: String, perform: (() -> Void)?) -> some View {
        if let perform {
            SwipeToDeleteRow(label: label, delete: perform) { self }
        } else {
            self
        }
    }
}
