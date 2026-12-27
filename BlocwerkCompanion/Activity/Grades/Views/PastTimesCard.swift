import SwiftUI

/// When the session began and how long it was, with what is wrong with it.
struct PastTimesCard: View {
    let model: PastSessionModel
    var isTyping: FocusState<Bool>.Binding

    @State private var typed = ""

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xl) {
            startRow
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

    /// "Start" and "Thu 24 Dec, 19:25" in the app's own words; the picker lies invisibly over the text and opens on a tap.
    private var startRow: some View {
        HStack {
            Text("Start")
            Spacer()
            Text(
                ActivityFormat.formatted(model.start, "EEE d MMM, HH:mm", in: model.timeZone))
                .padding(.horizontal, BWSpace.m)
                .padding(.vertical, BWSpace.s)
                .background(.bwBg, in: .rect(cornerRadius: BWSpace.m))
                .overlay {
                    DatePicker(
                        "Start", selection: Binding(get: { model.start }, set: { model.pick(start: $0) }),
                        in: MoveClimbModel.earliest...Date.now
                    )
                    .labelsHidden()
                    .environment(\.timeZone, model.timeZone)
                    .colorMultiply(.clear)
                }
        }
        .bwFont(.button)
        .foregroundStyle(.bwTextHeading)
        .accessibilityElement(children: .contain)
    }

    private static func title(of minutes: Int) -> String {
        minutes % 60 == 0 ? "\(minutes / 60)h" : ActivityFormat.minutes(Double(minutes))
    }
}
