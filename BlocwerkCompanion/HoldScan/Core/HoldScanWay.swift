/// How the pictures of one hold are taken.
enum HoldScanWay: String, Codable, CaseIterable, Sendable {
    /// A loose hold on a table, with Apple's guided capture of an object.
    case looseObject
    /// A mounted hold, with the app's own guide: box and wall plane are known.
    case wallGuide
    /// A mounted hold, with Apple's guided capture of an area.
    case wallArea

    /// Apple's own capture keeps poses and depth inside the picture files.
    var usesAppleCapture: Bool {
        self != .wallGuide
    }

    /// Whether the hold has to be cut out of a wall.
    var isOnWall: Bool {
        self != .looseObject
    }
}
