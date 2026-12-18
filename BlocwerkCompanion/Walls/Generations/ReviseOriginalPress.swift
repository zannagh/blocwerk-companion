import Foundation

/// Whether "Hold to see original" is up, and what follows from it: while the old photo covers the picker, the picker
/// takes no touch and is not read out, so no hold is picked unseen under it.
struct ReviseOriginalPress: Equatable, Sendable {
    private(set) var isShown = false

    /// The finger went down on the button, or came off it (also when the system took the touch away).
    mutating func pressChanged(_ isPressed: Bool) {
        isShown = isPressed
    }

    /// VoiceOver's action on the button: there is no holding, so it switches.
    mutating func toggle() {
        isShown.toggle()
    }

    /// The page went away, the app left the foreground, or there is nothing to show any more.
    mutating func reset() {
        isShown = false
    }

    /// Whether the old photo covers the picker: only when there is one to show.
    func covers(hasPhoto: Bool) -> Bool {
        isShown && hasPhoto
    }

    /// The picker takes no touch only while it is really covered; without a photo it stays usable.
    func pickerTakesInput(hasPhoto: Bool) -> Bool {
        !covers(hasPhoto: hasPhoto)
    }

    /// What VoiceOver says the button's state is.
    var accessibilityValue: String {
        isShown ? "Showing the original" : "Hidden"
    }
}
