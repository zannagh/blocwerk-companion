import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

struct PanelLensTests {
    @Test func aStillPressShowsTheLensAtThePhotoPoint() {
        var press = PanelPress(content: CGRect(x: 10, y: 20, width: 200, height: 100), bounds: CGRect(x: 0, y: 0, width: 220, height: 140))
        let started = Date()
        press.armedAt = started
        press.track(CGPoint(x: 112, y: 72), from: CGPoint(x: 110, y: 70))
        press.arm(started)
        #expect(press.lens?.fraction == CGPoint(x: 0.51, y: 0.52))
        press.track(CGPoint(x: 210, y: 120), from: CGPoint(x: 110, y: 70))
        // Once up, it follows the finger, held to the photo's edges.
        #expect(press.lens?.fraction == CGPoint(x: 1, y: 1))
        // However far the finger goes, the lens stays until it lifts.
        press.track(CGPoint(x: 900, y: -400), from: CGPoint(x: 110, y: 70))
        #expect(press.lens?.location == CGPoint(x: 900, y: -400))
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

    @Test func theLensFloatsAboveTheFingerAsOnTheWeb() {
        // The visible part of the page, in the viewer's space: the photo starts 120 pt below its top.
        let visible = CGRect(x: 0, y: -120, width: 360, height: 700)
        // 24 pt above the finger, even past the photo's top edge.
        #expect(PanelLens.center(for: CGPoint(x: 180, y: 60), in: visible) == CGPoint(x: 180, y: -34))
        // When that would leave the visible top: 24 pt below the finger, never on it.
        #expect(PanelLens.center(for: CGPoint(x: 180, y: 10), in: visible) == CGPoint(x: 180, y: 104))
        // Near the bottom of a short photo it still goes above, not clamped onto the finger.
        #expect(PanelLens.center(for: CGPoint(x: 180, y: 250), in: visible) == CGPoint(x: 180, y: 156))
        // Held inside sideways.
        #expect(PanelLens.center(for: CGPoint(x: 5, y: 300), in: visible).x == 74)
        #expect(PanelLens.center(for: CGPoint(x: 358, y: 300), in: visible).x == 286)
    }

    @MainActor
    @Test func aLongDragKeepsTilting() {
        let short = ScanLensOverlay.tilt(from: CGPoint(x: 100, y: 100), to: CGPoint(x: 110, y: 95))
        #expect(abs(short.x - 0.12) < 1e-9 && abs(short.y + 0.06) < 1e-9)
        // A quarter of the screen across still turns (the scene holds it at its limit) instead of leaving 3D.
        let long = ScanLensOverlay.tilt(from: CGPoint(x: 100, y: 100), to: CGPoint(x: 200, y: 100))
        #expect(long.x > ScanLensScene.maxTilt)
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
