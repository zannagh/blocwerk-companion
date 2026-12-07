import Testing
@testable import Blocwerk

struct WallsPathTests {
    @Test func aMoveBackKeepsTheForwardPages() {
        var path = WallsPath(["wall", "boulder"])
        path.move(to: ["wall"])
        #expect(path.forward.next == "boulder")
        path.move(to: ["wall", "boulder"])
        #expect(path.routes == ["wall", "boulder"])
        #expect(path.forward.next == nil)
    }

    @Test func aResetForgetsThemEvenWhenItLooksLikeABack() {
        // Sign-out, instance switch or tab reset to My Walls: the old pages must not come back on a swipe forward.
        var path = WallsPath(["wall", "boulder"])
        path.move(to: ["wall"])
        path.reset()
        #expect(path.routes.isEmpty)
        #expect(path.forward.routes.isEmpty)
        var opened = WallsPath(["wall", "boulder"])
        opened.reset(to: ["wall"])
        #expect(opened.forward.next == nil)
    }
}
