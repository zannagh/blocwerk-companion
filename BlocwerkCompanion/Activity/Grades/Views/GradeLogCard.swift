import SwiftUI

/// The grades of one scale to tap, then how it went, as the web's grade pad; under them the climb just logged, with Undo.
struct GradeLogCard: View {
    @State private var model: GradeLogModel

    @Environment(TabBarState.self) private var bar
    @Environment(\.prefersFontGrades) private var prefersFont

    init(service: any ActivityService, gymId: UUID?) {
        _model = State(initialValue: GradeLogModel(service: service, gymId: gymId))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xl) {
            head
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 56), spacing: BWSpace.m)], spacing: BWSpace.m) {
                ForEach(model.grades, id: \.self, content: gradeButton)
            }
            // Always there, so nothing moves when a grade is picked.
            AttemptBar(climb: model.choice.label ?? "the grade you pick") { type in
                Task { await model.log(type) }
            }
            .disabled(model.choice.grade == nil)
            .opacity(model.choice.grade == nil ? 0.45 : 1)
            result
        }
        .disabled(model.isBusy)
        .frame(maxWidth: .infinity, alignment: .leading)
        .bwCard(padding: BWSpace.xxl)
        .onChange(of: prefersFont) { _, font in model.follow(font: font) }
        .onChange(of: model.error) { _, error in announce(error) }
        .onChange(of: model.last) { announce(model.lastLogged) }
    }

    private var head: some View {
        HStack(spacing: BWSpace.l) {
            Text(model.isBusy ? "Saving..." : model.choice.grade == nil ? "Which grade?" : "How did it go?")
                .lineLimit(1)
                .bwFont(.button)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            Picker("Grade scale", selection: Binding(get: { model.choice.usesFont }, set: { font in
                Task {
                    await model.show(font: font)
                    bar.dropReads()
                }
            })) {
                Text("Font").tag(true)
                Text("V").tag(false)
            }
            .pickerStyle(.segmented)
            .frame(width: 104)
        }
    }

    private func gradeButton(_ grade: String) -> some View {
        let isPicked = grade == model.choice.label
        let shape = RoundedRectangle(cornerRadius: BWRadius.md)
        return Button { model.pick(grade) } label: {
            Text(grade)
                .bwFont(.button)
                .foregroundStyle(isPicked ? .bwTextHeading : .bwText)
                .frame(maxWidth: .infinity, minHeight: 46)
                .background(isPicked ? Color.bwAccentSoft : .bwBgSurface, in: shape)
                .overlay { shape.strokeBorder(isPicked ? Color.bwAccent : .bwBorder, lineWidth: isPicked ? 2 : 1) }
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isPicked ? .isSelected : [])
    }

    @ViewBuilder
    private var result: some View {
        if let error = model.error {
            BWNotice(text: error, kind: .danger)
        }
        if let logged = model.lastLogged {
            HStack(spacing: BWSpace.m) {
                Text(logged)
                    .bwFont(.secondary)
                    .foregroundStyle(.bwText)
                Spacer(minLength: 0)
                Button("Undo") { Task { await model.undo() } }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    .accessibilityLabel("Undo \(logged)")
            }
        }
    }

    private func announce(_ text: String?) {
        if let text {
            AccessibilityNotification.Announcement(text).post()
        }
    }
}
