import Foundation
import LocalAuthentication
import Security
import SwiftUI
import Testing
@testable import Blocwerk

@MainActor
struct FaceIDTests {
    private let base = URL(string: "https://x.test")!
    private let other = URL(string: "https://y.test")!

    private func settings() throws -> AppSettings {
        AppSettings(defaults: try #require(UserDefaults(suiteName: "tests-\(UUID().uuidString)")))
    }

    // MARK: The lock

    @Test func anArmedLockOpensLockedAndUnlocksWithFaceID() async {
        let faceID = FakeBiometricAuthenticator()
        let lock = AppLock(armed: true, authenticator: faceID)
        #expect(lock.isLocked)
        await lock.unlock()
        #expect(!lock.isLocked)
        #expect(faceID.reasons == ["Unlock Blocwerk"])
        BiometricContext.shared.clear()
    }

    @Test func aRefusedCheckKeepsTheLockAndSaysWhy() async {
        let faceID = FakeBiometricAuthenticator()
        faceID.result = .failure("Face ID did not recognise you. Try again.")
        let lock = AppLock(armed: true, authenticator: faceID)
        await lock.unlock()
        #expect(lock.isLocked)
        #expect(lock.failure == "Face ID did not recognise you. Try again.")
    }

    @Test func anUnarmedLockNeverLocks() {
        let lock = AppLock(armed: false, authenticator: FakeBiometricAuthenticator())
        #expect(!lock.isLocked)
        lock.scenePhaseChanged(.background, now: Date(timeIntervalSince1970: 0))
        lock.scenePhaseChanged(.active, now: Date(timeIntervalSince1970: 10_000))
        #expect(!lock.isLocked)
    }

    @Test func theLockClosesAfterTheTimeoutAwayAndNotBefore() async {
        let lock = AppLock(armed: true, authenticator: FakeBiometricAuthenticator())
        await lock.unlock()
        let left = Date(timeIntervalSince1970: 1_000)
        lock.scenePhaseChanged(.background, now: left)
        lock.scenePhaseChanged(.active, now: left.addingTimeInterval(AppLock.timeout - 1))
        #expect(!lock.isLocked)
        lock.scenePhaseChanged(.background, now: left)
        lock.scenePhaseChanged(.active, now: left.addingTimeInterval(AppLock.timeout + 1))
        #expect(lock.isLocked)
        BiometricContext.shared.clear()
    }

    @Test func aControlCenterPullDoesNotCountAsLeaving() async {
        let lock = AppLock(armed: true, authenticator: FakeBiometricAuthenticator())
        await lock.unlock()
        lock.scenePhaseChanged(.inactive, now: Date(timeIntervalSince1970: 0))
        lock.scenePhaseChanged(.active, now: Date(timeIntervalSince1970: 5_000))
        #expect(!lock.isLocked)
        BiometricContext.shared.clear()
    }

    @Test func disarmingOpensTheLock() {
        let lock = AppLock(armed: true, authenticator: FakeBiometricAuthenticator())
        lock.disarm()
        #expect(!lock.isLocked && !lock.isArmed)
    }

    // MARK: The switch

    private func makeSwitch(
        faceID: FakeBiometricAuthenticator = FakeBiometricAuthenticator(), credentials: RecordingCredentialStore = RecordingCredentialStore()
    ) throws -> (FaceIDSwitch, AppSettings, AppLock, RecordingCredentialStore) {
        let settings = try settings()
        let lock = AppLock(armed: false, authenticator: faceID)
        let model = FaceIDSwitch(
            settings: settings, credentials: credentials, lock: lock, authenticator: faceID, instances: { [base, other] in [base, other] })
        return (model, settings, lock, credentials)
    }

    @Test func turningOnMovesEveryKeyAndArmsTheLock() async throws {
        let credentials = RecordingCredentialStore()
        try credentials.save("bwk_a", for: base)
        try credentials.save("bwk_b", for: other)
        let before = credentials.saves
        let (model, settings, lock, _) = try makeSwitch(credentials: credentials)
        await model.setEnabled(true)
        #expect(settings.usesFaceID)
        #expect(lock.isArmed)
        #expect(!lock.isLocked)
        #expect(credentials.saves == before + 2)
        #expect(model.message == nil)
        BiometricContext.shared.clear()
    }

    @Test func faceIDThatIsNotSetUpStaysOffWithItsReason() async throws {
        let faceID = FakeBiometricAuthenticator()
        faceID.available = .unavailable("Face ID is not set up on this iPhone. Set it up in Settings > Face ID & Passcode.")
        let (model, settings, lock, credentials) = try makeSwitch(faceID: faceID)
        await model.setEnabled(true)
        #expect(!settings.usesFaceID && !lock.isArmed)
        #expect(model.message == "Face ID is not set up on this iPhone. Set it up in Settings > Face ID & Passcode.")
        #expect(credentials.saves == 0)
        #expect(faceID.reasons.isEmpty)
    }

    @Test func aRefusedCheckKeepsFaceIDOff() async throws {
        let faceID = FakeBiometricAuthenticator()
        faceID.result = .failure("Face ID was cancelled.")
        let (model, settings, _, _) = try makeSwitch(faceID: faceID)
        await model.setEnabled(true)
        #expect(!settings.usesFaceID)
        #expect(model.message == "Face ID was cancelled.")
    }

    @Test func keysThatCannotMoveLeaveFaceIDOff() async throws {
        let credentials = RecordingCredentialStore()
        try credentials.save("bwk_a", for: base)
        credentials.failOnSave = true
        let (model, settings, lock, _) = try makeSwitch(credentials: credentials)
        await model.setEnabled(true)
        #expect(!settings.usesFaceID && !lock.isArmed)
        #expect(model.message == "The keys could not be moved behind the lock. The lock stays off.")
    }

    @Test func aKeyThatCannotMoveSendsTheOnesAlreadyMovedBack() async throws {
        let credentials = RecordingCredentialStore()
        try credentials.save("bwk_a", for: base)
        try credentials.save("bwk_b", for: other)
        credentials.failFor = other
        let before = credentials.saves
        let (model, settings, lock, _) = try makeSwitch(credentials: credentials)
        await model.setEnabled(true)
        // The first key moved and went back; the setting and the lock stayed as they were.
        #expect(credentials.saves == before + 2)
        #expect(!settings.usesFaceID && !lock.isArmed && !lock.isLocked)
        #expect(model.message == "The keys could not be moved behind the lock. The lock stays off.")
    }

    @Test func turningOffThatFailsKeepsTheLockOn() async throws {
        let credentials = RecordingCredentialStore()
        try credentials.save("bwk_a", for: base)
        let (model, settings, lock, _) = try makeSwitch(credentials: credentials)
        await model.setEnabled(true)
        credentials.failOnSave = true
        await model.setEnabled(false)
        #expect(settings.usesFaceID && lock.isArmed)
        #expect(model.message == "The keys could not be moved out from behind the lock. The lock stays on.")
        BiometricContext.shared.clear()
    }

    @Test func theCoverShowsWhileLockedAndWhileTheAppIsNotActive() async {
        let lock = AppLock(armed: true, authenticator: FakeBiometricAuthenticator())
        #expect(lock.showsCover)
        await lock.unlock()
        #expect(!lock.showsCover)
        lock.setActive(false)
        #expect(lock.showsCover)
        lock.setActive(true)
        #expect(!lock.showsCover)
        let off = AppLock(armed: false, authenticator: FakeBiometricAuthenticator())
        off.setActive(false)
        #expect(!off.showsCover)
        BiometricContext.shared.clear()
    }

    @Test func turningOffMovesTheKeysBackAndOpensTheLock() async throws {
        let credentials = RecordingCredentialStore()
        try credentials.save("bwk_a", for: base)
        let (model, settings, lock, _) = try makeSwitch(credentials: credentials)
        await model.setEnabled(true)
        let afterOn = credentials.saves
        await model.setEnabled(false)
        #expect(!settings.usesFaceID && !lock.isArmed)
        #expect(credentials.saves == afterOn + 1)
        BiometricContext.shared.clear()
    }

    @Test func aSwitchToTheStateItAlreadyHasDoesNothing() async throws {
        let (model, _, _, credentials) = try makeSwitch()
        await model.setEnabled(false)
        #expect(credentials.saves == 0)
    }

    // MARK: The Keychain item

    @Test func aKeyBehindFaceIDHasAnAccessControlAndNoPlainAccessibility() throws {
        let item = try KeychainCredentialStore.newItem(for: base, key: "k", behindFaceID: true, service: "s")
        #expect(item[kSecAttrAccessControl as String] != nil)
        #expect(item[kSecAttrAccessible as String] == nil)
        #expect(item[kSecAttrAccount as String] as? String == "https://x.test")
        #expect(item[kSecValueData as String] as? Data == Data("k".utf8))
    }

    @Test func anOrdinaryKeyIsReadableAfterTheFirstUnlockOnThisDevice() throws {
        let item = try KeychainCredentialStore.newItem(for: base, key: "k", behindFaceID: false, service: "s")
        #expect(item[kSecAttrAccessControl as String] == nil)
        #expect(item[kSecAttrAccessible as String] as? String == kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly as String)
    }

    @Test func theSettingIsWhatTheKeychainStoreAsks() throws {
        let suite = "tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let store = KeychainCredentialStore(protectsWithFaceID: {
            UserDefaults(suiteName: suite)?.bool(forKey: AppSettings.faceIDKey) ?? false
        })
        defaults.set(true, forKey: AppSettings.faceIDKey)
        #expect(store.protectsWithFaceID())
        defaults.set(false, forKey: AppSettings.faceIDKey)
        #expect(!store.protectsWithFaceID())
    }

    @Test func faceIDRefusalsHaveTheirSentences() {
        func message(_ code: LAError.Code) -> String {
            SystemBiometricAuthenticator.message(for: NSError(domain: LAError.errorDomain, code: code.rawValue))
        }
        #expect(message(.biometryNotEnrolled) == "Face ID is not set up on this iPhone. Set it up in Settings > Face ID & Passcode.")
        #expect(message(.biometryLockout) == "Face ID is locked. Unlock the iPhone with its passcode first.")
        #expect(message(.userCancel) == "Face ID was cancelled.")
        #expect(message(.authenticationFailed) == "Face ID did not recognise you. Try again.")
        #expect(message(.passcodeNotSet) == "Set a passcode on this iPhone first: the lock needs one.")
        #expect(message(.biometryNotAvailable) == "Face ID and the passcode are not available on this iPhone.")
    }

    @Test func theContextIsKeptAndClearedForTheKeychain() {
        let context = LAContext()
        BiometricContext.shared.current = context
        #expect(BiometricContext.shared.current === context)
        BiometricContext.shared.clear()
        #expect(BiometricContext.shared.current == nil)
    }
}
