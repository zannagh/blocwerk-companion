import SwiftUI

/// The grades of one scale to tap, then how it went, as the web's grade pad; under them the climb just logged, with Undo.
struct GradeLogCard: View {
    /// The buttons and what a tap on them brought, to be scrolled to.
    static let answer = "grade-log-answer"

    @State private var model: GradeLogModel
    /// Scrolls to `answer` once a grade is picked and after a tap: on a small iPhone, or with large text, it stands below
    /// the screen's edge. Where it is in view already, nothing moves.
    private let reveal: () -> Void
    /// Off while there is no session for the climb: a grade can be picked, not logged.
    private let canLog: Bool

    @Environment(TabBarState.self) private var bar
    @Environment(\.prefersFontGrades) private var prefersFont
    @Environment(\.dynamicTypeSize) private var typeSize

    init(service: any ActivityService, gymId: UUID?, queue: MarkQueue? = nil, reveal: @escaping () -> Void) {
        self.init(model: GradeLogModel(service: service, gymId: gymId, queue: queue), reveal: reveal)
    }

    init(model: GradeLogModel, canLog: Bool = true, reveal: @escaping () -> Void) {
        self.canLog = canLog
        self.reveal = reveal
        _model = State(initialValue: model)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xl) {
            head
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 54), spacing: BWSpace.m)], spacing: BWSpace.m) {
                ForEach(model.grades, id: \.self) { grade in
                    GradeButton(title: grade, isPicked: grade == model.choice.label) { model.pick(grade) }
                }
            }
            VStack(alignment: .leading, spacing: BWSpace.xl) {
                // Always there, so nothing moves when a grade is picked.
                AttemptBar(climb: model.choice.label ?? "the grade you pick") { type in
                    Task { await model.log(type) }
                }
                .disabled(model.choice.grade == nil || !canLog)
                .opacity(model.choice.grade == nil || !canLog ? 0.45 : 1)
                result
            }
            .id(Self.answer)
        }
        .disabled(model.isBusy)
        .frame(maxWidth: .infinity, alignment: .leading)
        .bwCard(padding: BWSpace.xxl)
        // Also when it appears: folded away, it heard nothing of a change.
        .onChange(of: prefersFont, initial: true) { _, font in model.follow(font: font) }
        .onChange(of: model.choice.grade) { _, grade in
            if grade != nil {
                bringIntoView()
            }
        }
        .onChange(of: model.error) { _, error in announce(error) }
        .onChange(of: model.last) { announce(model.lastLogged) }
        .onChange(of: model.kept) { announce(model.kept == nil ? nil : model.said) }
    }

    private var head: some View {
        HStack(spacing: BWSpace.l) {
            Text(model.isBusy ? "Saving..." : model.choice.grade == nil ? "Which grade?" : "How did it go?")
                .lineLimit(1)
                .minimumScaleFactor(0.5)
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

    @ViewBuilder
    private var result: some View {
        if let error = model.error {
            BWNotice(text: error, kind: .danger)
        }
        if let said = model.said {
            // With the largest text the sentence needs the whole width.
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: BWSpace.m))
                : AnyLayout(HStackLayout(spacing: BWSpace.m))
            layout {
                Text(said)
                    .bwFont(.secondary)
                    .foregroundStyle(.bwText)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if model.canUndo {
                    Button("Undo") { Task { await model.undo() } }
                        .buttonStyle(BWSecondaryButtonStyle(compact: true))
                        .accessibilityLabel(model.undoLabel)
                }
            }
        }
    }

    private func announce(_ text: String?) {
        guard let text else {
            return
        }
        AccessibilityNotification.Announcement(text).post()
        bringIntoView()
    }

    /// Once it is laid out.
    private func bringIntoView() {
        Task { withAnimation { reveal() } }
    }
}
