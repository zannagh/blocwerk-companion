import Foundation

/// What the reader may do with a saved scan.
enum ScanAccess: Equatable, Sendable {
    /// Theirs, or nobody's (recorded by an older version or signed out).
    case mine
    /// Its upload is from an older version, which did not note whose it is: it goes on once the reader says it is theirs.
    case asks
    /// Another account's: only its date and size show, and it can be deleted to make room.
    case someoneElses
    /// Somebody's, and nobody is signed in.
    case signedOut
    /// Kept for another instance: who is signed in here says nothing about who they are there. Their person uses it again
    /// once that instance is the active one.
    case elsewhere(host: String?)

    static func of(_ package: CapturePackage, record: ScanUploadRecord?, reader: MarkReader, instance: String?) -> ScanAccess {
        of(owner: package.owner, record: record, reader: reader, instance: instance)
    }

    /// The upload's own owner counts first, then the scan's. `instance` is the active one.
    static func of(owner: ScanOwner?, record: ScanUploadRecord?, reader: MarkReader, instance: String?) -> ScanAccess {
        if let record {
            guard record.instance == instance else {
                return .elsewhere(host: record.instanceHost)
            }
            if record.status.isReceived {
                return reader.ownership(of: record) == .unclear ? .mine : access(reader, to: record)
            }
            // An unfinished upload never goes on while nobody is signed in, whoever started it.
            return reader.isKnown ? access(reader, to: record) : .signedOut
        }
        guard let owner else {
            return .mine
        }
        guard owner.instance == instance else {
            return .elsewhere(host: owner.instanceHost)
        }
        let access = access(reader, to: owner)
        return access == .asks ? .mine : access
    }

    private static func access(_ reader: MarkReader, to item: some OwnedByReader) -> ScanAccess {
        guard reader.isKnown else {
            return item.ownerId == nil && item.ownerTag == nil ? .mine : .signedOut
        }
        return switch reader.ownership(of: item) {
        case .mine: .mine
        case .unclear: .asks
        case .someoneElses: .someoneElses
        }
    }

    var isUsable: Bool {
        self == .mine || self == .asks
    }

    /// The line on the scan's row; nil where the upload's own line says enough.
    var text: ScanUploadText? {
        switch self {
        case .mine: nil
        case .asks: ScanUploadText(text: "Upload stopped: is this scan yours?", kind: .warning)
        case .someoneElses: ScanUploadText(text: "Belongs to another account", kind: .info)
        case .signedOut: ScanUploadText(text: "Sign in to go on with this scan", kind: .info)
        case .elsewhere(let host): ScanUploadText(text: "Recorded on \(host ?? "another site")", kind: .info)
        }
    }
}
