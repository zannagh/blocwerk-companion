import SwiftUI

/// "Register a tablet" in the wall's kiosk card, as on the web: the six digits a kiosk tablet shows, approved for this
/// wall. The instance mints the tablet's key; nobody here sees it.
struct KioskPairingSection: View {
    let wallId: UUID
    /// Named in the question before a code is approved: the tablet joins this wall.
    let wallName: String

    @Environment(\.wallAdmin) private var service
    @State private var code = ""
    @State private var message: String?
    @State private var succeeded = false
    @State private var isBusy = false
    @State private var confirms = false

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.l) {
            Text(Self.blurb).bwFont(.small).foregroundStyle(.bwTextSecondary)
            Text(Self.keyNote).bwFont(.small).foregroundStyle(.bwTextSecondary)
            if let message {
                BWNotice(text: message, kind: succeeded ? .success : .danger)
                    .accessibilityAddTraits(.updatesFrequently)
            }
            VStack(alignment: .leading, spacing: BWSpace.s) {
                Text("Code from the tablet").bwFont(.secondary).foregroundStyle(.bwText)
                BWInputField(title: "000000", text: $code)
                    .keyboardType(.numberPad)
                    .textContentType(.oneTimeCode)
                    .onChange(of: code) { _, typed in code = String(typed.prefix(7)) }
            }
            Button(isBusy ? "Working..." : "Approve tablet") { confirms = true }
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                .disabled(isBusy || code.trimmingCharacters(in: .whitespaces).isEmpty)
        }
        .confirmationDialog(Self.question(wallName), isPresented: $confirms, titleVisibility: .visible) {
            Button("Approve tablet") { Task { await approve() } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The tablet with code \(code.trimmingCharacters(in: .whitespaces)) becomes this wall's kiosk.")
        }
    }

    private func approve() async {
        isBusy = true
        message = nil
        succeeded = false
        defer { isBusy = false }
        do {
            guard let service else {
                throw WallAdminError.notAvailable
            }
            try await service.approveKioskPairing(wallId, code: code.trimmingCharacters(in: .whitespaces))
            code = ""
            succeeded = true
            message = "Approved. The tablet is setting itself up now."
        } catch {
            message = (error as? WallAdminError)?.errorDescription ?? "Could not reach the instance. Check your connection and try again."
        }
        UIAccessibility.post(notification: .announcement, argument: message)
    }

    static func question(_ wallName: String) -> String {
        "Pair a tablet for \(wallName)?"
    }

    static let blurb = "Register a wall-mounted tablet without typing a key into it. On the tablet, open the sign-in page "
        + "and choose Register this device as a wall kiosk → pair with a code. It shows six digits and a QR code; either "
        + "scan the QR with your phone or type the digits here. Codes last 3 minutes."

    static let keyNote = "Approving mints this wall its own kiosk key for that one tablet, so it can be revoked on its own "
        + "later from the API key panel on the web. You never see or handle the key."
}
