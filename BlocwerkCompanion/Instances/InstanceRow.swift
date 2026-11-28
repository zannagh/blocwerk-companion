import SwiftUI

/// One instance in Settings: tap to make it active; the trailing button signs out of it (a preset)
/// or removes it (an address added by hand).
struct InstanceRow: View {
    let instance: URL
    let isActive: Bool
    let isSignedIn: Bool
    let isPreset: Bool
    let activate: () -> Void
    let remove: () -> Void

    var body: some View {
        HStack(spacing: BWSpace.xl) {
            Button(action: activate) {
                HStack(spacing: BWSpace.l) {
                    Image(systemName: isActive ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(isActive ? Color.bwAccent : .bwTextSecondary)
                    VStack(alignment: .leading, spacing: BWSpace.xxs) {
                        Text(instance.host() ?? instance.absoluteString)
                            .bwFont(.body)
                            .foregroundStyle(.bwText)
                        Text(isSignedIn ? "Signed in" : "Not signed in")
                            .bwFont(.caption)
                            .foregroundStyle(.bwTextSecondary)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(isActive ? .isSelected : [])
            if !isPreset || isSignedIn {
                Button(isPreset ? "Sign out" : "Remove", action: remove)
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
        }
        .frame(minHeight: 44)
    }
}
