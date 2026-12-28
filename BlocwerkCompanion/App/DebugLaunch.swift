import Foundation

/// Debug builds only: launch arguments that open a screen directly, for headless screenshots.
/// `-bwOpenAdmin settings|scan|panels|danger|holds|border` opens a wall admin page on the opened wall.
/// `-bwInitialTab walls|activity|tools|profile`, `-bwOpenTool wall-scan`, `-bwOpenSettings YES`,
/// `-bwAuthStub signedIn|signedOut|confirming|signingIn` (a sample account or link, without
/// Keychain or network), `-bwWallFixtures YES` (walls from the captured fixtures), `-bwOpenWall <id>`,
/// `-bwOpenBoulder <id>`, `-bwShowAllHolds YES`, `-bwQueueSample YES` (writes waiting for the opened boulder),
/// `-bwScrollToBottom YES` (the boulder page opens at its end), `-bwOpenSetter new|variant|revise` (on the opened
/// wall, the variant and revise of the opened boulder), `-bwSetterTapFirst YES` (the role menu on a hold), `-bwOpen3D YES` (then the 3D view),
/// `-bwFixturesOffline YES` (the fixtures read as saved two hours
/// ago) and `-bwWallPage activity|members|overview|boulders|details`.
/// Profile: `-bwProfileFixtures YES`, `-bwProfileSection app|account|topLogger`, `-bwExpandNotifications YES`.
/// Uploads: `-bwUploadSample YES`. Sign-in: `-bwPasswordSignIn credentials|code|error` (with `-bwAuthStub signedOut`).
/// Activity: `-bwActivityFixtures YES`, `-bwActivitySession YES`, `-bwActivityPage overview|list`, `-bwOpenActivity <id>`, `-bwOpenTraining hangboard|pullups`,
/// `-bwRefusedTraining YES`.
enum DebugLaunch {
    static var tab: AppTab? {
        #if DEBUG
        let wanted = UserDefaults.standard.string(forKey: "bwInitialTab")
        return AppTab.allCases.first { "\($0)" == wanted }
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

    /// The welcome of a fresh install: always in a release build; in a debug build only with `-bwWelcome show`.
    static var showsWelcome: Bool {
        #if DEBUG
        UserDefaults.standard.string(forKey: "bwWelcome") == "show"
        #else
        true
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

    /// The wall, then the boulder on it, to open on the Walls tab; with `-bwOpen3D YES`, then its 3D view.
    static var wallRoutes: [WallRoute] {
        #if DEBUG
        let defaults = UserDefaults.standard
        guard let wall = defaults.string(forKey: "bwOpenWall").flatMap(UUID.init(uuidString:)) else {
            return []
        }
        switch defaults.string(forKey: "bwOpenAdmin") {
        case "settings": return [.wall(wall), .wallSettings(wall)]
        case "panels": return [.wall(wall), .panelPhotos(wall)]
        case "scan": return [.wall(wall), .wallScan(wall)]
        case "danger": return [.wall(wall), .wallDangerZone(wall)]
        case "holds": return [.wall(wall), .holdEditor(wall)]
        case "border": return [.wall(wall), .wallBorder(wall)]
        default: break
        }
        let boulder = defaults.string(forKey: "bwOpenBoulder").flatMap(UUID.init(uuidString:))
        if let boulder, opensVariants {
            return [.wall(wall), .boulder(wallId: wall, boulderId: boulder), .markVariants(wallId: wall, boulderId: boulder)]
        }
        if defaults.bool(forKey: "bwOpen3D") {
            return pageRoutes(wall: wall, boulder: boulder) + [.view3D(wallId: wall, boulderId: boulder)]
        }
        return pageRoutes(wall: wall, boulder: boulder)
        #else
        []
        #endif
    }

    private static func pageRoutes(wall: UUID, boulder: UUID?) -> [WallRoute] {
        let defaults = UserDefaults.standard
        switch (defaults.string(forKey: "bwOpenSetter"), boulder) {
        case ("new", _):
            return [.wall(wall), .newBoulder(wallId: wall, variantOf: nil)]
        case ("variant", let boulder?):
            return [.wall(wall), .boulder(wallId: wall, boulderId: boulder), .newBoulder(wallId: wall, variantOf: boulder)]
        case ("revise", let boulder?):
            return [.wall(wall), .boulder(wallId: wall, boulderId: boulder), .editBoulder(wallId: wall, boulderId: boulder)]
        case (_, let boulder?):
            return [.wall(wall), .boulder(wallId: wall, boulderId: boulder)]
        default:
            return [.wall(wall)]
        }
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

    // MARK: Activity

    static var usesActivityFixtures: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwActivityFixtures")
        #else
        false
        #endif
    }

    /// `-bwActivitySession YES`: the fixtures start with a live climbing session.
    static var hasActivitySession: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwActivitySession")
        #else
        false
        #endif
    }

    /// `-bwActivityPage overview|list`.
    static var activityPage: ActivityPage? {
        #if DEBUG
        UserDefaults.standard.string(forKey: "bwActivityPage").flatMap(ActivityPage.init(rawValue:))
        #else
        nil
        #endif
    }

    /// `-bwActivityAnchor progression|recent`: scroll the Activity page to a section.
    static var activityAnchor: String? {
        #if DEBUG
        UserDefaults.standard.string(forKey: "bwActivityAnchor")
        #else
        nil
        #endif
    }

    /// `-bwOpenActivity <uuid>`, `-bwOpenTraining hangboard|pullups`: pages to open on the Activity tab.
    static var activityRoutes: [ActivityRoute] {
        #if DEBUG
        let defaults = UserDefaults.standard
        if let id = defaults.string(forKey: "bwOpenActivity").flatMap(UUID.init(uuidString:)) {
            return [.activity(id, day: nil)]
        }
        switch defaults.string(forKey: "bwOpenTraining") {
        case "hangboard": return [.hangboard]
        case "pullups": return [.pullups]
        default: return []
        }
        #else
        []
        #endif
    }

    // MARK: Profile

    /// `-bwProfileFixtures YES`: a sample profile, nothing saved.
    static var usesProfileFixtures: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwProfileFixtures")
        #else
        false
        #endif
    }

