import SwiftUI

/// "Change day or length" under a session added afterwards, as the quiet link of the design; the sheet opens from the
/// page. Nothing where the instance cannot do it.
struct ChangeSessionTimeButton: View {
    let target: SessionTimeTarget

    @Environment(\.changeSessionTime) private var change

    var body: some View {
        if let change {
            Button("Change day or length") { change(target) }
                .bwFont(.button)
                .foregroundStyle(.bwAccent)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(.rect)
                .buttonStyle(.plain)
        }
    }
}
