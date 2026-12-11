import Foundation

/// The admin pages without a server (debug screenshots and tests): every wall starts from its documents (name,
/// photo, panels) with the reader as its owner and admin and two scans, and changes stay in memory.
actor StubWallAdminService: WallAdminService {
    private let source: any WallDataSource
    private let readerId: UUID
    private var walls: [UUID: WallSettings] = [:]
    private var roles: [UUID: WallRole] = [:]
    private var removed: Set<UUID> = []
    private var scanLists: [UUID: WallScanSettings] = [:]
    private var invites: [UUID: Int] = [:]
    private var winners: [UUID: LinkedHoldCell] = [:]
    /// The runner card's sample, per wall; changes stay in memory.
    var runnerCards: [UUID: WallRunners] = [:]

    init(source: any WallDataSource, readerId: UUID = UUID()) {
        self.source = source
        self.readerId = readerId
    }

    func settings(_ wallId: UUID) async throws -> WallSettings {
        if let known = walls[wallId] {
            return known
        }
        let data = try await source.wall(wallId)
        let made = WallSettings(
            name: data.wall.name, description: data.wall.description, angle: data.wall.angle,
            underMaintenance: DebugLaunch.maintenanceSample, myRole: DebugLaunch.maintenanceSample ? .member : .admin,
            ownerId: readerId, photoSha: data.wall.photoSha ?? data.wall.panels.first?.sha,
            panelCount: data.wall.panels.count, allowAnonymousKiosk: false, allowKioskKeyboardShortcuts: false)
        walls[wallId] = made
        return made
    }

    func change(_ wallId: UUID, _ change: WallSettingsChange) async throws -> WallSettings {
        var settings = try await settings(wallId)
        settings.name = change.name ?? settings.name
        settings.description = change.description ?? settings.description
        settings.angle = change.angle ?? settings.angle
        settings.underMaintenance = change.underMaintenance ?? settings.underMaintenance
        settings.allowAnonymousKiosk = change.allowAnonymousKiosk ?? settings.allowAnonymousKiosk
        settings.allowKioskKeyboardShortcuts = change.allowKioskKeyboardShortcuts ?? settings.allowKioskKeyboardShortcuts
        walls[wallId] = settings
        return settings
    }

    func uploadPhoto(_ wallId: UUID, data: Data, contentType: String, autoDetect: Bool, requestId: UUID) async throws -> String {
        HTTPWallDataSource.sha256(data)
    }

    func setRole(_ wallId: UUID, userId: UUID, role: WallRole) async throws {
        roles[userId] = role
    }

    func removeMember(_ wallId: UUID, userId: UUID) async throws {
        removed.insert(userId)
    }

    func rotateInvite(_ wallId: UUID) async throws -> WallShareLink {
        invites[wallId, default: 1] += 1
        return WallShareLink(
            token: "stub-\(invites[wallId, default: 1])",
            url: URL(string: "https://blocwerk.app/join/stub-\(invites[wallId, default: 1])")!, expiresAt: nil)
    }

    func scanSettings(_ wallId: UUID) async throws -> WallScanSettings {
        if let known = scanLists[wallId] {
            return known
        }
        let now = Date.now
        let made = WallScanSettings(mode: .scan, canSwitchToPanels: true, scans: [
            WallScanSummary(
                scanId: UUID(), createdAt: now.addingTimeInterval(-3_600), receivedAt: now.addingTimeInterval(-3_000),
                stage: "Received, waiting for processing", deviceModel: "iPhone 17 Pro", totalBytes: 850_000_000,
                synthetic: false),
            WallScanSummary(
                scanId: UUID(), createdAt: now.addingTimeInterval(-600), receivedAt: nil, stage: nil,
                deviceModel: "iPhone 17 Pro", totalBytes: 120_000_000, synthetic: true),
        ], mayDeleteScans: true)
        scanLists[wallId] = made
        return made
    }

    func setScanMode(_ wallId: UUID, _ mode: WallScanMode) async throws -> WallScanSettings {
        var settings = try await scanSettings(wallId)
        guard settings.canToggle else {
            throw WallAdminError.refused(WallScanSettings.lockedMessage)
        }
        settings.mode = mode
        scanLists[wallId] = settings
        return settings
    }

    func deleteScan(_ wallId: UUID, scanId: UUID) async throws {
        var settings = try await scanSettings(wallId)
        settings.scans.removeAll { $0.scanId == scanId }
        scanLists[wallId] = settings
    }

    func deleteWall(_ wallId: UUID, confirmingName name: String) async throws {
        let current = try await settings(wallId)
        guard current.isOwned(by: readerId) else {
            throw WallAdminError.refused("Only the wall's owner can delete it.")
        }
        guard current.name == name.trimmingCharacters(in: .whitespacesAndNewlines) else {
            throw WallAdminError.refused("Type the wall's name exactly to delete it.")
        }
        walls[wallId] = nil
    }

    func leaveWall(_ wallId: UUID, keepBetaVideos: Bool) async throws {
        if try await settings(wallId).ownerId == readerId {
            throw WallAdminError.refused("The owner cannot leave the wall. Delete it, or make someone else the owner first.")
        }
    }

    func linkedHoldWinner(_ wallId: UUID) async throws -> LinkedHoldWinner {
        let cells = try await source.wall(wallId).wall.panels
            .map { LinkedHoldCell(col: $0.col, row: $0.row) }
            .sorted { ($0.row, $0.col) < ($1.row, $1.col) }
        let panels = cells.enumerated().map { LinkedHoldPanel(col: $1.col, row: $1.row, number: $0 + 1) }
        let chosen = winners[wallId].flatMap { cells.contains($0) ? $0 : nil }
        return LinkedHoldWinner(
            panels: panels, chosen: chosen, defaultPanel: Self.centre(cells),
            isStored: winners[wallId] != nil)
    }

    func setLinkedHoldWinner(_ wallId: UUID, panel: LinkedHoldCell?) async throws -> LinkedHoldWinner {
        if let panel, try await !linkedHoldWinner(wallId).panels.contains(where: { $0.cell == panel }) {
            throw WallAdminError.refused("That panel is not part of this wall.")
        }
        winners[wallId] = panel
        return try await linkedHoldWinner(wallId)
    }

    /// The server's default winner: the cell nearest (0, 0) by |col| + |row|, then by row, then by column.
    static func centre(_ cells: [LinkedHoldCell]) -> LinkedHoldCell? {
        cells.min { (abs($0.col) + abs($0.row), $0.row, $0.col) < (abs($1.col) + abs($1.row), $1.row, $1.col) }
    }
}