    /// `-bwProfileSection app|account|topLogger`.
    static var profileSection: ProfileSection? {
        #if DEBUG
        UserDefaults.standard.string(forKey: "bwProfileSection").flatMap(ProfileSection.init(rawValue:))
        #else
        nil
        #endif
    }

    /// `-bwExpandNotifications YES`: the notifications card starts open.
    static var expandsNotifications: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwExpandNotifications")
        #else
        false
        #endif
    }

    /// `-bwOpenMember <uuid>`: open that member's profile on the Walls tab.
    static var memberRoutes: [WallRoute] {
        #if DEBUG
        UserDefaults.standard.string(forKey: "bwOpenMember").flatMap(UUID.init(uuidString:)).map { [.member($0)] } ?? []
        #else
        []
        #endif
    }

    // MARK: Gallery

    /// `-bwOpenGallery YES`: the gallery's lightbox opens on the first image.
    static var opensGallery: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwOpenGallery")
        #else
        false
        #endif
    }

    static var setterTapsFirst: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwSetterTapFirst")
        #else
        false
        #endif
    }

    // MARK: Uploads

    /// `-bwUploadSample YES`: a clip on its way, a refused one and a photo that was stored, on the fixtures' wall and
    /// boulder (nothing is sent).
    static var uploadSamples: [UploadJob] {
        #if DEBUG
        guard UserDefaults.standard.bool(forKey: "bwUploadSample"),
              let wall = UUID(uuidString: "5c97d764-de30-4729-876a-057113711c6a"),
              let boulder = UUID(uuidString: "745cf9e7-78cd-40b7-bc70-6ce9f2e76e8e")
        else {
            return []
        }
        func job(_ target: UploadTarget, _ title: String, bytes: Int64, state: UploadState, progress: Double = 0) -> UploadJob {
            var job = UploadJob(
                id: UUID(), target: target, instance: "fixtures", title: title, bodyFile: URL(filePath: "/dev/null"),
                boundary: "b", byteCount: bytes, state: state, progress: progress, createdAt: .now)
            job.ownerId = Account.sample.id
            return job
        }
        var left = job(
            .betaVideo(wallId: wall, boulderId: boulder), "IMG_2039.MOV", bytes: 220_000_000,
            state: .failed(message: "The upload was interrupted. Try again.", permanent: false))
        left.ownerId = nil
        left.ownerTag = "earlier"
        return (UserDefaults.standard.bool(forKey: "bwUnclearWrites") ? [left] : []) + [
            job(.betaVideo(wallId: wall, boulderId: boulder), "IMG_2041.MOV", bytes: 412_000_000, state: .uploading, progress: 0.42),
            job(
                .betaVideo(wallId: wall, boulderId: boulder), "IMG_2040.MOV", bytes: 906_000_000,
                state: .failed(message: "Beta video quota reached: 9.9 GB of 10 GB used in the last 30 days.", permanent: true)),
            job(.wallPhoto(wallId: wall), "Photo", bytes: 3_200_000, state: .uploading, progress: 0.7),
            job(.wallPhoto(wallId: wall), "Photo", bytes: 5_400_000, state: .failed(message: "Only the wall's admins can add photos.", permanent: true)),
        ]
        #else
        []
        #endif
    }
}
