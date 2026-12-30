import SwiftUI

/// Where the gym is, and the way there.
struct GymAddressCard: View {
    let name: String
    let address: String

    var body: some View {
        if !address.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            HStack(alignment: .top, spacing: BWSpace.l) {
                Image(systemName: "mappin.and.ellipse").foregroundStyle(.bwTextSecondary).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 0) {
                    Text(address).bwFont(.secondary).foregroundStyle(.bwText).textSelection(.enabled)
                    if let way = Self.way(to: name, at: address) {
                        Link("Show the way", destination: way)
                            .bwFont(.button)
                            .foregroundStyle(.bwAccent)
                            .frame(minHeight: 44)
                    }
                }
                Spacer(minLength: 0)
            }
            .bwCard(padding: BWSpace.xl)
        }
    }

    /// As on the web page. Only the gym's own name and address go into the link.
    static func way(to name: String, at address: String) -> URL? {
        var link = URLComponents(string: "https://www.google.com/maps/dir/")
        link?.queryItems = [URLQueryItem(name: "api", value: "1"), URLQueryItem(name: "destination", value: "\(name), \(address)")]
        return link?.url
    }
}
