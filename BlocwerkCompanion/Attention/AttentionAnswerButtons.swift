import SwiftUI

/// The answers the app gives itself, with the website's words.
struct AttentionAnswerButtons: View {
    let entry: AttentionEntry
    let answer: (AttentionAnswer) -> Void

    @Environment(\.prefersFontGrades) private var usesFont
    @State private var showsMore = false
    @State private var asksBlock = false

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            row {
                if let grade = entry.disputedQuestion {
                    primary("Move to \(labels(grade).move)", .moveGrade)
                    secondary("Keep \(labels(grade).set)", .keepGrade)
                } else {
                    primary("Approve as member", .approve)
                    secondary("Decline", .decline)
                    Button(showsMore ? "Less" : "More") { showsMore.toggle() }
                        .buttonStyle(BWSecondaryButtonStyle(compact: true))
                        .accessibilityLabel(showsMore ? "Fewer answers" : "More answers for \(entry.title)")
                }
            }
            if showsMore {
                row {
                    secondary("Approve as guest", .approveAsGuest)
                    Button("Decline and block") { asksBlock = true }
                        .buttonStyle(BWDangerButtonStyle(compact: true))
                }
            }
        }
        .confirmationDialog(
            "Decline this request and block this account from asking this wall again?", isPresented: $asksBlock,
            titleVisibility: .visible
        ) {
            Button("Decline and block", role: .destructive) { answer(.declineAndBlock) }
        }
    }

    /// Two Font grades can read the same in V: then the new one is named in Font, as on the website.
    private func labels(_ grade: AttentionGrade) -> (set: String, move: String) {
        let set = GradeScale.label(grade.setGrade, usesFont: usesFont)
        let move = GradeScale.label(grade.moveTo, usesFont: usesFont)
        return (set, move == set ? grade.moveTo : move)
    }

    private func row(@ViewBuilder _ buttons: () -> some View) -> some View {
        let content = buttons()
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: BWSpace.m) { content }
            VStack(alignment: .leading, spacing: BWSpace.m) { content }
        }
    }

    private func primary(_ title: String, _ value: AttentionAnswer) -> some View {
        Button(title) { answer(value) }
            .buttonStyle(BWPrimaryButtonStyle(compact: true))
            .accessibilityLabel("\(title): \(entry.title)")
    }

    private func secondary(_ title: String, _ value: AttentionAnswer) -> some View {
        Button(title) { answer(value) }
            .buttonStyle(BWSecondaryButtonStyle(compact: true))
            .accessibilityLabel("\(title): \(entry.title)")
    }
}
