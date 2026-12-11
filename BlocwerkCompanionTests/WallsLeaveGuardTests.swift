import Foundation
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

    @Test func fromAnotherTabTheWallsTabShowsBeforeTheQuestion() async {
        let question = Question()
        var events: [String] = []
        WallsLeaveGuard.ask = { then in
            events.append("asked")
            question.then = then
        }
        defer { WallsLeaveGuard.ask = nil }
        WallsLeaveGuard.showWallsThenRun({ events.append("walls shown") }, then: { events.append("stack replaced") })
        #expect(events == ["walls shown"], "nothing is asked in the same update the tab switches")
        for _ in 0..<50 where events.count < 2 {
            await Task.yield()
        }
        #expect(events == ["walls shown", "asked"])
        question.then?()
        #expect(events == ["walls shown", "asked", "stack replaced"])
    }

    @Test func aTrainingPageLeavingKeepsTheHoldEditorsSwipeBackGuard() {
        let training = UUID()
        var editorAsked = false
        WallsLeaveGuard.armBack(training) {}
        // The hold editor's page shows (its onAppear) before the training page's onDisappear.
        WallsLeaveGuard.back = { editorAsked = true }
        WallsLeaveGuard.releaseBack(training)
        defer { WallsLeaveGuard.back = nil }

        #expect(WallsLeaveGuard.back != nil)
        WallsLeaveGuard.back?()
        #expect(editorAsked)
    }

    @Test func aClearFromAnotherPageLeavesTheGuardOfTheOneHoldingIt() {
        let (training, editor) = (UUID(), UUID())
        WallsLeaveGuard.armBack(training) {}
        defer { WallsLeaveGuard.releaseBack(training) }
        // The hold editor's save finishes off screen and clears its own guard, which it no longer holds.
        WallsLeaveGuard.armBack(editor, nil, walls: true)
        #expect(WallsLeaveGuard.back != nil)
        // With no other page holding the guard, the editor still clears its own.
        WallsLeaveGuard.armBack(editor, {}, walls: true)
        WallsLeaveGuard.armBack(editor, nil, walls: true)
        #expect(WallsLeaveGuard.back == nil)
    }

    @Test func aPageReleasesOnlyTheGuardItSet() {
        let mine = UUID()
        WallsLeaveGuard.armBack(mine) {}
        WallsLeaveGuard.releaseBack(UUID())
        #expect(WallsLeaveGuard.back != nil)
        WallsLeaveGuard.releaseBack(mine)
        #expect(WallsLeaveGuard.back == nil)
        // The hold editor's own clearing works as before.
        WallsLeaveGuard.back = {}
        WallsLeaveGuard.back = nil
        #expect(WallsLeaveGuard.back == nil)
    }

    @Test func theToolsTabTappedAgainAsksWhileLabelsAreUnsaved() {
        let question = Question()
        var cleared = false
        ToolsLeaveGuard.ask = { then in question.then = then }
        defer { ToolsLeaveGuard.ask = nil }
        ToolsLeaveGuard.run { cleared = true }
        #expect(!cleared)
        question.then?()
        #expect(cleared)

        ToolsLeaveGuard.ask = nil
        var direct = false
        ToolsLeaveGuard.run { direct = true }
        #expect(direct)
    }

    @Test func theHoldEditorLeavingKeepsTheTrainingPagesGuard() {
        let (editor, training) = (UUID(), UUID())
        var trainingAsked = false
        WallsLeaveGuard.armBack(editor, {}, walls: true)
        // Walls to Tools: the training page shows (its onAppear) before the hold editor's onDisappear.
        WallsLeaveGuard.armBack(training) { trainingAsked = true }
        WallsLeaveGuard.releaseBack(editor)
        defer { WallsLeaveGuard.releaseBack(training) }

        #expect(WallsLeaveGuard.back != nil)
        WallsLeaveGuard.back?()
        #expect(trainingAsked)
    }

    @Test func aChangeOfTheWallsStackLeavesTheTrainingPagesGuard() {
        let training = UUID()
        WallsLeaveGuard.ask = { _ in }
        WallsLeaveGuard.armBack(training) {}
        WallsLeaveGuard.stackChanged(containsGuardedPage: false)
        #expect(WallsLeaveGuard.ask == nil && WallsLeaveGuard.back != nil)
        WallsLeaveGuard.releaseBack(training)
        #expect(WallsLeaveGuard.back == nil)
    }

    @Test func theHoldEditorsOwnGuardBehavesAsBefore() {
        let editor = UUID()
        WallsLeaveGuard.armBack(editor, {}, walls: true)
        WallsLeaveGuard.releaseBack(editor)
        #expect(WallsLeaveGuard.back == nil)

        // Still in the stack: the guard stays; out of it: it goes.
        WallsLeaveGuard.armBack(editor, {}, walls: true)
        WallsLeaveGuard.stackChanged(containsGuardedPage: true)
        #expect(WallsLeaveGuard.back != nil)
        WallsLeaveGuard.stackChanged(containsGuardedPage: false)
        #expect(WallsLeaveGuard.back == nil)

        // Saved: armed with nothing, the guard is gone.
        WallsLeaveGuard.armBack(editor, {}, walls: true)
        WallsLeaveGuard.armBack(editor, nil, walls: true)
        #expect(WallsLeaveGuard.back == nil)
    }
}
