import Foundation

/// A person as the server names them to a visitor: the pseudonym or the shared name, `hidden` when it is a pseudonym.
struct VisitorAuthor: Decodable, Equatable, Sendable {
    let name: String
    let hidden: Bool
    /// The handle of this visit's picture; missing when the person has none.
    let avatarHandle: String?
}

/// A clip a visitor may watch: only people who share their info are listed.
struct VisitorClip: Decodable, Equatable, Identifiable, Sendable {
    let id: UUID
    let author: VisitorAuthor
    let hasThumbnail: Bool
}

/// The reads a visitor makes beyond the wall's documents: comments, clips and pictures of one boulder, each through a
/// visit. One of these is made each time a boulder is opened (`PublicWallDataSource.makeVisitor`), so a visit is new on
/// every opening and is never kept from one to the next; it is renewed only if it expires while the boulder stays open. Every answer is no-store, so nothing here is written to disk. A read that gets no answer (the wall is not
/// public now, public walls are off, the server is busy twice) returns nil, and the section is not shown.
struct PublicVisitorAPI: Sendable {
    let client: APIClient
    let wallId: UUID
    let videos: PublicVideoAllowList
    var now: @Sendable () -> Date = { Date() }
    /// How long a 429 may make a read wait.
    var longestWait: TimeInterval = 30

    private let visits = PublicVisits()

    init(client: APIClient, wallId: UUID, videos: PublicVideoAllowList, now: @escaping @Sendable () -> Date = { Date() }) {
        self.client = client
        self.wallId = wallId
        self.videos = videos
        self.now = now
    }

    /// The wall's people as this one answer names them; nil also from an instance older than the route.
    func wall() async -> VisitorWall? {
        await answer("\(Self.wall(wallId))/visitor")
    }

    /// What people wrote and did on a boulder; nil also from an instance older than the route.
    func people(on boulder: UUID) async -> VisitorBoulder? {
        await answer("\(Self.wall(wallId))/boulders/\(WallPaths.id(boulder))/visitor")
    }

    private func answer<Answer: Decodable>(_ path: String) async -> Answer? {
        await get(path).flatMap { try? DocumentDecoder.decode(Answer.self, from: $0) }
    }

    func comments(on boulder: UUID) async -> [VisitorComment]? {
        await list("comments", on: boulder)
    }

    func clips(on boulder: UUID) async -> [VisitorClip]? {
        let clips: [VisitorClip]? = await list("videos", on: boulder)
        videos.allow((clips ?? []).map(\.id))
        return clips
    }

    func avatar(_ handle: String, on boulder: UUID) async -> Data? {
        guard let token = await token(for: boulder) else {
            return nil
        }
        return await get("\(Self.wall(wallId))/visits/\(token)/avatars/\(handle)")
    }

    func poster(of clip: VisitorClip) async -> Data? {
        guard clip.hasThumbnail, videos.contains(clip.id) else {
            return nil
        }
        return await get("/api/beta-videos/\(WallPaths.id(clip.id))/thumbnail")
    }

    /// The clip's address, checked by the visitor rules: no account header. The app stores no sign-in cookie, so there is
    /// none to send; the account's session is not touched.
    func playback(of clip: VisitorClip) async -> BetaPlayback? {
        let url = APIClient.url(for: "/api/beta-videos/\(WallPaths.id(clip.id))", on: client.baseURL)
        guard videos.contains(clip.id),
              let allowed = try? await client.authorizer.authorize(URLRequest(url: url))
        else {
            return nil
        }
        return BetaPlayback(url: allowed.url ?? url, headers: [:], usesLadder: false)
    }

    /// When this opening's visit stops opening anything, or nil while there is none.
    func expiry(of boulder: UUID) async -> Date? {
        await visits.expiry(of: boulder)
    }

    private static func wall(_ id: UUID) -> String {
        "/api/walls/\(WallPaths.id(id))"
    }

    private func list<Item: Decodable>(_ kind: String, on boulder: UUID) async -> [Item]? {
        guard let token = await token(for: boulder),
              let data = await get("\(Self.wall(wallId))/visits/\(token)/boulders/\(WallPaths.id(boulder))/\(kind)")
        else {
            return nil
        }
        return try? DocumentDecoder.decode([Item].self, from: data)
    }

    /// The visit's text, as one path segment. Text with anything but URL-safe characters is not used.
    private func token(for boulder: UUID) async -> String? {
        let path = "\(Self.wall(wallId))/boulders/\(WallPaths.id(boulder))/visit"
        let visit = await visits.visit(for: boulder, now: now()) {
            guard let data = await get(path) else {
                return nil
            }
            return try? DocumentDecoder.decode(PublicVisit.self, from: data)
        }
        guard let text = visit?.visit, !text.isEmpty, text.allSatisfy(Self.isSafe) else {
            return nil
        }
        return text
    }

    private static func isSafe(_ character: Character) -> Bool {
        character.isASCII && (character.isLetter || character.isNumber || "-_.~=".contains(character))
    }

    /// The body of a 200; a 429 is waited out once; every other answer is nothing.
    private func get(_ path: String, retried: Bool = false) async -> Data? {
        guard let (data, http) = try? await client.response(path, method: "GET") else {
            return nil
        }
        if http.statusCode == 429, !retried {
            let seconds = http.value(forHTTPHeaderField: "Retry-After").flatMap(Double.init) ?? 1
            try? await Task.sleep(for: .seconds(min(max(seconds, 0), longestWait)))
            return await get(path, retried: true)
        }
        return http.statusCode == 200 ? data : nil
    }
}
