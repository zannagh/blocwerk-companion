import SwiftUI

/// A person's picture for this visit: the server's blurred or shared image, or the initials while there is none (no
/// handle, a 404). Held in memory only.
struct VisitorAvatar: View {
    let author: VisitorAuthor
    let boulderId: UUID
    let visitor: PublicVisitorAPI
    var size: CGFloat = 28

    @State private var image: UIImage?

    var body: some View {
        ZStack {
            Circle().fill(.bwAccentSoft)
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Text(initials)
                    .bwFont(.caption)
                    .foregroundStyle(.bwAccent)
            }
        }
        .frame(width: size, height: size)
        .clipShape(.circle)
        .accessibilityHidden(true)
        .task(id: author.avatarHandle) {
            guard let handle = author.avatarHandle else {
                image = nil
                return
            }
            image = await visitor.avatar(handle, on: boulderId).flatMap(UIImage.init(data:))
        }
    }

    private var initials: String {
        let letters = author.name.split(separator: " ").prefix(2).compactMap(\.first).map(String.init).joined()
        return letters.isEmpty ? "?" : letters.uppercased()
    }
}
