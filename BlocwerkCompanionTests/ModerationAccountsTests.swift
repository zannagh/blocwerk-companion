import Foundation
import Testing
@testable import Blocwerk

/// The reader is known from launch, offline too: the account remembered for the stored key.
@MainActor
struct ModerationAccountsTests {
    private let instance = URL(string: "https://climb.test")!

    private func defaults() -> UserDefaults {
        let name = "moderation-accounts-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    @Test func aRememberedAccountBelongsToItsKeyOnly() {
        let defaults = defaults()
        let account = UUID()
        ModerationAccounts.remember(account, instance: instance, keyTag: "aa", defaults: defaults)
        #expect(ModerationAccounts.account(instance: instance, keyTag: "aa", defaults: defaults) == account)
        #expect(ModerationAccounts.account(instance: instance, keyTag: "bb", defaults: defaults) == nil)
        #expect(ModerationAccounts.account(instance: URL(string: "https://other.test")!, keyTag: "aa", defaults: defaults) == nil)
    }

    @Test func anOfflineColdStartKeepsBlockedAndReportedFiltering() async throws {
        let defaults = defaults()
        let folder = FileManager.default.temporaryDirectory.appending(path: "moderation-cold-\(UUID().uuidString)")
        let account = UUID()
        let blocked = ReportAuthor(id: UUID(), name: "Alex")
        let reported = UUID()
        // Online: the instance named the account; a block and a report were stored.
        ModerationAccounts.remember(account, instance: instance, keyTag: "aa", defaults: defaults)
        let before = ModerationStore { folder.appending(path: "\($0).json") }
        before.open(scope: ModerationStore.scope(instance: instance, accountId: account))
        try await before.block(blocked, with: FixtureModerationService())
        before.noteReported(reported, in: before.scope)
        // Next launch, offline: only the key is known, so the reader comes from the remembered account.
        let reader = ModerationAccounts.account(instance: instance, keyTag: "aa", defaults: defaults)
        let after = ModerationStore { folder.appending(path: "\($0).json") }
        after.open(scope: ModerationStore.scope(instance: instance, accountId: reader))
        await after.refresh(from: FailingModeration())
        #expect(after.isBlocked(blocked.id))
        #expect(after.hides(reported, by: nil))
    }
}
