import SwiftUI

/// When the session began and how long it was.
struct PastSessionForm: View {
    let model: PastSessionModel

    @State private var typed = ""
    @FocusState private var isTyping: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xl) {
            DatePicker(
                "Start", selection: Binding(get: { model.start }, set: { model.pick(start: $0) }), in: ...Date.now)
                .bwFont(.button)
                .foregroundStyle(.bwTextHeading)
            Text("How long?")
                .bwFont(.button)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 88), spacing: BWSpace.m)], spacing: BWSpace.m) {
                ForEach(PastSessionModel.lengths, id: \.self) { length in
                    GradeButton(title: Self.title(of: length), isPicked: !model.isTyped && model.minutes == length) {
                        isTyping = false
                        model.pick(length: length)
                    }
                }
                GradeButton(title: "Other", isPicked: model.isTyped) {
                    typed = model.minutes.map(String.init) ?? ""
                    model.typeLength()
                    isTyping = true
                }
            }
            if model.isTyped {
                HStack(spacing: BWSpace.m) {
                    BWInputField(title: "Minutes", text: $typed)
                        .keyboardType(.numberPad)
                        .focused($isTyping)
                        .frame(width: 110)
                    Text("min").bwFont(.secondary).foregroundStyle(.bwTextSecondary)
                }
                .onChange(of: typed) { model.type(length: typed) }
            }
            if let error = model.error {
                BWNotice(text: error, kind: .danger)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .bwCard(padding: BWSpace.xxl)
        .disabled(model.isAdding)
        .task(id: model.day) { await model.boulders?.read(model.day) }
        if let boulders = model.boulders {
            PastBoulderPicker(model: boulders)
                .disabled(model.isAdding)
        }
        Button(model.isAdding ? "Adding..." : buttonTitle) {
            isTyping = false
            Task { await model.add() }
        }
        .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
        .disabled(model.isAdding || model.boulders?.isHolding == true)
    }

    private var buttonTitle: String {
        model.picks.isEmpty ? "Next: add climbs" : "Save with \(PastBoulderPicker.boulders(model.picks.count))"
    }

    private static func title(of minutes: Int) -> String {
        "\((Double(minutes) / 60).formatted(.number.precision(.fractionLength(0...1)))) h"
    }
}
