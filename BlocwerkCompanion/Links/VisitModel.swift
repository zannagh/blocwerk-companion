import Foundation
import Observation

/// A visitor link's landing: reads what the link is, starts the visit, and then holds the wall and the cookies the
/// guest browses it with.
@MainActor
@Observable
final class VisitModel {
    enum Phase: Equatable {
        case loading
        case landing(VisitLinkResponse)
        case visiting(wallId: UUID, until: Date?)
        case failed(String)
    }

    let link: VisitLink
    private(set) var phase = Phase.loading
    private(set) var isStarting = false
    private let api: VisitAPI
    private let claims: VisitClaims

    init(link: VisitLink, api: VisitAPI, claims: VisitClaims = VisitClaims()) {
        self.link = link
        self.api = api
        self.claims = claims
    }

    var cookies: [HTTPCookie] {
        api.cookies
    }

    func load() async {
        do {
            phase = .landing(try await api.read(link.token))
        } catch is CancellationError {
            return
        } catch {
            phase = .failed(Self.message(for: error))
        }
    }

    /// "Start visit": the same claim as any earlier try, so a retry gets the same visit.
    func start() async {
        guard case .landing(let landing) = phase, !isStarting else {
            return
        }
        isStarting = true
        defer { isStarting = false }
        do {
            let answer = try await api.start(link.token, claim: claims.claim(for: link.token), antiforgery: landing.antiforgery)
            if answer.state == .goToWall, let wallId = answer.wallId {
                phase = .visiting(wallId: wallId, until: answer.expiresAt)
            } else {
                phase = .landing(answer)
            }
        } catch {
            phase = .failed(Self.message(for: error))
        }
    }

    static func message(for error: any Error) -> String {
        switch error {
        case APIError.rejected(let message):
            return message
        // The key stored for the link's instance no longer works: nothing is signed out, the link is not used as a guest.
        case APIError.status(401):
            return "This device's sign-in for this instance no longer works. Sign in there again, then open the link."
        case is URLError:
            return "Could not reach the instance. Check your connection and try again."
        case APIError.status(let status):
            return "The instance could not answer (\(status)). Try again in a moment."
        // The key could not be read (Face ID not available yet, a locked device): not taken as "no key".
        default:
            return "This device's key for this instance could not be read yet. Try again once the device is unlocked."
        }
    }
}
