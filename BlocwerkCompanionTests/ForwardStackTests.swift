import Testing
@testable import Blocwerk

struct ForwardStackTests {
    @Test func goingBackKeepsThePageForForward() {
        var stack = ForwardStack<String>()
        stack.pathChanged(from: ["wall", "boulder"], to: ["wall"])
        #expect(stack.next == "boulder")
        stack.pathChanged(from: ["wall"], to: [])
        #expect(stack.routes == ["boulder", "wall"])
        #expect(stack.next == "wall")
    }

    @Test func goingForwardTakesTheNextPage() {
        var stack = ForwardStack<String>()
        stack.pathChanged(from: ["wall", "boulder"], to: [])
        stack.pathChanged(from: [], to: ["wall"])
        #expect(stack.next == "boulder")
        stack.pathChanged(from: ["wall"], to: ["wall", "boulder"])
        #expect(stack.next == nil)
    }

    @Test func goingSomewhereNewClearsIt() {
        var stack = ForwardStack<String>()
        stack.pathChanged(from: ["wall", "boulder"], to: ["wall"])
        stack.pathChanged(from: ["wall"], to: ["wall", "other boulder"])
        #expect(stack.routes.isEmpty)
        stack.pathChanged(from: ["wall", "a"], to: ["wall"])
        stack.pathChanged(from: ["wall"], to: ["another wall"])
        #expect(stack.routes.isEmpty)
    }

    @Test func popToRootKeepsEveryPageInOrder() {
        var stack = ForwardStack<String>()
        stack.pathChanged(from: ["wall", "boulder", "3d"], to: [])
        #expect(stack.routes == ["3d", "boulder", "wall"])
        stack.pathChanged(from: [], to: ["wall"])
        stack.pathChanged(from: ["wall"], to: ["wall", "boulder"])
        #expect(stack.next == "3d")
    }
}
