import Testing
import simd
@testable import Blocwerk

/// Green means hold level: a steady view from close enough (17 px/cm) and a second view 25°
/// away. A far pass never turns anything green.
struct GreenRuleTests {
    /// The 1x camera's 4K focal length.
    private let fx: Float = 2550

    @Test func seventeenPixelsPerCentimetreIsAboutOneAndAHalfMetres() {
        let close = ViewSample(bin: .frontal, direction: [0, 0, 1], cosine: 1, distance: 1.5)
        let far = ViewSample(bin: .frontal, direction: [0, 0, 1], cosine: 1, distance: 1.55)
        #expect(close.millimetresPerPixel(focalLength: fx) <= CoverageRules.greenMillimetresPerPixel)
        #expect(far.millimetresPerPixel(focalLength: fx) > CoverageRules.greenMillimetresPerPixel)
    }

    @Test func farViewsFromManyAnglesStayYellow() {
        var views = SurfelViews()
        for degrees in stride(from: Float(-40), through: 40, by: 20) {
            let view = CoverageFixtures.view(degrees: degrees, distance: 2.7)
            views.add(
                view, millimetresPerPixel: view.millimetresPerPixel(focalLength: fx),
                greenMillimetresPerPixel: CoverageRules.greenMillimetresPerPixel)
        }
        #expect(views.status(facesDown: false) == .yellow)
        #expect(HintNeed(views: views, facesDown: false, greenMillimetresPerPixel: CoverageRules.greenMillimetresPerPixel) == .closer)
    }

    @Test func aCloseViewWhileMovingFastIsNotSharp() {
        var views = SurfelViews()
        let green = CoverageRules.greenMillimetresPerPixel
        views.add(CoverageFixtures.view(degrees: 0), millimetresPerPixel: 0.4, greenMillimetresPerPixel: green, isSteady: false)
        views.add(CoverageFixtures.view(degrees: 40), millimetresPerPixel: 0.4, greenMillimetresPerPixel: green, isSteady: false)
        #expect(views.status(facesDown: false) == .yellow)
        #expect(!views.hasSharpView)
        #expect(HintNeed(views: views, facesDown: false, greenMillimetresPerPixel: green) == .steadier)

        views.add(CoverageFixtures.view(degrees: 0), millimetresPerPixel: 0.45, greenMillimetresPerPixel: green)
        #expect(views.status(facesDown: false) == .green)
    }

    @Test func obliqueViewsAreNotPenalisedBeyondTheirDistance() {
        let oblique = ViewSample(bin: .fromLeft, direction: [-0.87, 0, 0.5], cosine: 0.5, distance: 1)
        #expect(abs(oblique.millimetresPerPixel(focalLength: 2000) - 0.5) < 1e-4)
    }

    @Test func stepBackShowsOnlyWhereTheDepthSensorEnds() {
        func hint(_ distance: Float) -> CaptureHint? {
            CaptureGuidance.hint(for: GuidanceInput(
                observation: FrameObservation(counted: true, seenPatches: 10, medianDistance: distance),
                exposureDuration: 0.002, target: nil))
        }
        #expect(hint(0.45) == .stepBack)
        // Close strips are filmed at 0.5–0.8 m too: no nag there.
        #expect(hint(0.55) == nil)
    }

    @Test func finishIsProminentOnceEnoughIsGreenOrAllStagesAreDone() {
        var display = CoverageDisplay()
        display.summary.area = [.green: 8, .red: 2]
        #expect(!display.suggestsFinish)
        display.stage.isComplete = true
        #expect(display.suggestsFinish)
        display.stage.isComplete = false
        display.summary.area = [.green: 9.5, .red: 0.5]
        #expect(display.suggestsFinish)
    }

    @Test func onceAllStagesAreDoneOnlyFinishShows() {
        func hint(distance: Float?, exposure: Double) -> CaptureHint? {
            CaptureGuidance.hint(for: GuidanceInput(
                observation: FrameObservation(counted: true, seenPatches: 10, medianDistance: distance),
                exposureDuration: exposure, target: .stage(.allDone)))
        }
        #expect(hint(distance: nil, exposure: 0.002) == .stage(.allDone))
        #expect(hint(distance: 0.3, exposure: 1.0 / 30) == .stage(.allDone))
    }
}
