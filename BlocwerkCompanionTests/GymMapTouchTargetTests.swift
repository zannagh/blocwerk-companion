import CoreGraphics
import SwiftUI
import Testing
import UIKit
@testable import Blocwerk

/// A page is stopped while two fingers are on a map inside it, and always let go.
@MainActor
struct GymMapTouchTargetTests {
    private final class Still: GymMapMovable {
        func pan(by moved: CGSize) {}
        func zoom(by factor: CGFloat, around p: CGPoint) {}
    }

    private let page = UIScrollView()
    private let map = UIView()
    private let target = GymMapTouchTarget(
        GymMapTouches(model: Still(), isHeld: .constant(false), tap: { _ in }, leavesOneFinger: true))

    init() {
        let between = UIView()
        page.addSubview(between)
        between.addSubview(map)
    }

    @Test func thePageStopsAndGoesOn() {
        target.stopPage(true, above: map)
        #expect(!page.panGestureRecognizer.isEnabled)
        target.stopPage(false, above: map)
        #expect(page.panGestureRecognizer.isEnabled)
    }

    @Test func aMapTakenDownUnderTheFingersLetsThePageGo() {
        target.stopPage(true, above: map)
        map.removeFromSuperview()
        GymMapTouches.dismantleUIView(map, coordinator: target)
        #expect(page.panGestureRecognizer.isEnabled)
    }
}
