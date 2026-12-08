import Testing
@testable import Blocwerk

/// What a request from another tab does while the hold editor (somewhere in the Walls stack) has unsaved edits.
@MainActor
@Suite(.serialized)
struct WallsLeaveGuardTests {
    /// The editor's question, recorded instead of shown.
    final class Question {
        var then: (() -> Void)?
    }

    @Test func aRequestWithUnsavedEditsAsksAndRunsOnlyOnceAgreed() {
        let question = Question()
        WallsLeaveGuard.ask = { then in question.then = then }
        defer { WallsLeaveGuard.ask = nil }
        var replaced = false
        // The Walls tab takes a request (Home, a wall link, the session page) while the editor is off screen.
        WallsLeaveGuard.run { replaced = true }
        #expect(!replaced)
        #expect(question.then != nil)
        question.then?()
        #expect(replaced)
    }

    @Test func theQuestionStaysWhileTheEditorIsInTheStackAndEndsWhenItLeaves() {
        WallsLeaveGuard.ask = { _ in }
        WallsLeaveGuard.back = {}
        WallsLeaveGuard.stackChanged(containsGuardedPage: true)
        #expect(WallsLeaveGuard.ask != nil)
        WallsLeaveGuard.stackChanged(containsGuardedPage: false)
        #expect(WallsLeaveGuard.ask == nil)
        #expect(WallsLeaveGuard.back == nil)
        var replaced = false
        WallsLeaveGuard.run { replaced = true }
        #expect(replaced)
    }
}
