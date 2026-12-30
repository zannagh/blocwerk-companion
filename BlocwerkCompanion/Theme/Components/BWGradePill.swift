import SwiftUI

/// A boulder's grade: an accent pill on a row, a rounded badge by a title.
struct BWGradePill: View {
    let grade: String
    var isBadge = false
    /// The text is a gym's level, not a grade.
    var isLevel = false

    var body: some View {
        Text(grade)
            .bwFont(isBadge ? .sectionTitle : .gradePill)
            .foregroundStyle(.bwOnAccent)
            .padding(.vertical, BWSpace.xs)
            .padding(.horizontal, isBadge ? BWSpace.l : BWSpace.xl)
            .background(.bwAccentFill, in: isBadge ? AnyShape(.rect(cornerRadius: BWRadius.sm)) : AnyShape(.capsule))
            .accessibilityLabel("\(isLevel ? "Level" : "Grade") \(grade)")
    }
}
