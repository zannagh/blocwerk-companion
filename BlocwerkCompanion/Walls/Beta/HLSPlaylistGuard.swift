import Foundation

/// The key goes on every request of the asset, so before a ladder plays its playlists are read and every address in
/// them must be on the instance (same scheme, host and port). A playlist that points anywhere else is refused, and
/// the clip does not play.
enum HLSPlaylistGuard {
    enum Failure: Error, Equatable {
        case foreignAddress(String)
        case tooManyPlaylists
    }

    private static let maxPlaylists = 16

    /// Reads `master` and the playlists it names, breadth first, through `fetch` (signed by the caller).
    static func validate(master: URL, fetch: (URL) async throws -> String) async throws {
        var queue = [master]
        var seen: Set<URL> = [master]
        while !queue.isEmpty {
            let playlist = queue.removeFirst()
            for reference in references(in: try await fetch(playlist)) {
                guard let url = URL(string: reference, relativeTo: playlist)?.absoluteURL,
                      SameOriginRedirects.allows(from: master, to: url)
                else {
                    throw Failure.foreignAddress(reference)
                }
                if url.path().lowercased().hasSuffix(".m3u8"), seen.insert(url).inserted {
                    guard seen.count <= maxPlaylists else {
                        throw Failure.tooManyPlaylists
                    }
                    queue.append(url)
                }
            }
        }
    }

    /// The addresses a playlist holds: its URI lines and the `URI="…"` attributes of its tags.
    static func references(in playlist: String) -> [String] {
        var found: [String] = []
        for line in playlist.split(whereSeparator: \.isNewline) {
            let text = line.trimmingCharacters(in: .whitespaces)
            if text.isEmpty {
                continue
            }
            if !text.hasPrefix("#") {
                found.append(text)
            } else if let range = text.range(of: "URI=\"") {
                let rest = text[range.upperBound...]
                if let end = rest.firstIndex(of: "\"") {
                    found.append(String(rest[..<end]))
                }
            }
        }
        return found
    }
}
