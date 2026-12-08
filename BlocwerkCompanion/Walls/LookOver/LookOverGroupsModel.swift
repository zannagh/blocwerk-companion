import Foundation
import Observation

/// The look-over's group actions: loads the findings, runs one action on the findings it showed, then reads them again.
@MainActor
@Observable
final class LookOverGroupsModel {
    let wallId: UUID
    private(set) var findings: [LookOverFinding]?
    private(set) var failure: String?
    private(set) var notice: String?
    private(set) var isBusy = false

    init(wallId: UUID) {
        self.wallId = wallId
    }

    var actions: [LookOverGroupAction] {
        LookOverGroups.actions(findings ?? [])
    }

    var openCount: Int {
        findings?.count(where: \.isOpen) ?? 0
    }

    func load(_ client: APIClient?) async {
        guard let client else {
            failure = "Sign in to look over the wall."
            return
        }
        do {
            findings = try await client.lookOverFindings(wallId).findings
            failure = nil
        } catch is CancellationError {
            return
        } catch {
            failure = Self.message(for: error)
            // A 401 already signed this device out, and the app shows sign-in: no second sentence here.
            if case APIError.unauthorized = error {
                failure = nil
            }
        }
    }

    func run(_ action: LookOverGroupAction, client: APIClient?) async {
        guard let client, !isBusy else {
            return
        }
        isBusy = true
        defer { isBusy = false }
        do {
            let answer = try await client.lookOverBulk(wallId, action.kind, action.request)
            notice = LookOverCopy.done(action, answer.result)
        } catch {
            notice = (error as? APIError) == .unauthorized ? nil : Self.message(for: error)
        }
        // After a failed run too: what is open may have changed, and the groups count again from it.
        await load(client)
    }

    static func message(for error: any Error) -> String {
        switch error {
        case APIError.rejected(let message): message
        case APIError.status(409): "Some of these were answered meanwhile. The list was read again; check what is left."
        case APIError.unauthorized: "This device was signed out. Sign in again to look over the wall."
        case APIError.status(403): "You may not look over this wall."
        case APIError.status(404): "This instance does not let the app look over walls yet."
        default: "Could not reach the instance. Check your connection and try again."
        }
    }
}
