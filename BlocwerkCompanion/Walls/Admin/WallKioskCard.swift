import SwiftUI

/// The wall tablet's registration and its switches, with the web's warnings.
struct WallKioskCard: View {
    let wallId: UUID
    let settings: WallSettings
    let change: (WallSettingsChange) -> Void
    let setScanView: @MainActor (Bool) async -> WallScanViewSaid

    var body: some View {
        BWCard(title: "Kiosk tablet") {
            KioskPairingSection(wallId: wallId, wallName: settings.name)
            WallToggleRow(
                title: "Let this wall's tablet set boulders without signing in",
                hint: "Boulders set that way are credited to a placeholder unless a setter is picked. Anyone with "
                    + "physical access to the tablet can do this, so leave it off unless the tablet is somewhere you're "
                    + "happy with that.",
                isOn: settings.allowAnonymousKiosk
            ) { change(WallSettingsChange(allowAnonymousKiosk: $0)) }
            WallToggleRow(
                title: "Keyboard shortcuts on the tablet",
                hint: "Anyone with a keyboard at the tablet can drive the editing shortcuts, including the key that "
                    + "deletes a hold. A running tablet picks the change up when it reloads.",
                isOn: settings.allowKioskKeyboardShortcuts
            ) { change(WallSettingsChange(allowKioskKeyboardShortcuts: $0)) }
            if let shown = settings.showScanViewOnKiosk {
                WallScanViewRow(isOn: shown, set: setScanView)
            }
        }
    }
}
