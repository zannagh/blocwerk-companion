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
        findings?.count(where: \.countsAsOpen) ?? 0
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
            failure = LookOverFailure.shown(for: error)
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
            notice = LookOverFailure.shown(for: error)
        }
        // After a failed run too: what is open may have changed, and the groups count again from it.
        await load(client)
    }
}
