import Foundation

/// What the sample gym keeps of its team and name while the app runs.
actor FixtureGymTeam {
    static let shared = FixtureGymTeam()

    var name = "Boulder Gym"
    var address = "Hallenstraße 4, 80331 Munich"
    private(set) var climbersAddBoulders = false
    private(set) var members = [
        GymMember(userId: UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000d001")!, name: "Alex Berger", role: "Admin", isOwner: true),
        GymMember(userId: Account.sample.id, name: Account.sample.displayName, role: FixtureGymTeam.readerRole, isOwner: false),
        GymMember(userId: UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000d002")!, name: "Kim Vogel", role: "Moderator", isOwner: false),
    ]

    /// `-bwTabSamples gyms,gymadmin`: the reader is an admin of the sample gym, else a moderator.
    static var readerRole: String {
        DebugLaunch.tabSamples?.contains("gymadmin") == true ? "Admin" : "Moderator"
    }

    func setClimbersAddBoulders(_ allowed: Bool) {
        climbersAddBoulders = allowed
    }

    func save(name: String, address: String) {
        (self.name, self.address) = (name, address)
    }

    func setRole(_ role: GymTeamRole, of userId: UUID) {
        members = members.map {
            $0.userId == userId ? GymMember(userId: $0.userId, name: $0.name, role: role.rawValue, isOwner: $0.isOwner) : $0
        }
    }

    func remove(_ userId: UUID) {
        members.removeAll { $0.userId == userId }
    }
}

extension FixtureGymService {
    func details(of gymId: UUID) async throws -> GymDetails? {
        guard gymId == Self.gymId else {
            return nil
        }
        let team = FixtureGymTeam.shared
        let role = DebugLaunch.sectionRole == "team" ? FixtureGymTeam.readerRole : nil
        return await GymDetails(
            id: gymId, name: team.name, kind: "Gym", address: team.address, myRole: role,
            climbersAddBoulders: team.climbersAddBoulders)
    }

    func save(_ details: GymDetails) async throws {
        await FixtureGymTeam.shared.save(name: details.name, address: details.address)
    }

    func setClimbersAddBoulders(_ allowed: Bool, in gymId: UUID) async throws {
        await FixtureGymTeam.shared.setClimbersAddBoulders(allowed)
    }

    func members(of gymId: UUID) async throws -> [GymMember] {
        await FixtureGymTeam.shared.members
    }

    func setRole(_ role: GymTeamRole, of userId: UUID, in gymId: UUID) async throws {
        await FixtureGymTeam.shared.setRole(role, of: userId)
    }

    func removeMember(_ userId: UUID, from gymId: UUID) async throws {
        await FixtureGymTeam.shared.remove(userId)
    }
}
