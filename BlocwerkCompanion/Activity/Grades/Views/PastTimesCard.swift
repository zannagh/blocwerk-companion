import SwiftUI

/// When the session began and how long it was, with what is wrong with it.
struct PastTimesCard: View {
    let model: PastSessionModel
    var isTyping: FocusState<Bool>.Binding

    @State private var typed = ""

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xl) {
            DatePicker(
                "Start", selection: Binding(get: { model.start }, set: { model.pick(start: $0) }), in: MoveClimbModel.earliest...Date.now)
                .bwFont(.button)
                .foregroundStyle(.bwTextHeading)
            Text("How long?")
                .bwFont(.button)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 88), spacing: BWSpace.m)], spacing: BWSpace.m) {
                ForEach(PastSessionModel.lengths, id: \.self) { length in
                    GradeButton(title: Self.title(of: length), isPicked: !model.isTyped && model.minutes == length) {
                        isTyping.wrappedValue = false
                        model.pick(length: length)
                    }
                }
                GradeButton(title: "Other", isPicked: model.isTyped) {
                    typed = model.minutes.map(String.init) ?? ""
                    model.typeLength()
                    isTyping.wrappedValue = true
                }
            }
            if model.isTyped {
                HStack(spacing: BWSpace.m) {
                    BWInputField(title: "Minutes", text: $typed)
                        .keyboardType(.numberPad)
                        .focused(isTyping)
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
    }

    private static func title(of minutes: Int) -> String {
        "\((Double(minutes) / 60).formatted(.number.precision(.fractionLength(0...1)))) h"
    }
}
