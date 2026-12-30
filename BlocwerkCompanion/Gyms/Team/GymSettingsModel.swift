import Foundation
import Observation

/// A gym's name, address and team. Everything is read again after each change: what is shown is what is stored.
@MainActor
@Observable
final class GymSettingsModel {
    /// Where a change was asked for, so what is said of it shows there.
    enum Place: Equatable {
        case details, team, climbers
    }

    var name = ""
    var address = ""
    private(set) var gym: GymDetails?
    private(set) var members: [GymMember] = []
    /// The gym is not there, or the reader does not help run it.
    private(set) var isMissing = false
    private(set) var readError: String?
    private(set) var error: String?
    private(set) var lastPlace = Place.details
    private(set) var said: String?
    private(set) var isBusy = false
    /// The reader gave up their role: there is nothing left to show here.
    private(set) var hasLeft = false
    /// What the fields were filled with: a field that differs from it was typed in.
    @ObservationIgnored private var filled = (name: "", address: "")

    let gymId: UUID
    private let service: any GymService

    init(gymId: UUID, service: any GymService) {
        self.gymId = gymId
        self.service = service
    }

    nonisolated static let gone = "They don't help run this gym any more."
    nonisolated static let adminsOnly = "Only the gym's admins can change this."
    static let readAgain = "No answer came from the instance. The settings were read again and show what stands now."
    static let unknown = "No answer came, so the change may or may not have been made. Pull down to read the settings again."

    static let changedMeanwhile = "Somebody else changed the name or address meanwhile. The fields show what is stored now; nothing was saved."

    var isAdmin: Bool { gym?.isAdmin == true }

    /// A field nobody typed in takes what is stored; `fillsFields` overwrites typed text too.
    @discardableResult
    func load(fillsFields: Bool = false) async -> Bool {
        do {
            let found = try await service.details(of: gymId)
            guard let found, found.isTeam else {
                (gym, members, isMissing, readError) = (nil, [], true, nil)
                return true
            }
            members = try await service.members(of: gymId)
            fill(from: found, all: fillsFields || gym == nil)
            (gym, isMissing, readError) = (found, false, nil)
            return true
        } catch {
            if !Task.isCancelled {
                readError = ActivityError.message(for: error, doing: "load the gym's settings")
            }
            return false
        }
    }

    func save() async {
        await run(at: .details, failed: "The gym was not saved") {
            let typed = (name: name, address: address)
            // Read fresh: the save replaces everything, also what this app does not show or nobody typed in.
            guard var fresh = try await service.details(of: gymId) else {
                throw APIError.rejected(message: "Gym not found")
            }
            if overwrites(typed.name, filled.name, fresh.name) || overwrites(typed.address, filled.address, fresh.address) {
                fill(from: fresh, all: true)
                throw APIError.rejected(message: Self.changedMeanwhile)
            }
            if typed.name != filled.name {
                fresh.name = typed.name
            }
            if typed.address != filled.address {
                fresh.address = typed.address
            }
            try await service.save(fresh)
            // What was sent counts as untouched now; what is typed during the save stays.
            filled = typed
            said = "Saved."
        }
    }

    /// Typed here, and somebody else stored something different since the field was filled.
    private func overwrites(_ typed: String, _ before: String, _ stored: String) -> Bool {
        typed != before && stored != before && stored != typed
    }

    private func fill(from found: GymDetails, all: Bool) {
        if all || name == filled.name {
            (name, filled.name) = (found.name, found.name)
        }
        if all || address == filled.address {
            (address, filled.address) = (found.address, found.address)
        }
    }

    func setClimbersAddBoulders(_ allowed: Bool) async {
        await run(at: .climbers, failed: "That was not changed") {
            try await service.setClimbersAddBoulders(allowed, in: gymId)
            // Also when the read after it fails: the switch never shows the old position under "Saved".
            gym?.climbersAddBoulders = allowed
            said = "Saved."
        }
    }

    func setRole(_ role: GymTeamRole, of member: GymMember) async {
        guard role.rawValue != member.role else {
            return
        }
        await run(at: .team, failed: "The role was not changed") {
            try await service.setRole(role, of: member.userId, in: gymId)
            said = "Role changed."
        }
    }

    /// `isReader` when the reader gives up their own role.
    func remove(_ member: GymMember, isReader: Bool) async {
        await run(at: .team, failed: isReader ? "You were not removed" : "\(member.name) was not removed", isLeave: isReader) {
            try await service.removeMember(member.userId, from: gymId)
            said = "Removed."
            hasLeft = isReader
        }
    }

    static func message(for error: any Error, failed: String) -> String {
        switch error {
        case APIError.rejected("Gym not found"), APIError.rejected("Member not found"): gone
        case APIError.rejected("Only the gym's admins can do this."): adminsOnly
        default: SectionChangeError.message(for: error, failed: failed)
        }
    }

    private func run(at place: Place, failed: String, isLeave: Bool = false, _ change: () async throws -> Void) async {
        guard !isBusy else {
            return
        }
        (isBusy, error, said, lastPlace) = (true, nil, nil, place)
        defer { isBusy = false }
        do {
            try await change()
            if !hasLeft {
                await load()
            }
        } catch {
            if APIError.isRefusal(error) {
                self.error = Self.message(for: error, failed: failed)
                await load()
                return
            }
            // The instance may have done it all the same: what stands is read and shown, never guessed.
            let isRead = await load(fillsFields: place == .details)
            if isRead, isLeave, isMissing {
                (said, hasLeft) = ("Removed.", true)
                return
            }
            self.error = isRead ? Self.readAgain : Self.unknown
        }
    }
}
