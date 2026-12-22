import SwiftUI

/// "Delete them and start", for photos that are not known to be the reader's: asks first and names the wall.
struct DeleteWaitingPhotosButton: View {
    let wallName: String?
    let delete: () -> Void

    @State private var asks = false

    var body: some View {
        Button("Delete them and start") { asks = true }
            .buttonStyle(BWDangerButtonStyle())
            .confirmationDialog(Self.title(wallName: wallName), isPresented: $asks, titleVisibility: .visible) {
                Button("Delete the photos", role: .destructive, action: delete)
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("They were not sent yet and are only on this device. This cannot be undone.")
            }
    }

    static func title(wallName: String?) -> String {
        guard let wallName, !wallName.isEmpty else {
            return "Delete the waiting photos of this wall?"
        }
        return "Delete the waiting photos of “\(wallName)”?"
    }
}
