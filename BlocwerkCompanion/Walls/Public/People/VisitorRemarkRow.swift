import SwiftUI

/// A comment with its text, as a visitor reads it: name, day and words, no picture of the person.
struct VisitorRemarkRow: View {
    let remark: VisitorRemark

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            // With the largest text the day goes below the name, or it breaks in its middle.
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: BWSpace.xs))
                : AnyLayout(HStackLayout(spacing: BWSpace.m))
            layout {
                HStack(spacing: BWSpace.m) {
                    // The circle has one size, so its letter must not grow out of it.
                    AuthorAvatar(id: nil, name: remark.name, avatarUrl: nil)
                        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                    Text(remark.name)
                        .bwFont(.button)
                        .foregroundStyle(.bwTextHeading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(VisitorNote.day(remark.on))
                    .bwFont(.caption)
                    .foregroundStyle(.bwTextSecondary)
            }
            Text(verbatim: remark.text)
                .bwFont(.body)
                .foregroundStyle(.bwText)
        }
        .padding(BWSpace.xl)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.card))
        .overlay { RoundedRectangle(cornerRadius: BWRadius.card).strokeBorder(.bwBorderLight) }
        .accessibilityElement(children: .combine)
    }
}
