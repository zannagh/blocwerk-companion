import SwiftUI

/// Under My Walls, as the offline client's footer: how many walls this iPhone can show offline, and a way to forget
/// them.
struct SavedFooter: View {
    let count: Int
    let clear: () -> Void

    @State private var confirms = false

    var body: some View {
        VStack(spacing: BWSpace.m) {
            HStack(spacing: BWSpace.m) {
                Label(text, systemImage: "arrow.down.circle")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                Spacer(minLength: 0)
                if count > 0 {
                    Button("Clear offline data") { confirms = true }
                        .bwFont(.small)
                        .foregroundStyle(.bwAccent)
                }
            }
        }
        .padding(.top, BWSpace.m)
        .confirmationDialog("Clear offline data?", isPresented: $confirms, titleVisibility: .visible) {
            Button("Clear", role: .destructive, action: clear)
        } message: {
            Text("The walls of this instance will load again from the network.")
        }
    }

    private var text: String {
        switch count {
        case 0: "Nothing saved on this iPhone"
        case 1: "1 wall saved on this iPhone"
        default: "\(count) walls saved on this iPhone"
        }
    }
}
