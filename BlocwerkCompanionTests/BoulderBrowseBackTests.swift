import Foundation
import Testing
import UIKit
@testable import Blocwerk

/// Back from a level of the boulder browser returns to the level above it (the landing from a list), as the web's
/// back does, and only leaves the wall from the landing.
@MainActor
struct BoulderBrowseBackTests {
    @Test func theBackLinkNamesTheLevelAbove() throws {
        let warmup = try #require(BoulderStyleFlags.all.first { $0.label == "Warmup" })
        let crimp = try #require(BoulderHoldTypeFlags.all.first { $0.label == "Crimp" })
        #expect(BoulderBrowse.list(.style(warmup)).upLabel == "Styles")
        #expect(BoulderBrowse.list(.holdType(crimp)).upLabel == "Hold types")
        #expect(BoulderBrowse.styles.upLabel == "Boulders")
        #expect(BoulderBrowse.holdTypes.upLabel == "Boulders")
        #expect(BoulderBrowse.list(.all).upLabel == "Boulders")
        #expect(BoulderBrowse.list(.favorites).upLabel == "Boulders")
    }

    @Test func theSwipeOnAFilteredListStepsUpToTheLandingThenLeaves() throws {
        let warmup = try #require(BoulderStyleFlags.all.first { $0.label == "Warmup" })
        let model = WallViewModel(wallId: UUID())
        model.browse = .list(.style(warmup))
        #expect(model.stepUp(onBoulders: true))
        #expect(model.browse == .styles)
        #expect(model.stepUp(onBoulders: true))
        #expect(model.browse == .landing)
        #expect(!model.stepUp(onBoulders: true))
        #expect(model.browse == .landing)
    }

    @Test func eachListFromTheLandingStepsBackToIt() {
        for scope in [BoulderScope.all, .projects, .favorites] {
            let model = WallViewModel(wallId: UUID())
            model.browse = .list(scope)
            #expect(model.stepUp(onBoulders: true))
            #expect(model.browse == .landing)
        }
    }

    @Test func onAnotherPageOfTheWallTheSwipeLeavesTheWall() {
        let model = WallViewModel(wallId: UUID())
        model.browse = .holdTypes
        #expect(!model.stepUp(onBoulders: false))
        #expect(model.browse == .holdTypes)
    }

    @Test func aRegisteredStepKeepsThePageAndOnlyItsOwnerEndsIt() throws {
        let navigation = UINavigationController(rootViewController: UIViewController())
        navigation.pushViewController(UIViewController(), animated: false)
        SwipeBackDelegate.install(on: navigation)
        let pop = try #require(navigation.interactivePopGestureRecognizer)
        let delegate = try #require(pop.delegate as? SwipeBackDelegate)
        let (wall, other) = (UUID(), UUID())
        var levels = 1
        WallsBackStep.register(wall) {
            guard levels > 0 else {
                return false
            }
            levels -= 1
            return true
        }
        defer { WallsBackStep.unregister(wall) }

        #expect(!delegate.gestureRecognizerShouldBegin(pop), "the swipe went up a level, the page stays")
        #expect(levels == 0)
        WallsBackStep.unregister(other)
        #expect(delegate.gestureRecognizerShouldBegin(pop), "on the landing the swipe pops the page")
        WallsBackStep.unregister(wall)
        #expect(!WallsBackStep.take())
    }
}
