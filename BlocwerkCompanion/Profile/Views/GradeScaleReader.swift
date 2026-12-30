import SwiftUI

extension EnvironmentValues {
    /// Whether the account reads grades in Font, else in the V scale.
    @Entry var prefersFontGrades = true
    /// Whether a gym's own levels are shown by name, else as grades in that scale.
    @Entry var seesGymLevels = true

    /// Both, as a gym's boulders are read.
    var gradeReader: GradeReader {
        GradeReader(usesFont: prefersFontGrades, seesLevels: seesGymLevels)
    }
}

/// Hands the scale remembered for an instance to the views inside, also when it changes.
struct GradeScaleReader: ViewModifier {
    let instance: String?
    var isSignedIn = true
    @State private var usesFont = true
    @State private var seesLevels = true

    func body(content: Content) -> some View {
        content
            .environment(\.prefersFontGrades, usesFont)
            .environment(\.seesGymLevels, seesLevels)
            .onChange(of: instance, initial: true) { read() }
            .onChange(of: isSignedIn) { read() }
            .onReceive(NotificationCenter.default.publisher(for: .gradeScaleChanged)) { _ in read() }
    }

    private func read() {
        usesFont = instance.map { GradeScalePreference.prefersFont(instance: $0) } ?? true
        seesLevels = GradeScalePreference.seesLevels(instance: instance, isSignedIn: isSignedIn)
    }
}
