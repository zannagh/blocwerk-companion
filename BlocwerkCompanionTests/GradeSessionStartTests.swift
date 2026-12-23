import Foundation
import Testing
@testable import Blocwerk

/// Starting a session by grade: it ends the session the sheet showed, and no other.
@MainActor
struct GradeSessionStartTests {
    private func session(wall: UUID? = nil, name: String? = nil) -> ClimbingSession {
        ClimbingSession(id: UUID(), wallId: wall, startedAt: .now.addingTimeInterval(-600), endedAt: nil, wallName: name)
    }

    @Test func itReplacesTheSessionThatWasShown() async {
        let onWall = session(wall: UUID(), name: "Cave")
        let service = SessionStubService(active: onWall, answer: session())
        let model = ActivityViewModel(service: service)
        #expect(await model.startGradeSession(replacing: onWall))
        #expect(service.calls.contains("start by grade") && model.notice == nil)
    }

    @Test func aSessionNobodyWasShownIsNotEnded() async {
        let service = SessionStubService(active: session(wall: UUID()), answer: session())
        let model = ActivityViewModel(service: service)
        #expect(await model.startGradeSession(replacing: nil) == false)
        #expect(!service.calls.contains("start by grade") && model.notice == ActivityViewModel.sessionChanged)
    }

    @Test func aFailedStartSaysSo() async {
        let model = ActivityViewModel(service: SessionStubService(failure: .status(500)))
        #expect(await model.startGradeSession(replacing: nil) == false)
        #expect(model.notice == "Could not start the session. Check your connection and try again.")
    }

    @Test func theInstanceIsAskedOnceWhetherItTakesGrades() async {
        let service = SessionStubService()
        let model = ActivityViewModel(service: service)
        await model.load()
        await model.load()
        #expect(model.takesGrades == true && service.calls.filter { $0 == "takes grades" }.count == 1)
    }

    @Test func theSheetSaysWhereYouAre() {
        #expect(LogByGradeSheet.note(for: session(wall: UUID(), name: "Cave")) == "You're in a session at Cave.")
        #expect(LogByGradeSheet.note(for: session()) == "You're in a session by grade.")
    }
}
