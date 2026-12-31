import Foundation

/// What the wall admin pages read and change. Every call answers or throws `WallAdminError`; none is queued, since
/// each needs the server's answer (a role it refuses, a scan already applied).
protocol WallAdminService: Sendable {
    func settings(_ wallId: UUID) async throws -> WallSettings
    func change(_ wallId: UUID, _ change: WallSettingsChange) async throws -> WallSettings
    /// Allows or stops grades between two neighbours; for moderators too, unlike `change`.
    func setInBetweenGrades(_ wallId: UUID, allowed: Bool) async throws -> WallSettings
    /// Replaces the single wall photo; answers its new sha.
    /// `requestId` makes a retry of the same upload count once; `autoDetect` false stores it without detecting holds.
    func uploadPhoto(_ wallId: UUID, data: Data, contentType: String, autoDetect: Bool, requestId: UUID) async throws -> String

    /// "+ New Wall": makes a wall the reader owns. A retry with the same `clientRequestId` answers the same wall.
    func createWall(_ request: WallCreateRequest) async throws -> WallCreated
    /// The reader's walls of their own and their limit; nil from an instance without one.
    func allowance() async throws -> WallAllowance?
    /// Asks an app admin for one more wall of one's own.
    func askForWall(reason: String) async throws
    /// A new wall in a gym the reader helps run, public from the start. Retries as `createWall`.
    func createGymWall(_ request: GymWallCreateRequest, in gymId: UUID) async throws -> WallCreated
    /// The gym the reader may take the wall out of; nil when there is none, or not for them.
    func wallGym(_ wallId: UUID) async throws -> WallGym?
    /// Makes a gym's wall a private home wall again, for good.
    func takeOutOfGym(_ wallId: UUID) async throws

    /// The member list and the current invite link come from `WallMembersService` (`GET …/members`,
    /// `POST …/invite-link`); these are the admin's changes to them.
    func setRole(_ wallId: UUID, userId: UUID, role: WallRole) async throws
    func removeMember(_ wallId: UUID, userId: UUID) async throws
    /// A new invite link; the old one stops working.
    func rotateInvite(_ wallId: UUID) async throws -> WallShareLink

    func scanSettings(_ wallId: UUID) async throws -> WallScanSettings
    func deleteScan(_ wallId: UUID, scanId: UUID) async throws
    /// The "Process this scan" panel; `notAvailable` on a server without the route.
    func scanProcessInfo(_ wallId: UUID, scanId: UUID) async throws -> ScanProcessInfo
    /// Starts (or retries) processing with these photos, or with the package's own when nil; answers the job.
    @discardableResult
    func startProcessing(_ wallId: UUID, scanId: UUID, photos: [ScanPanelPhoto]?) async throws -> UUID?

    /// The model a scan of a wall without one proposed; `conflict` when none waits.
    func proposedModel(_ wallId: UUID, scanId: UUID) async throws -> ScanModelProposal
    /// Makes the proposal the wall's model; `conflict` when the wall's state changed meanwhile.
    func confirmProposal(_ wallId: UUID, scanId: UUID, _ confirmation: ScanModelConfirmation) async throws
    /// Drops the proposal ("Scan again"); the wall keeps no model.
    func discardProposal(_ wallId: UUID, scanId: UUID) async throws

    func deleteWall(_ wallId: UUID, confirmingName name: String) async throws
    /// Leaves the wall; the reader's beta videos on it are deleted unless `keepBetaVideos`.
    func leaveWall(_ wallId: UUID, keepBetaVideos: Bool) async throws

    /// The "3D runners" card. The app never creates a runner (its key would outlive the phone's).
    func runners(_ wallId: UUID) async throws -> WallRunners
    /// Lets another admin's shared runner train this wall, or withdraws that.
    func setRunnerApproval(_ wallId: UUID, runnerId: UUID, approved: Bool) async throws
    /// Revokes the runner: its key stops working at once.
    func revokeRunner(_ runnerId: UUID) async throws
    /// The runner owner's walls, and which of them it serves.
    func runnerWalls(_ runnerId: UUID) async throws -> [RunnerWallChoice]
    func setRunnerServes(_ runnerId: UUID, wallId: UUID, serves: Bool) async throws -> [RunnerWallChoice]

