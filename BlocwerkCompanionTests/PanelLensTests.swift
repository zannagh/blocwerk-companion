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

    @Test func theLensStaysInsideThePhotoAsTheViewerShowsIt() {
        // Zoomed in: the photo is larger than the viewer, which the page scrolled half out of sight.
        let press = PanelPress(content: CGRect(x: -100, y: -50, width: 600, height: 400), bounds: CGRect(x: 0, y: 120, width: 360, height: 120))
        #expect(press.lensArea == CGRect(x: 0, y: 120, width: 360, height: 120))
        // Not zoomed, letterboxed: the photo alone.
        let small = PanelPress(content: CGRect(x: 30, y: 0, width: 300, height: 240), bounds: CGRect(x: 0, y: 0, width: 360, height: 240))
        #expect(small.lensArea == CGRect(x: 30, y: 0, width: 300, height: 240))
        #expect(PanelPress(content: .zero, bounds: CGRect(x: 0, y: 0, width: 10, height: 10)).lensArea == .zero)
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
