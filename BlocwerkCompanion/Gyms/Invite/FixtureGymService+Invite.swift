import Foundation

/// The sample gym's open invitations while the app runs.
actor FixtureGymInvitations {
    static let shared = FixtureGymInvitations()

    private(set) var open = [
        GymInvitation(
            id: UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000d101")!, role: "Moderator",
            createdAt: .now.addingTimeInterval(-172_800), expiresAt: .now.addingTimeInterval(432_000)),
    ]

    func make(_ role: GymTeamRole) -> GymInvitationLink {
        let ends = Date.now.addingTimeInterval(604_800)
        open.append(GymInvitation(id: UUID(), role: role.rawValue, createdAt: .now, expiresAt: ends))
        return GymInvitationLink(
            url: URL(string: "https://blocwerk.invalid/gyms/invitation#sample-that-opens-nothing")!, expiresAt: ends)
    }

    func remove(_ id: UUID) {
        open.removeAll { $0.id == id }
    }
}

extension FixtureGymService {
    func invitations(of gymId: UUID) async throws -> [GymInvitation]? {
        await FixtureGymInvitations.shared.open
    }

    func invite(as role: GymTeamRole, to gymId: UUID) async throws -> GymInvitationLink {
        await FixtureGymInvitations.shared.make(role)
    }

    func takeBack(invitation id: UUID, of gymId: UUID) async throws {
        await FixtureGymInvitations.shared.remove(id)
    }

    func openInvitation(_ token: String) async throws -> GymInvitationOffer {
        GymInvitationOffer(
            gymId: Self.gymId, gymName: "Boulder Gym", gymAddress: "Hallenstraße 4, 80331 Munich", role: "Moderator",
            expiresAt: .now.addingTimeInterval(432_000), alreadyHeld: false)
    }

    func acceptInvitation(_ token: String) async throws -> UUID {
        Self.gymId
    }
}
