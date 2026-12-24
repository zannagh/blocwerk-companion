import SwiftUI

/// The picked hold: its cut-out, what it is, and what can be done with it. "More" shows hand or foot, colour, size (a
/// circle only) and the kickboard.
struct HoldEditorCard: View {
    let hold: EditedHold
    let session: HoldEditorSession
    let photo: UIImage

    private var model: HoldEditorModel {
        session.model
    }

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.l) {
            header
            actions
            if session.showsMore {
                more
            }
        }
    }

    private var header: some View {
        HStack(spacing: BWSpace.l) {
            HoldCutOut(hold: hold, photo: photo)
            VStack(alignment: .leading, spacing: BWSpace.xxs) {
                Text(HoldEditorText.title(hold)).bwFont(.secondary).foregroundStyle(.bwTextHeading)
                if hold.colorStillProposed {
                    Text("Colour proposed").bwFont(.small).foregroundStyle(.bwTextSecondary)
                }
            }
            .accessibilityElement(children: .combine)
            Spacer()
            Button { model.selectedId = nil } label: {
                Image(systemName: "xmark").frame(minWidth: 44, minHeight: 44).contentShape(.rect)
            }
            .foregroundStyle(.bwTextSecondary)
            .accessibilityLabel("Let go of this hold")
        }
    }

    private var actions: some View {
        FlowRow(spacing: BWSpace.m) {
            if !hold.isNew {
                let isMarked = model.marked.contains(hold.id)
                Button("Changed", systemImage: isMarked ? "checkmark" : "exclamationmark.arrow.circlepath") {
                    model.toggleMarked(hold.id)
                }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
                .accessibilityAddTraits(isMarked ? .isSelected : [])
            }
            Button("Remove", role: .destructive) { model.delete(hold.id) }
                .buttonStyle(BWDangerButtonStyle(compact: true))
            Button(session.showsMore ? "Less" : "More") { session.showsMore.toggle() }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
        }
    }

    private var more: some View {
        VStack(alignment: .leading, spacing: BWSpace.l) {
            Picker("Kind", selection: binding(\.category)) {
                Text("Hand").tag("Hand")
                Text("Foot").tag("Foot")
            }
            .pickerStyle(.segmented)
            FlowRow(spacing: BWSpace.xs) {
                HoldSwatches(selected: HoldPaint(color: hold.color)) { session.paintHold(hold.id, $0) }
            }
            if hold.shapePoints == nil {
                Text("Size").bwFont(.secondary).foregroundStyle(.bwText)
                Slider(value: binding(\.radius), in: 0.004...0.08) { isPulling in
                    if isPulling {
                        model.beginStep()
                    } else {
                        model.endStep()
                    }
                }
                // Gone while a finger is still on it: its step ends too, or later edits would join it.
                .onDisappear { model.endStep() }
                .accessibilityLabel("Size")
                .accessibilityValue("\(Int((hold.radius * 1_000).rounded())) per mille of the photo width")
            }
            if hold.shapePoints != nil {
                Text("This hold has an outline; it moves with the hold. Reshape it in the web's hold editor.")
                    .bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            // An added hold gets its kickboard once it is saved (the add does not carry it).
            if !hold.isNew {
                Toggle("On the kickboard", isOn: binding(\.isOnKickboard)).bwFont(.secondary)
            }
        }
    }

    private func binding<Value>(_ key: WritableKeyPath<EditedHold, Value>) -> Binding<Value> {
        Binding(get: { hold[keyPath: key] }, set: { value in model.change(hold.id) { $0[keyPath: key] = value } })
    }
}
