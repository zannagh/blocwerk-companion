import SwiftUI

/// The account's picture from the instance, or its initials while there is none.
struct AccountAvatar: View {
    let account: Account?
    var size: CGFloat = 56
    /// Changes when the picture does while its address stays the same.
    var revision = 0

    @Environment(AuthStore.self) private var auth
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
                    .bwFont(.sectionTitle)
                    .foregroundStyle(.bwAccent)
            }
        }
        .frame(width: size, height: size)
        .clipShape(.circle)
        .overlay { Circle().strokeBorder(.bwBorder) }
        .accessibilityHidden(true)
        .task(id: "\(account?.avatarUrl ?? "")#\(revision)") {
            await load()
        }
    }

    private var initials: String {
        let words = (account?.displayName ?? "").split(separator: " ").prefix(2)
        let letters = words.compactMap(\.first).map(String.init).joined()
        return letters.isEmpty ? "?" : letters.uppercased()
    }

    private func load() async {
        guard let path = account?.avatarUrl, let client = auth.client else {
            image = nil
            return
        }
        image = (try? await client.avatar(at: path)).flatMap(UIImage.init(data:))
    }
}