    /// Approves the kiosk tablet that shows `code` for this wall; the tablet then sets itself up.
    func approveKioskPairing(_ wallId: UUID, code: String) async throws
    /// Whether the wall's tablet lists the reader; `refused` for somebody who is no member.
    func kioskPresence(_ wallId: UUID) async throws -> KioskPresence
    /// Lists the reader on the tablet, or changes their PIN there; nil: without a PIN.
    func appearOnKiosk(_ wallId: UUID, pin: String?) async throws
    /// Takes the reader off the tablet; their PIN is forgotten.
    func leaveKiosk(_ wallId: UUID) async throws

    /// "Find colours": a proposed colour for every hold without one, read from its photo.
    func suggestHoldColors(_ wallId: UUID) async throws -> HoldColorSuggestion

    /// The wall setting "Panel that wins for linked holds".
    func linkedHoldWinner(_ wallId: UUID) async throws -> LinkedHoldWinner
    /// Stores the winning panel (nil: the default); answers the setting as stored.
    func setLinkedHoldWinner(_ wallId: UUID, panel: LinkedHoldCell?) async throws -> LinkedHoldWinner
}

/// An admin service without the runner, kiosk, create and proposal routes says so.
extension WallAdminService {
    func setInBetweenGrades(_ wallId: UUID, allowed: Bool) async throws -> WallSettings { throw WallAdminError.notAvailable }
    func createWall(_ request: WallCreateRequest) async throws -> WallCreated { throw WallAdminError.notAvailable }
    func createGymWall(_ request: GymWallCreateRequest, in gymId: UUID) async throws -> WallCreated {
        throw WallAdminError.notAvailable
    }
    func allowance() async throws -> WallAllowance? { nil }
    func askForWall(reason: String) async throws { throw WallAdminError.notAvailable }
    func wallGym(_ wallId: UUID) async throws -> WallGym? { throw WallAdminError.notAvailable }
    func takeOutOfGym(_ wallId: UUID) async throws { throw WallAdminError.notAvailable }
    func runners(_ wallId: UUID) async throws -> WallRunners { throw WallAdminError.notAvailable }
    func setRunnerApproval(_ wallId: UUID, runnerId: UUID, approved: Bool) async throws { throw WallAdminError.notAvailable }
    func revokeRunner(_ runnerId: UUID) async throws { throw WallAdminError.notAvailable }
    func runnerWalls(_ runnerId: UUID) async throws -> [RunnerWallChoice] { throw WallAdminError.notAvailable }
    func setRunnerServes(_ runnerId: UUID, wallId: UUID, serves: Bool) async throws -> [RunnerWallChoice] {
        throw WallAdminError.notAvailable
    }
    func approveKioskPairing(_ wallId: UUID, code: String) async throws { throw WallAdminError.notAvailable }
    func kioskPresence(_ wallId: UUID) async throws -> KioskPresence { throw WallAdminError.notAvailable }
    func appearOnKiosk(_ wallId: UUID, pin: String?) async throws { throw WallAdminError.notAvailable }
    func leaveKiosk(_ wallId: UUID) async throws { throw WallAdminError.notAvailable }
    func proposedModel(_ wallId: UUID, scanId: UUID) async throws -> ScanModelProposal { throw WallAdminError.notAvailable }
    func confirmProposal(_ wallId: UUID, scanId: UUID, _ confirmation: ScanModelConfirmation) async throws {
        throw WallAdminError.notAvailable
    }
    func discardProposal(_ wallId: UUID, scanId: UUID) async throws { throw WallAdminError.notAvailable }
    func suggestHoldColors(_ wallId: UUID) async throws -> HoldColorSuggestion { throw WallAdminError.notAvailable }
    func linkedHoldWinner(_ wallId: UUID) async throws -> LinkedHoldWinner { throw WallAdminError.notAvailable }
    func setLinkedHoldWinner(_ wallId: UUID, panel: LinkedHoldCell?) async throws -> LinkedHoldWinner {
        throw WallAdminError.notAvailable
    }
}
