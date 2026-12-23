import SwiftUI

extension EnvironmentValues {
    /// Whether the account reads grades in Font, else in the V scale.
    @Entry var prefersFontGrades = true
}

/// Hands the scale remembered for an instance to the views inside, also when it changes.
struct GradeScaleReader: ViewModifier {
    let instance: String?
    @State private var usesFont = true

    func body(content: Content) -> some View {
        content
            .environment(\.prefersFontGrades, usesFont)
            .onChange(of: instance, initial: true) { read() }
            .onReceive(NotificationCenter.default.publisher(for: .gradeScaleChanged)) { _ in read() }
    }

    private func read() {
        usesFont = instance.map { GradeScalePreference.prefersFont(instance: $0) } ?? true
    }
}
