import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

struct PanelLensTests {
    @Test func aStillPressShowsTheLensAtThePhotoPoint() {
        var press = PanelPress(content: CGRect(x: 10, y: 20, width: 200, height: 100), bounds: CGSize(width: 220, height: 140))
        let started = Date()
        press.armedAt = started
        press.track(CGPoint(x: 112, y: 72), from: CGPoint(x: 110, y: 70))
        press.arm(started)
        #expect(press.lens?.fraction == CGPoint(x: 0.51, y: 0.52))
        press.track(CGPoint(x: 210, y: 120), from: CGPoint(x: 110, y: 70))
        // Once up, it follows the finger, held to the photo's edges.
        #expect(press.lens?.fraction == CGPoint(x: 1, y: 1))
    }

    @Test func movingBeforeItShowsIsNotAPress() {
        var press = PanelPress(content: CGRect(x: 0, y: 0, width: 200, height: 100))
        let started = Date()
        press.armedAt = started
        press.track(CGPoint(x: 120, y: 50), from: CGPoint(x: 100, y: 50))
        press.arm(started)
        #expect(press.lens == nil)
        var other = PanelPress(content: CGRect(x: 0, y: 0, width: 200, height: 100))
        other.armedAt = Date()
        other.arm(started)
        #expect(other.lens == nil)
    }

    @Test func theLensFloatsAboveTheFingerAndStaysInside() {
        let bounds = CGSize(width: 360, height: 400)
        #expect(PanelLens.center(for: CGPoint(x: 180, y: 300), in: bounds) == CGPoint(x: 180, y: 206))
        // Too close to the top: below the finger.
        #expect(PanelLens.center(for: CGPoint(x: 180, y: 60), in: bounds) == CGPoint(x: 180, y: 154))
        // Held inside sideways.
        #expect(PanelLens.center(for: CGPoint(x: 5, y: 300), in: bounds).x == 74)
    }

    @Test func theDialScalesTheLensAsTheWebDoes() {
        // A 4000 px photo shown 400 pt wide: dial 2 is half its pixels per point, as the app always did.
        #expect(PanelLens.scale(dial: 2, pixelWidth: 4000, shownWidth: 400) == 5)
        #expect(PanelLens.scale(dial: 4, pixelWidth: 4000, shownWidth: 400) == 10)
        #expect(PanelLens.scale(dial: 1, pixelWidth: 4000, shownWidth: 400) == 2.5)
        // Held to a sane range.
        #expect(PanelLens.scale(dial: 16, pixelWidth: 8000, shownWidth: 100) == 24)
        #expect(PanelLens.scale(dial: 1, pixelWidth: 100, shownWidth: 400) == 1.5)
    }

    @MainActor
    @Test func theDialIsKeptAndAnUnknownOneFallsBack() throws {
        let suite = "tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let settings = AppSettings(defaults: defaults)
        #expect(settings.lensMagnification == 2)
        settings.setLensMagnification(8)
        #expect(AppSettings(defaults: defaults).lensMagnification == 8)
        settings.setLensMagnification(7)
        #expect(settings.lensMagnification == 2)
        defaults.set(99, forKey: "lensMagnification")
        #expect(AppSettings(defaults: defaults).lensMagnification == 2)
    }
}
