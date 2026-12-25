import Foundation

/// Sample lines for screenshots (`-bwWallFixtures YES -bwWallStanding <name>`), in the instance's sentences.
actor FixtureWallStandingService: WallStandingService {
    private var current: WallPageStanding

    init(sample: String) {
        current = Self.samples[sample] ?? WallPageStanding()
    }

    func standing(wallId: UUID) async throws -> WallPageStanding? {
        current
    }

    func retryPhoto(wallId: UUID) async throws {
        current.photo = Self.samples["photo"]?.photo
    }

    private static let samples: [String: WallPageStanding] = [
        "photo": WallPageStanding(photo: PhotoStanding(text: "Finding and outlining holds on this photo…", busy: true)),
        "photoFailed": WallPageStanding(photo: PhotoStanding(
            text: "Your wall and photo are saved. Hold detection did not finish.", alert: true, canRetry: true)),
        "received": sample(
            "Received", "The 3D scan of this wall is uploaded and waits to be processed.",
            canStart: true, start: "Start processing"),
        "processing": sample("Processing", "A new 3D scan of this wall is being processed, about 4 min left…", busy: true),
        "model": sample("ModelWaits", "The wall's 3D model is ready. Check it and confirm it.", checkModel: true),
        "updateFailed": sample(
            "UpdateFailed", "A new 3D scan of this wall is processed, but the wall could not be updated from it.",
            alert: true, openUpdate: true),
        "scanFailed": sample(
            "Failed", "The 3D scan of this wall could not be used yet: the 3D runner shut down. Retry processes the scan again.",
            alert: true, canStart: true, start: "Retry"),
        "scanAgain": sample(
            "Failed", "The 3D scan of this wall could not be used yet: too little of the wall could be followed in the scan's "
                + "video. Scan the wall once more, slowly and with all of it in view.",
            alert: true, scanAgain: true),
    ]

    private static func sample(
        _ step: String, _ text: String, busy: Bool = false, alert: Bool = false, canStart: Bool = false,
        start: String? = nil, scanAgain: Bool = false, checkModel: Bool = false, openUpdate: Bool = false
    ) -> WallPageStanding {
        WallPageStanding(scan: ScanStanding(
            scanId: UUID(), step: step, text: text, busy: busy, alert: alert, canStart: canStart, start: start,
            scanAgain: scanAgain, checkModel: checkModel, openUpdate: openUpdate))
    }
}
