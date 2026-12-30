import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// After a crop no editor of that photo takes an edit until the wall was read again: before that the old photo may show
/// under holds that are placed on the new one.
@MainActor
struct HoldCroppedPanelTests {
    private let cropped = HoldCroppedPanels()
    private let panel = UUID()

    /// An editor of the cropped panel, opened as the page opens one: its holds read.
    private func opened() async -> HoldEditorSession {
        let holds = [HoldDirectionPanel.hold()]
        let model = HoldEditorModel(panelId: panel, source: PanelHoldSource(
            load: { _ in holds },
            save: { _, _ in .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: [])) }))
        let session = HoldEditorSession(model: model, tools: nil, store: UserDefaults(suiteName: UUID().uuidString)!)
        session.croppedPanels = cropped
        await session.readFirst().value
        return session
    }

    private func tapToAdd(_ session: HoldEditorSession) {
        session.choose(.add)
        session.tap(nil, at: CGPoint(x: 0.2, y: 0.2))
    }

    @Test func thePhotoOpenedAgainDuringTheReadWaitsForIt() async {
        cropped.crop(panel)
        // A, another photo, and A again: a new editor, whose holds are there before the wall is.
        let again = await opened()
        #expect(again.isLocked && !again.isUnread)
        tapToAdd(again)
        #expect(!again.model.hasChanges)

        cropped.wallRead(isSavedCopy: false)
        tapToAdd(again)
        #expect(!again.isLocked && again.model.hasChanges)
    }

    @Test func aWallThatCouldNotBeReadKeepsItLockedUntilTryingAgainWorks() async {
        let session = await opened()
        cropped.crop(panel)
        // The read fails: nothing says the wall was read.
        await session.holdForReopen(isCurrent: { true }, read: {}, open: {}).value
        #expect(session.isLocked && session.isPhotoOld && !session.isReadingChange)

        await session.holdForReopen(isCurrent: { false }, read: { cropped.wallRead(isSavedCopy: false) }, open: {}).value
        #expect(!session.isLocked)
    }

    @Test func aCopySavedOnThePhoneDoesNotUnlockIt() async {
        let session = await opened()
        cropped.crop(panel)
        cropped.wallRead(isSavedCopy: true)
        tapToAdd(session)
        #expect(session.isLocked && !session.model.hasChanges)
    }

    @Test func onTheSavedCopyNoPhotoTakesAnEditUntilTheWallIsRead() async {
        #expect(cropped.wallRead(isSavedCopy: true))
        let session = await opened()
        tapToAdd(session)
        #expect(session.isLocked && !session.model.hasChanges)

        #expect(cropped.wallRead(isSavedCopy: false))
        tapToAdd(session)
        #expect(!session.isLocked && session.model.hasChanges)
    }

    @Test func aSavedCopyAfterAReadIsNotTaken() async {
        cropped.wallRead(isSavedCopy: false)
        #expect(!cropped.wallRead(isSavedCopy: true))
        #expect(await opened().isLocked == false)
    }

    @Test func otherPhotosAreNotHeld() async {
        cropped.crop(UUID())
        #expect(await opened().isLocked == false)
    }
}
