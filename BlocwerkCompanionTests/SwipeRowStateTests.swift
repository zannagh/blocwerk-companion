import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct SwipeRowStateTests {
    @Test func aCancelledPanPutsAClosedRowBack() {
        var row = SwipeRowState()
        row.changed(-50)
        #expect(row.offset == -50)
        row.cancelled()
        #expect(row == SwipeRowState())
    }

    @Test func aCancelledPanKeepsAnOpenRowOpen() {
        var row = SwipeRowState()
        row.ended(-60, velocity: 0)
        #expect(row.isOpen && row.offset == -SwipeRowMath.reveal)
        row.changed(30)
        row.cancelled()
        #expect(row.isOpen && row.offset == -SwipeRowMath.reveal)
    }

    @Test func theBinWidensWithDynamicType() {
        var row = SwipeRowState()
        row.reveal = 110
        row.ended(-70, velocity: 0)
        #expect(row.isOpen && row.offset == -110)
    }

    @Test func oneRowOpenAtATimeAndAScrollClosesIt() {
        let group = SwipeRowGroup()
        let first = UUID(), second = UUID()
        group.opened(first)
        group.opened(second)
        #expect(group.openRow == second)
        // The first row closing late does not close the second.
        group.closed(first)
        #expect(group.openRow == second)
        // What the list does when it scrolls or is tapped elsewhere.
        group.closeAll()
        #expect(group.openRow == nil)
    }
}
