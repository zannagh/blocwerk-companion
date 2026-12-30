import Foundation
import Testing
@testable import Blocwerk

/// The app's side of the API contract: it says its version on every request, reads the instance's, and tells
/// "update required" apart from "this server is older than the app".
struct ContractTests {
    private let app = ContractVersion(major: 1, minor: 1)

    private func served(_ current: String, oldest: String) -> ServedContract {
        ServedContract(current: ContractVersion(current)!, oldest: ContractVersion(oldest)!)
    }

    @Test func versionsCompareByMajorAndMinorOnly() {
        #expect(ContractVersion("1.1.0") == ContractVersion("1.1.9"))
        #expect(ContractVersion("1.9.0")! < ContractVersion("1.10.0")!)
        #expect(ContractVersion("1.9.0")! < ContractVersion("2.0.0")!)
        #expect(ContractVersion("v1") == nil)
        #expect(ContractVersion("1") == nil)
    }

    @Test func standingFollowsTheOverlap() {
        #expect(ContractStanding.of(app: app, served: served("1.1.0", oldest: "1.0.0")) == .compatible)
        #expect(ContractStanding.of(app: app, served: served("1.4.0", oldest: "1.0.0")) == .compatible)
        #expect(ContractStanding.of(app: app, served: served("1.0.0", oldest: "1.0.0")) == .serverOlder)
        #expect(ContractStanding.of(app: app, served: served("2.3.0", oldest: "2.0.0")) == .updateRequired)
    }

    @Test(arguments: [
        (200, #"{"contractVersion":"1.1.0","oldestContractVersion":"1.0.0"}"#, ContractStanding.compatible),
        (200, #"{"contractVersion":"2.0.0","oldestContractVersion":"2.0.0"}"#, ContractStanding.updateRequired),
        (200, #"{"contractVersion":"1.0.0","oldestContractVersion":"1.0.0"}"#, ContractStanding.serverOlder),
    ])
    func theCheckReadsTheInfoRoute(status: Int, body: String, expected: ContractStanding) async throws {
        let (session, base) = StubURLProtocol.session { _ in (status, Data(body.utf8)) }

        let standing = await ServerContractCheck(app: app, session: session).standing(of: base)

        #expect(standing == expected)
        let request = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(request.url?.path() == "/api/v1/info")
        #expect(request.value(forHTTPHeaderField: "Authorization") == nil)
    }

    @Test(arguments: [404, 500, 200, StubURLProtocol.offline])
    func theCheckSaysNothingWhenItCannotTell(status: Int) async {
        let (session, base) = StubURLProtocol.session { _ in (status, Data("<html>".utf8)) }

        #expect(await ServerContractCheck(app: app, session: session).standing(of: base) == nil)
    }

    @Test(arguments: [("1.1.0", false), ("1.2.0", true), ("2.0.0", true)])
    func gradesInBetweenInGymsNeedContractOneTwo(current: String, taken: Bool) {
        #expect(served(current, oldest: "1.0.0").takesInBetweenGradesInGyms == taken)
    }

    @Test(arguments: [("1.9.0", false), ("1.10.0", true), ("2.0.0", true)])
    func placesInSectionsNeedContractOneTen(current: String, taken: Bool) {
        #expect(served(current, oldest: "1.0.0").takesPlacesInSections == taken)
    }

    @Test(arguments: [("1.10.0", false), ("1.11.0", true), ("2.0.0", true)])
    func aWallInAGymNeedsContractOneEleven(current: String, taken: Bool) {
        #expect(served(current, oldest: "1.0.0").takesWallsInGyms == taken)
    }

    @Test @MainActor func whatAnInstanceServesIsKeptUntilAnotherIsAsked() async {
        let new = #"{"contractVersion":"1.2.0","oldestContractVersion":"1.0.0"}"#
        let (session, base) = StubURLProtocol.session { _ in (200, Data(new.utf8)) }
        let (_, silent) = StubURLProtocol.session { _ in (404, Data()) }
        let model = ContractNoticeModel(check: ServerContractCheck(app: app, session: session))

        await model.refresh(base)
        #expect(model.served?.takesInBetweenGradesInGyms == true)
        await model.refresh(silent)
        #expect(model.served == nil)
    }

    @Test func theAppNeedsNoMoreThanTheFirstContract() {
        #expect(AppContract.version == ContractVersion(major: 1, minor: 0))
    }

    @Test @MainActor func aMessageStaysDueUntilClosedAndIsToldOncePerInstance() async {
        let old = #"{"contractVersion":"1.0.0","oldestContractVersion":"1.0.0"}"#
        let (session, base) = StubURLProtocol.session { _ in (200, Data(old.utf8)) }
        let model = ContractNoticeModel(check: ServerContractCheck(app: app, session: session))

        await model.refresh(base)
        #expect(model.notice == .serverOlder)
        await model.refresh(base)
        #expect(model.notice == .serverOlder)
        model.dismiss()
        await model.refresh(base)
        #expect(model.notice == nil)
    }

    @Test func requestsNameTheAppAndItsContractVersion() async throws {
        let (session, base) = StubURLProtocol.session { _ in (204, Data()) }

        try await APIClient(baseURL: base, session: session).send("api/v1/me/api-key", method: "DELETE")

        let header = try #require(StubURLProtocol.recorded(for: base).first?.value(forHTTPHeaderField: "X-Blocwerk-Client"))
        // The form the server reads.
        #expect(header.wholeMatch(of: /ios\/\S+ \(contract \d+\.\d+\.\d+\)/) != nil)
        #expect(header.hasSuffix("(contract \(AppContract.text))"))
    }

    @Test func uploadsNameTheAppToo() async throws {
        let request = try await UploadRequestFactory.make(for: UploadTestKit.job(), client: UploadTestKit.client())

        #expect(request.value(forHTTPHeaderField: AppContract.headerName) == AppContract.headerValue)
    }

    @Test func onlyTheCodedRefusalMeansUpdateRequired() {
        let coded = Data(#"{"code":"client-update-required","permanent":false}"#.utf8)

        #expect(UpdateRequiredSignal.isUpdateRequired(status: 426, body: coded))
        #expect(!UpdateRequiredSignal.isUpdateRequired(status: 400, body: coded))
        #expect(!UpdateRequiredSignal.isUpdateRequired(status: 426, body: Data("Upgrade Required".utf8)))
    }

    @Test func aTooOldAppKeepsItsMarksAndUploads() {
        let body = Data(#"{"message":"Update the app.","code":"client-update-required","permanent":false}"#.utf8)

        #expect(HTTPMarkWriter.outcome(status: 426, body: body) == .needsUpdate)
        #expect(HTTPMarkWriter.outcome(status: 426, body: Data()) == .retry)
        #expect(UploadError.state(status: 426, body: body, isVideo: true)
            == .failed(message: "Update the app, then try again. Your file is kept.", permanent: false))
        // A scan upload is held, not stopped as refused and not tried over and over.
        let scan = ScanUploadError.answer(status: 426, body: body, retryAfter: nil)
        #expect(scan == .appTooOld)
        #expect(!scan.isRetryable)
    }
}
