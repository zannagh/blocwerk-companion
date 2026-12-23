import Foundation
import Testing
@testable import Blocwerk

/// Signing in with a recovery code instead of the authenticator's code.
@MainActor
struct RecoveryCodeSignInTests {
    private nonisolated static let right = "ABCDEFGH23456789"

    private func model(_ code: String) -> PasswordSignInModel {
        let model = PasswordSignInModel(login: "anna", step: .recoveryCode)
        model.password = "secret-1"
        model.code = code
        return model
    }

    @Test func aCodeIsReadHoweverItIsWritten() {
        #expect(RecoveryCode.read(" abcd-efgh 2345–6789\n") == Self.right)
        #expect(RecoveryCode.read("ABCD-EFGH-2345-678") == nil)
        #expect(RecoveryCode.read("ABCD-EFGH-2345-6780") == nil)
        #expect(RecoveryCode.read("123456") == nil)
    }

    @Test func fromTheAuthenticatorsCodeToARecoveryCode_signsIn() async throws {
        let (auth, credentials, base) = await PasswordSignInTests.makeStore { request in
            let body = (try? JSONSerialization.jsonObject(with: request.httpBody ?? Data())) as? [String: Any]
            return body?["totpCode"] as? String == Self.right
                ? (200, Data(PasswordSignInTests.issued.utf8))
                : (400, Data(#"{"error":"totp_required"}"#.utf8))
        }
        let model = PasswordSignInModel(login: "anna")
        model.password = "secret-1"
        await model.submit(with: auth)
        #expect(model.step == .code)

        model.code = "123"
        model.switchCode()
        #expect(model.step == .recoveryCode && model.code.isEmpty && !model.canSubmit)
        model.code = "abcd-efgh-2345-6789"
        await model.submit(with: auth)

        #expect(model.finished && model.code.isEmpty && model.password.isEmpty)
        #expect(try credentials.key(for: base) == "bwk_password")
    }

    @Test func whatCannotBeACode_isNotSent() async throws {
        let (auth, _, base) = await PasswordSignInTests.makeStore { _ in (400, Data(#"{"error":"invalid_totp"}"#.utf8)) }
        let model = model("ABCD-EFGH-2345-6780")
        await model.submit(with: auth)
        #expect(model.message == RecoveryCode.sentence)
        #expect(model.code == "ABCD-EFGH-2345-6780" && !model.isWorking)
        #expect(try PasswordSignInTests.sentBodies(base).isEmpty)
    }

    @Test func aWrongOrUsedCode_asksForAnotherOne() async {
        let (auth, _, _) = await PasswordSignInTests.makeStore { _ in (400, Data(#"{"error":"invalid_totp"}"#.utf8)) }
        let model = model(Self.right)
        await model.submit(with: auth)
        #expect(model.step == .recoveryCode && model.code.isEmpty && !model.password.isEmpty)
        #expect(model.message?.contains("Each recovery code works only once") == true)
        model.switchCode()
        #expect(model.step == .code && model.message == nil)
    }

    @Test func theLastCode_goesOnInTheBrowser_withTheInstancesSentence() async {
        let (auth, _, _) = await PasswordSignInTests.makeStore { _ in
            (400, Data(#"{"error":"last_recovery_code","message":"This is your last recovery code."}"#.utf8))
        }
        let model = model(Self.right)
        await model.submit(with: auth)
        #expect(model.step == .browser && !model.finished && !model.canSubmit)
        #expect(model.message == "This is your last recovery code.")
        #expect(model.password.isEmpty && model.code.isEmpty)
        #expect(auth.state == .signedOut)
    }

    @Test func theLastCode_withoutASentence_saysThatTwoFactorGoesOff() {
        #expect(PasswordSignInError.lastRecoveryCode(nil).message?.contains("switches two-factor off") == true)
    }
}
