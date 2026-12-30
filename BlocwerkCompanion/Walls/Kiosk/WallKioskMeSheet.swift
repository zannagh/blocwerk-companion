import SwiftUI

/// What appearing on the tablet means, said before anything is sent, and the PIN. It closes once the instance has it.
struct WallKioskMeSheet: View {
    let model: WallKioskMeModel
    let role: WallRole?
    let service: (any WallAdminService)?

    @Environment(\.dismiss) private var dismiss
    @State private var usesPin: Bool
    @State private var pin = ""
    @State private var problem: String?
    /// Save was tapped here: only then is what came of it said here.
    @State private var hasTried = false

    init(model: WallKioskMeModel, role: WallRole?, service: (any WallAdminService)?) {
        self.model = model
        self.role = role
        self.service = service
        // Going without a PIN is a deliberate choice for whoever has one, or has rights that go along.
        _usesPin = State(initialValue: model.presence?.hasPin == true || Self.warning(for: role) != nil)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: BWSpace.xl) {
                Text("Use Kiosk mode on this wall")
                    .bwFont(.sectionTitle)
                    .foregroundStyle(.bwTextHeading)
                    .accessibilityAddTraits(.isHeader)
                Text(Self.meaning).bwFont(.secondary).foregroundStyle(.bwText)
                if let warning = Self.warning(for: role) {
                    BWNotice(text: warning, kind: .warning)
                }
                WallToggleRow(
                    title: "Protect my pick with a PIN",
                    hint: "With a PIN, only someone who knows it can pick you at the tablet.", isOn: usesPin, set: choosePin)
                if usesPin {
                    pinField
                }
                if let words = problem ?? unsaved {
                    BWNotice(text: words, kind: .danger)
                }
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: BWSpace.m) { buttons }
                    VStack(alignment: .leading, spacing: BWSpace.m) { buttons }
                }
            }
            .padding(BWSpace.xxxl)
            .disabled(model.isBusy)
        }
        .scrollDismissesKeyboard(.interactively)
        .presentationBackground(.bwBgSurface)
        .presentationDetents([.large])
        .interactiveDismissDisabled(model.isBusy)
    }

    private var pinField: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text("PIN (4–8 digits)").bwFont(.small).foregroundStyle(.bwTextSecondary).accessibilityHidden(true)
            BWInputField(title: "PIN", text: $pin, isSecure: true)
                .keyboardType(.numberPad)
                // Not a password: iOS must not offer to keep it as one.
                .textContentType(.oneTimeCode)
                .accessibilityLabel("PIN, 4 to 8 digits")
                .onChange(of: pin) { _, typed in pin = String(typed.prefix(8)) }
        }
    }

    @ViewBuilder
    private var buttons: some View {
        Button("Cancel") { dismiss() }
            .buttonStyle(BWSecondaryButtonStyle())
        Button(saveTitle, action: save)
            .buttonStyle(BWPrimaryButtonStyle())
    }

    private var saveTitle: String {
        if model.isBusy {
            return "Working..."
        }
        return model.presence?.appears == true ? "Save" : "Add me to the kiosk"
    }

    private var unsaved: String? {
        guard hasTried, let said = model.said, !said.isSaved else {
            return nil
        }
        return said.words
    }

    private func choosePin(_ on: Bool) {
        usesPin = on
        pin = ""
        problem = nil
    }

    private func save() {
        problem = nil
        if usesPin, !WallKioskMeModel.isPin(pin) {
            let words = "The PIN has to be 4 to 8 digits."
            problem = words
            AccessibilityNotification.Announcement(words).post()
            return
        }
        hasTried = true
        Task {
            await model.appear(service, pin: usesPin ? pin : nil)
            if model.said?.isSaved == true {
                dismiss()
            }
        }
    }

    static let meaning = "This wall's kiosk tablet will list your name. Anyone standing at it can pick you and act as you — "
        + "logging climbs, commenting, editing — until the kiosk session ends."

    /// Without a PIN the reader's rights go along; a role that could not be read is not taken for none.
    static func warning(for role: WallRole?) -> String? {
        let rights: String
        switch role {
        case .member, .guest: return nil
        case .admin: rights = "You have admin rights on this wall."
        case .moderator: rights = "You have moderator rights on this wall."
        case nil: rights = "You may have admin or moderator rights on this wall."
        }
        return "\(rights) Without a PIN, anyone at the tablet gets those rights too. You can still skip the PIN: just "
            + "switch it off."
    }
}
