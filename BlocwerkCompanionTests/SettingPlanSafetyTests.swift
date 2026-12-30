import Foundation
import Testing
@testable import Blocwerk

/// A date takes boulders off the wall: none is set by a tap nobody meant, and none is called unset while it may stand.
@MainActor
struct SettingPlanSafetyTests {
    private nonisolated static let gym = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000a001")!
    private nonisolated static let cave = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000e002")!
    private nonisolated static let day = CalendarDay(year: 2027, month: 1, day: 9)

    private nonisolated static func plan(caveDay: String?) -> String {
        """
        {"timeZoneId":"Europe/Berlin","usualFinishBy":"18:00:00","runs":true,"today":"2026-12-26","sections":[
        {"sectionId":"\(cave)","name":"Cave","day":\(caveDay.map { "\"\($0)\"" } ?? "null"),"finishBy":"18:00:00"}]}
        """
            .replacingOccurrences(of: #""finishBy":"18:00:00"}"#, with: #""finishBy":"18:00:00","resetToday":0,"boulders":11}"#)
    }

    /// The plan's page, read once; then every change is answered by `change` and every later read by `later`.
    private func opened(
        change: Int, later: @escaping @Sendable () -> (Int, String)
    ) async -> (SettingPlanModel, URL) {
        let reads = Count()
        let (session, base) = StubURLProtocol.session { request in
            guard request.url!.path().contains("/setting-plan") else {
                return (404, Data())
            }
            if request.httpMethod != "GET" {
                return (change, Data(change == 400 ? #"{"message":"Pick a day after today."}"#.utf8 : "".utf8))
            }
            let (status, text) = reads.next() == 1 ? (200, Self.plan(caveDay: nil)) : later()
            return (status, Data(text.utf8))
        }
        let model = SettingPlanModel(
            gymId: Self.gym, service: APIGymService(client: APIClient(baseURL: base, session: session)))
        await model.load()
        model.pick(zone: "Europe/Berlin")
        return (model, base)
    }

    @Test(arguments: [502, 504])
    func aLostAnswerShowsWhatStands(status: Int) async {
        let (model, _) = await opened(change: status) { (200, Self.plan(caveDay: "2027-01-09")) }
        await model.set([Self.cave], on: Self.day, finishBy: nil, at: .section(Self.cave))
        #expect(model.plan?.section(Self.cave)?.day == Self.day)
        #expect(model.error == SettingPlanModel.readAgain && model.said == nil)
    }

    @Test func aLostAnswerThatCannotBeReadBackIsCalledUnknown() async {
        let (model, _) = await opened(change: 502) { (502, "") }
        await model.clear(Self.cave)
        #expect(model.error == SettingPlanModel.unknown && model.said == nil)
    }

    @Test func onlyARefusalSaysItWasNotSet() async {
        let (model, base) = await opened(change: 400) { (200, Self.plan(caveDay: nil)) }
        await model.set([Self.cave], on: Self.day, finishBy: nil, at: .section(Self.cave))
        #expect(model.error == "Pick a day after today.")
        #expect(StubURLProtocol.recorded(for: base).last?.httpMethod == "PUT")
    }

    @Test func severalSectionsHaveNoDayUntilOneIsPicked() async {
        let (model, base) = await opened(change: 204) { (200, Self.plan(caveDay: nil)) }
        model.tick(Self.cave, true)
        #expect(model.dayForTicked == nil)
        await model.setTicked()
        #expect(!StubURLProtocol.recorded(for: base).contains { $0.httpMethod == "PUT" })
        #expect(SettingPlanContent.severalTitle(day: nil, names: "Cave", count: 1) == "Set for 1 section")
        #expect(SettingPlanContent.severalTitle(day: Self.day, names: "Cave, Slab", count: 2) == "Set Sat 9 Jan for Cave, Slab")
    }

    @Test func aPickedDayIsForgottenAndOneThatPassedDoesNotCount() async {
        let (model, _) = await opened(change: 204) { (200, Self.plan(caveDay: nil)) }
        model.tick(Self.cave, true)
        model.pick(severalDay: CalendarDay(year: 2026, month: 12, day: 26))
        #expect(model.dayForTicked == nil)
        model.pick(severalDay: Self.day)
        #expect(model.dayForTicked == Self.day)
        model.tick(Self.cave, false)
        #expect(model.severalDay == nil)
    }

    private final class Count: @unchecked Sendable {
        private let lock = NSLock()
        private var value = 0

        func next() -> Int {
            lock.withLock {
                value += 1
                return value
            }
        }
    }
}
