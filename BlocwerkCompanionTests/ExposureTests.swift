import Testing
@testable import Blocwerk

struct ExposureTests {
    private let limits = ExposureLimits.wide

    @Test func startsAtISO800AndAFiveHundredth() {
        let controller = ExposureController(limits: limits)

        #expect(controller.initial == ExposureSetting(duration: 1.0 / 500, iso: 800))
    }

    @Test func aWallNearTheTargetIsLeftAlone() {
        var controller = ExposureController(limits: limits)

        #expect(controller.next(luma: 0.42, current: controller.initial, at: 0) == nil)
        #expect(controller.next(luma: 0.36, current: controller.initial, at: 1) == nil)
    }

    @Test func aDarkerWallLengthensTheShutterFirst() throws {
        var controller = ExposureController(limits: limits)

        let proposed = controller.next(luma: 0.21, current: controller.initial, at: 0)
        let next = try #require(proposed)

        #expect(next.iso == 800)
        #expect(next.duration > 1.0 / 500 && next.duration < 1.0 / 300)
    }

    @Test func pastAQuarterOfAHundredthISORisesButNotPast1600() {
        var controller = ExposureController(limits: limits)
        var setting = controller.initial
        var time = 0.0
        var seen: [ExposureSetting] = []
        for _ in 0..<20 {
            time += 1
            // A wall three stops too dark for whatever is set: it never catches up.
            if let next = controller.next(luma: 0.05, current: setting, at: time) {
                setting = next
                seen.append(next)
            }
        }

        #expect(seen.allSatisfy { $0.duration <= 1.0 / 250 + 1e-9 })
        #expect(seen.allSatisfy { $0.iso <= 1600 })
        #expect(seen.allSatisfy { $0.iso == 800 || abs($0.duration - 1.0 / 250) < 1e-9 })
        #expect(setting == ExposureSetting(duration: 1.0 / 250, iso: 1600))
    }

    @Test func aBrightWallLowersISOAndKeepsAFiveHundredth() throws {
        var controller = ExposureController(limits: limits)

        let proposed = controller.next(luma: 0.9, current: controller.initial, at: 0)
        let next = try #require(proposed)

        #expect(next.duration == 1.0 / 500)
        #expect(next.iso < 800 && next.iso > limits.lowestISO)
    }

    /// Scan 2's gym: the old split gave 1/2300 s at ISO 800; the same light is 1/500 s at ISO 175.
    @Test func plentyOfLightBuysLessNoiseNotAShorterShutter() {
        let controller = ExposureController(limits: limits)

        let setting = controller.split(800.0 / 2300)

        #expect(setting.duration == 1.0 / 500)
        #expect(abs(setting.iso - 800.0 * 500 / 2300) < 0.5)
    }

    @Test func onlyAtTheLowestISODoesTheShutterGetShorter() {
        let controller = ExposureController(limits: limits)

        let setting = controller.split(25.0 / 4000)

        #expect(setting.iso == limits.lowestISO)
        #expect(abs(setting.duration - 1.0 / 4000) < 1e-9)
        #expect(controller.split(1e-9).duration == limits.shortestDuration)
    }

    @Test func changesComeAtMostTwiceASecond() {
        var controller = ExposureController(limits: limits)
        let first = controller.next(luma: 0.2, current: controller.initial, at: 10)

        #expect(first != nil)
        #expect(controller.next(luma: 0.2, current: first ?? controller.initial, at: 10.3) == nil)
        #expect(controller.next(luma: 0.2, current: first ?? controller.initial, at: 10.6) != nil)
    }

    @Test func staysWithinWhatTheFormatAllows() {
        let narrow = ExposureLimits(shortestDuration: 1.0 / 1000, longestDuration: 1.0 / 30, lowestISO: 50, highestISO: 1200)
        let controller = ExposureController(limits: narrow)

        #expect(controller.split(1.0 / 250 * 3000).iso == 1200)
        let normal = controller.split(1.0 / 500 * 100)
        #expect(normal.duration == 1.0 / 500 && abs(normal.iso - 100) < 0.01)
        let bright = controller.split(1.0 / 1000 * 50)
        #expect(abs(bright.duration - 1.0 / 1000) < 1e-9 && bright.iso == 50)
        #expect(narrow.clamped(ExposureSetting(duration: 1, iso: 10)) == ExposureSetting(duration: 1.0 / 30, iso: 50))
    }
}

struct LowLightTests {
    private let controller = ExposureController(limits: .wide)

    @Test func lowOnlyAtTheSlowestSettingAndStillDark() {
        let slowest = ExposureSetting(duration: 1.0 / 250, iso: 1600)

        #expect(controller.isLightLow(luma: 0.2, current: slowest))
        #expect(!controller.isLightLow(luma: 0.4, current: slowest))
        // Not yet at the slowest setting: the exposure can still follow.
        #expect(!controller.isLightLow(luma: 0.2, current: ExposureSetting(duration: 1.0 / 250, iso: 800)))
        #expect(!controller.isLightLow(luma: 0.05, current: ExposureSetting(duration: 1.0 / 2300, iso: 800)))
    }
}

struct WallMeterTests {
    /// 160 × 90 luma: the left half 50, the right half 200.
    private func plane() -> [UInt8] {
        (0..<90).flatMap { _ in (0..<160).map { $0 < 80 ? UInt8(50) : UInt8(200) } }
    }

    private func luma(_ mask: WallMask?) -> Float? {
        plane().withUnsafeBytes { WallMeter.luma(of: $0, width: 160, height: 90, bytesPerRow: 160, mask: mask) }
    }

    @Test func metersOnlyTheWallCells() throws {
        var mask = WallMask()
        let intrinsics = CameraIntrinsics(fx: 100, fy: 100, cx: 80, cy: 45, width: 160, height: 90)
        for x in stride(from: Float(85), to: 160, by: 10) {
            for y in stride(from: Float(5), to: 90, by: 10) {
                mask.mark(ProjectedPoint(pixel: [x, y], depth: 1), in: intrinsics)
            }
        }

        let wall = try #require(luma(mask))

        #expect(abs(wall - 200.0 / 255) < 0.01)
    }

    @Test func withoutWallInViewTheMiddleCountsMost() throws {
        let middle = try #require(luma(nil))

        #expect(middle > 50.0 / 255 && middle < 200.0 / 255)
    }

    @Test func theWallMaskComesFromTheVisibleWall() {
        var map = SurfelMap()
        map.setMesh(CoverageFixtures.wallMesh())
        let camera = CoverageFixtures.camera(at: [1, 0.5, 0], lookingAt: [1, 0.5, -2])

        let mask = map.wallMask(from: camera, visibility: AlwaysVisible())

        #expect(mask.count > 4)
        #expect(mask.contains(column: WallMask.columns / 2, row: WallMask.rows / 2))
        #expect(!mask.contains(column: 0, row: 0))
    }
}
