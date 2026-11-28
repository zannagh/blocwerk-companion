import Foundation

/// Debug builds only: launch arguments that open a screen directly, for headless screenshots.
/// `-bwInitialTab walls|activity|tools|profile`, `-bwOpenTool wall-scan`, `-bwOpenSettings YES`,
/// `-bwAuthStub signedIn|signedOut|confirming|signingIn` (a sample account or link, without
/// Keychain or network), `-bwWallFixtures YES` (walls from the captured fixtures), `-bwOpenWall <id>`,
/// `-bwOpenBoulder <id>`, `-bwShowAllHolds YES`, `-bwQueueSample YES` (writes waiting for the opened boulder),
/// `-bwScrollToBottom YES` (the boulder page opens at its end),
/// `-bwFixturesOffline YES` (the fixtures read as saved two hours
/// ago) and `-bwWallPage activity|members|overview|boulders|details`.
enum DebugLaunch {
    static var tab: AppTab? {
        #if DEBUG
        let wanted = UserDefaults.standard.string(forKey: "bwInitialTab")
        return AppTab.allCases.first { $0.title.lowercased() == wanted }
        #else
        nil
        #endif
    }

    static var tool: AppTool? {
        #if DEBUG
        let wanted = UserDefaults.standard.string(forKey: "bwOpenTool")
        return AppTool.allCases.first { $0.rawValue == wanted }
        #else
        nil
        #endif
    }

    static var opensSettings: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwOpenSettings")
        #else
        false
        #endif
    }

    static var authStub: AuthState? {
        #if DEBUG
        switch UserDefaults.standard.string(forKey: "bwAuthStub") {
        case "signedIn": .signedIn(.sample)
        case "signedOut": .signedOut
        case "confirming": .confirming
        case "signingIn": .signingIn
        default: nil
        }
        #else
        nil
        #endif
    }

    static var usesWallFixtures: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwWallFixtures")
        #else
        false
        #endif
    }

    /// The wall, then the boulder on it, to open on the Walls tab.
    static var wallRoutes: [WallRoute] {
        #if DEBUG
        let defaults = UserDefaults.standard
        guard let wall = defaults.string(forKey: "bwOpenWall").flatMap(UUID.init(uuidString:)) else {
            return []
        }
        guard let boulder = defaults.string(forKey: "bwOpenBoulder").flatMap(UUID.init(uuidString:)) else {
            return [.wall(wall)]
        }
        return [.wall(wall), .boulder(wallId: wall, boulderId: boulder)]
        #else
        []
        #endif
    }

    static var showsAllHolds: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwShowAllHolds")
        #else
        false
        #endif
    }

    /// The wall page's pager page to open on.
    static var wallPage: WallPage? {
        #if DEBUG
        UserDefaults.standard.string(forKey: "bwWallPage").flatMap(WallPage.init(rawValue:))
        #else
        nil
        #endif
    }

    static var fixturesSavedAt: Date? {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwFixturesOffline") ? Date.now.addingTimeInterval(-7_200) : nil
        #else
        nil
        #endif
    }

    /// Writes for the opened boulder that wait in the fixtures' queue (they are never sent).
    static var queueSample: [QueuedMark] {
        #if DEBUG
        guard UserDefaults.standard.bool(forKey: "bwQueueSample"),
              case .boulder(let wallId, let boulderId)? = wallRoutes.last
        else {
            return []
        }
        let actions: [MarkAction] = [
            .logAttempt(type: .send, requestId: UUID(), at: .now), .setFavorite(true), .setRating(stars: 4),
            .addComment(text: "The heel on the second panel makes it.", requestId: UUID()),
        ]
        return actions.map { QueuedMark(wallId: wallId, boulderId: boulderId, action: $0) }
        #else
        []
        #endif
    }

    static var scrollsToBottom: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwScrollToBottom")
        #else
        false
        #endif
    }
}
