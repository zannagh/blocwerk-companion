import Foundation
import Testing
@testable import Blocwerk

/// The weight typed in the app: kept in a file left out of backups, with an older build's moved there from the settings.
struct HealthWeightMemoryTests {
    private let suite = "weight-\(UUID().uuidString)"
    private let directory = FileManager.default.temporaryDirectory.appending(path: "weight-\(UUID().uuidString)", directoryHint: .isDirectory)

    private var memory: HealthWeightMemory {
        HealthWeightMemory(directory: directory, oldSuite: suite)
    }

    private func settings() throws -> UserDefaults {
        try #require(UserDefaults(suiteName: suite))
    }

    /// As an older build left it.
    private func leaveOld(_ kg: Double?, asked: Bool = true) throws {
        let settings = try settings()
        if let kg {
            settings.set(kg, forKey: "healthBodyWeightKg")
        }
        settings.set(asked, forKey: "healthBodyWeightAsked")
    }

    private func hasOld() throws -> Bool {
        let settings = try settings()
        return settings.object(forKey: "healthBodyWeightKg") != nil || settings.object(forKey: "healthBodyWeightAsked") != nil
    }

    /// A file where the folder should be: nothing can be written.
    private func blockWriting() throws {
        try Data().write(to: directory)
    }

    @Test func anEnteredWeight_isKeptAndForgotten_outOfBackupsAndSettings() throws {
        #expect(HealthBodyWeight.entered(memory) == nil && !HealthBodyWeight.wasAsked(memory))
        try HealthBodyWeight.enter(HealthBodyWeight.parse("64,5", unit: .kilograms), memory)
        #expect(HealthBodyWeight.entered(memory) == 64.5 && HealthBodyWeight.wasAsked(memory))
        try HealthBodyWeight.enter(66, memory)
        #expect(try memory.file.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)
        #expect(try !hasOld())
        try HealthBodyWeight.enter(HealthBodyWeight.parse("7", unit: .kilograms), memory)
        #expect(HealthBodyWeight.entered(memory) == nil && HealthBodyWeight.wasAsked(memory))
    }

    @Test func declining_keepsAWeight() throws {
        try HealthBodyWeight.enter(66, memory)
        try HealthBodyWeight.declined(memory)
        #expect(HealthBodyWeight.entered(memory) == 66)
    }

    @Test func anOldWeight_isMovedAtLaunch_andDeletedFromTheSettings() throws {
        try leaveOld(72)
        memory.moveOld()
        #expect(try !hasOld())
        #expect(try memory.file.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)
        #expect(HealthBodyWeight.entered(memory) == 72 && HealthBodyWeight.wasAsked(memory))
    }

    @Test func havingBeenAsked_isMovedWithoutAWeight() throws {
        try leaveOld(nil)
        #expect(HealthBodyWeight.wasAsked(memory) && HealthBodyWeight.entered(memory) == nil)
        #expect(try !hasOld())
    }

    @Test func aFailedMove_keepsAndUsesTheOldOne_andIsTriedAgain() throws {
        try leaveOld(72)
        try blockWriting()
        memory.moveOld()
        #expect(HealthBodyWeight.entered(memory) == 72 && HealthBodyWeight.wasAsked(memory))
        #expect(throws: (any Error).self) { try HealthBodyWeight.enter(80, memory) }
        #expect(try settings().double(forKey: "healthBodyWeightKg") == 72)

        try FileManager.default.removeItem(at: directory)
        memory.moveOld()
        #expect(try !hasOld())
        #expect(HealthBodyWeight.entered(memory) == 72)
    }

    @Test func movedOnce_aLeftoverDoesNotWinOverTheFile() throws {
        try HealthBodyWeight.enter(66, memory)
        try leaveOld(72)
        #expect(HealthBodyWeight.entered(memory) == 66)
        #expect(try !hasOld())
    }

    @Test func nothingOld_writesNoFile() {
        memory.moveOld()
        #expect(!FileManager.default.fileExists(atPath: directory.path))
    }
}
