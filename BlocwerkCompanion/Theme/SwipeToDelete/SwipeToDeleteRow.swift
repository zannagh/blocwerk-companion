import SwiftUI

/// A row that slides left under the finger to show a red bin, as the system's swipe actions do; tapping the bin
/// deletes, tapping the row or sliding it back closes it. VoiceOver offers the delete as an action on the row. Works
/// in a scroll view or a page, where the system's `.swipeActions` (List only) does not.
struct SwipeToDeleteRow<Content: View>: View {
    let label: String
    let delete: () -> Void
    @ViewBuilder let content: Content
    @State private var offset: CGFloat = 0
    @State private var isOpen = false

    var body: some View {
        content
            .overlay {
                // While open, a tap on the row closes it instead of opening the row.
                if isOpen {
                    Color.clear.contentShape(.rect).onTapGesture { settle(open: false) }
                }
            }
            .offset(x: offset)
            .background(alignment: .trailing) { bin }
            .gesture(SwipeRowPan(isOpen: isOpen, changed: { translation in
                offset = SwipeRowMath.offset(translation: translation, wasOpen: isOpen)
            }, ended: { translation, velocity in
                settle(open: SwipeRowMath.opens(translation: translation, velocity: velocity, wasOpen: isOpen))
            }))
            .accessibilityAction(named: label) { delete() }
    }

    private var bin: some View {
        Button {
            settle(open: false)
            delete()
        } label: {
            Image(systemName: "trash")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: SwipeRowMath.reveal)
                .frame(maxHeight: .infinity)
                .background(Color.red, in: .rect(cornerRadius: BWRadius.small))
        }
        .buttonStyle(.plain)
        .opacity(offset < 0 ? 1 : 0)
        .accessibilityHidden(true)
    }

    private func settle(open: Bool) {
        withAnimation(.snappy(duration: 0.25)) {
            isOpen = open
            offset = open ? -SwipeRowMath.reveal : 0
        }
    }
}
