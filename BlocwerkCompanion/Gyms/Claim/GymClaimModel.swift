import Foundation
import Observation

/// "Do you run this gym?": the reader's claims on one gym, the form that sends one, and taking a waiting one back.
@MainActor
@Observable
final class GymClaimModel {
    static let reasonMost = 1000

    let gymId: UUID
    private(set) var claims: [GymClaim] = []
    /// The instance has no claims: the card does not show.
    private(set) var isUnsupported = false
    private(set) var isBusy = false
    private(set) var error: String?
    var isOpen = false
    var relation = GymRelation.staff
    var reason = ""

    private let service: any GymClaiming

    init(gymId: UUID, service: any GymClaiming) {
        self.gymId = gymId
        self.service = service
    }

    /// The claim on this gym that waits.
    var waiting: GymClaim? {
        claims.first { $0.gymId == gymId && $0.status == .pending }
    }

    /// The latest claim on this gym that was answered.
    var answered: GymClaim? {
        claims.first { $0.gymId == gymId && ($0.status == .approved || $0.status == .declined) }
    }

    var canSend: Bool {
        !isBusy && !trimmedReason.isEmpty
    }

    private var trimmedReason: String {
        String(reason.trimmingCharacters(in: .whitespacesAndNewlines).prefix(Self.reasonMost))
    }

    func load() async {
        do {
            if let read = try await service.claims() {
                (claims, isUnsupported) = (read, false)
            } else {
                isUnsupported = true
            }
        } catch {
            // A read that fails leaves what is shown: the instance refuses what it must when a claim is sent.
        }
    }

    func send() async {
        let text = trimmedReason
        await run("The claim was not sent") {
            _ = try await service.claim(gymId, relation: relation, reason: text)
            (isOpen, reason) = (false, "")
        }
    }

    func withdraw() async {
        guard let waiting else {
            return
        }
        await run("The claim was not taken back") { try await service.withdraw(waiting.id) }
    }

    func cancel() {
        (isOpen, error) = (false, nil)
    }

    /// One at a time: a second tap before the button shows as disabled does nothing.
    private func run(_ failed: String, _ change: () async throws -> Void) async {
        guard !isBusy else {
            return
        }
        (isBusy, error) = (true, nil)
        defer { isBusy = false }
        do {
            try await change()
            await load()
        } catch {
            self.error = SectionChangeError.message(for: error, failed: failed)
        }
    }
}
