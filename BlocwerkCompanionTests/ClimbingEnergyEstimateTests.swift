import Foundation
import Testing
@testable import Blocwerk

/// The estimate's maths, the attempts it counts and the body weight it uses.
struct ClimbingEnergyEstimateTests {
    private func kcal(_ attempts: Int, minutes: Double, kg: Double = 70) -> Double {
        ClimbingEnergyEstimate.kilocalories(attempts: attempts, session: minutes * 60, kilograms: kg)
    }

    /// 30 attempts are 20 minutes at 8.8 MET, the other 40 at 1.8, less 1 MET resting over the hour.
    @Test func anHourWithThirtyAttempts() {
        let expected = (8.8 * 20 / 60 + 1.8 * 40 / 60 - 1.0) * 70
        #expect(abs(kcal(30, minutes: 60) - expected) < 0.001)
        #expect(abs(kcal(30, minutes: 60) - 219.33) < 0.01)
    }

    @Test func noAttempts_isTheRestLessResting() {
        #expect(abs(kcal(0, minutes: 60) - 0.8 * 70) < 0.001)
    }

    @Test func moreAttemptsThanTheSessionHolds_areClampedToItsLength() {
        #expect(abs(kcal(500, minutes: 60) - 7.8 * 70) < 0.001)
        #expect(kcal(90, minutes: 60) == kcal(1_000, minutes: 60))
    }

    @Test func itScalesWithWeight() {
        #expect(abs(kcal(30, minutes: 60, kg: 140) - 2 * kcal(30, minutes: 60)) < 0.001)
    }

    @Test func theHigherOfLoggedAndEntered_andASkipKeepsWhatWasLogged() {
        #expect(ClimbingEnergyEstimate.attempts(logged: 12, entered: 30) == 30)
        #expect(ClimbingEnergyEstimate.attempts(logged: 12, entered: 5) == 12)
        #expect(ClimbingEnergyEstimate.attempts(logged: 12, entered: nil) == 12)
    }

    @Test func weight_fromHealthThenEnteredThenSeventy() {
        #expect(HealthBodyWeight.resolve(health: 82, entered: 64) == 82)
        #expect(HealthBodyWeight.resolve(health: nil, entered: 64) == 64)
        #expect(HealthBodyWeight.resolve(health: nil, entered: nil) == 70)
    }

    @Test func theWeight_isShownAndTypedInTheLocalesUnit_andKeptInKilograms() throws {
        #expect(HealthBodyWeight.unit(Locale(identifier: "en_US")) == .pounds)
        #expect(HealthBodyWeight.unit(Locale(identifier: "de_DE")) == .kilograms)
        let kg = try #require(HealthBodyWeight.parse("154", unit: .pounds))
        #expect(abs(kg - 69.853) < 0.001)
        #expect(HealthBodyWeight.parse("70", unit: .kilograms) == 70)
        #expect(HealthBodyWeight.label(70, unit: .kilograms) == "70 kg")
        #expect(HealthBodyWeight.label(kg, unit: .pounds) == "154 lb")
    }

    @Test func anEnteredWeight_isKeptAndForgotten() throws {
        let defaults = try #require(UserDefaults(suiteName: "weight-\(UUID().uuidString)"))
        #expect(HealthBodyWeight.entered(defaults) == nil && !HealthBodyWeight.wasAsked(defaults))
        HealthBodyWeight.enter(HealthBodyWeight.parse("64,5", unit: .kilograms), defaults)
        #expect(HealthBodyWeight.entered(defaults) == 64.5 && HealthBodyWeight.wasAsked(defaults))
        HealthBodyWeight.enter(HealthBodyWeight.parse("7", unit: .kilograms), defaults)
        #expect(HealthBodyWeight.entered(defaults) == nil)
    }
}
