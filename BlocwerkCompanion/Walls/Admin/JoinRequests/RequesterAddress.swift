import SwiftUI
import UIKit

/// The address of somebody who asks to join, for the wall's admins: to read, select and copy.
struct RequesterAddress: View {
    let email: String
    let isConfirmed: Bool
    /// Whose it is, for VoiceOver.
    let name: String

    @State private var copied = false

    var body: some View {
        // Beside each other where the whole address fits on its line, else below, so that it is never cut off.
        ViewThatFits(in: .horizontal) {
            HStack(spacing: BWSpace.m) {
                address
                copy
            }
            VStack(alignment: .leading, spacing: BWSpace.xs) {
                address
                copy
            }
        }
    }

    private var address: some View {
        VStack(alignment: .leading, spacing: BWSpace.xs) {
            Text(email)
                .bwFont(.secondary)
                .foregroundStyle(.bwText)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
            if !isConfirmed {
                BWBadge(text: "not confirmed", kind: .warning)
            }
        }
    }

    private var copy: some View {
        Button {
            UIPasteboard.general.string = email
            copied = true
            AccessibilityNotification.Announcement("Address copied").post()
        } label: {
            Label(copied ? "Copied" : "Copy", systemImage: copied ? "checkmark" : "doc.on.doc")
                .bwFont(.small)
                .foregroundStyle(.bwAccent)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(copied ? "Address copied" : "Copy the address of \(name)")
    }
}
