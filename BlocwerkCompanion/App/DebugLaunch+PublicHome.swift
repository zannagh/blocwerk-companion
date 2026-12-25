import Foundation

/// `-bwTabSamples public`: the home wall is one the reader only visits, and Browse and the chooser have two public
/// walls. Nothing is asked of the network. With `joined` the reader became a member of it meanwhile.
extension DebugLaunch {
    static var samplesPublic: Bool {
        tabSamples?.contains("public") == true
    }

    /// The real public reader, over the captured fixtures.
    static func sampleVisitorSource(_ wallId: UUID) -> PublicWallDataSource? {
        #if DEBUG
        samplesPublic ? PublicWallDataSource(
            wallId: wallId, origin: FixturePublicProtocol.origin, session: FixturePublicProtocol.session(),
            root: FileManager.default.temporaryDirectory.appending(path: "public-sample")) : nil
        #else
        nil
        #endif
    }

    static var samplePublicWalls: PublicWallsAPI? {
        #if DEBUG
        samplesPublic ? PublicWallsAPI(
            instance: PublicWallsAPI.origin, origin: FixturePublicProtocol.origin,
            session: FixturePublicProtocol.session()) : nil
        #else
        nil
        #endif
    }

    static var sampleAccessClient: APIClient? {
        #if DEBUG
        samplesPublic
            ? APIClient(baseURL: FixturePublicProtocol.origin, session: FixturePublicProtocol.session()) : nil
        #else
        nil
        #endif
    }
}
