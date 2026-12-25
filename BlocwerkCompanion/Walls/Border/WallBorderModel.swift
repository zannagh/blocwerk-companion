import Foundation
import Observation

/// The wall's border while it is drawn. The hold editor's model and session do the editing, on the border as their only
/// hold; reading and saving are done here, so that nothing the hold editor says about holds is said about the border.
@MainActor
@Observable
final class WallBorderModel {
    private(set) var phase = WallBorderPhase.loading
    private(set) var session: HoldEditorSession?
    private(set) var canEdit = false
    private(set) var isSaving = false
    /// A save got no answer: the instance may have what was sent, so saving stays possible even after an undo.
    private(set) var isUnsure = false
    var failure: String?

    @ObservationIgnored private let source: WallBorderSource
    @ObservationIgnored private let answer = WallBorderAnswer()

    init(source: WallBorderSource) {
        self.source = source
    }

    private var editor: HoldEditorModel? {
        session?.model
    }

    var border: EditedHold? {
        editor?.holds.first
    }

    var hasChanges: Bool {
        editor?.hasChanges ?? false
    }

    var canSave: Bool {
        canEdit && !isSaving && (hasChanges || isUnsure)
    }

    var canUndo: Bool {
        !isSaving && editor?.history.canUndo == true
    }

    var canRedo: Bool {
        !isSaving && editor?.history.canRedo == true
    }

    func load() async {
        guard session == nil else {
            return
        }
        do {
            let read = try await source.read()
            guard let panelId = read.panelId else {
                phase = .unavailable(WallBorderText.noPhoto)
                return
            }
            canEdit = read.canEdit
            answer.keep(read.points)
            await open(panelId)
            phase = .ready
        } catch is CancellationError {
            return
        } catch {
            phase = .unavailable(WallBorderText.loadMessage(for: error))
        }
    }

    /// Puts the web's starting line there, as one step of undo.
    func draw() {
        guard canEdit, !isSaving, let editor, border == nil else {
            return
        }
        editor.notice = nil
        editor.beginStep()
        editor.add(x: 0.5, y: 0.5)
        if let id = editor.selectedId {
            editor.change(id) {
                $0.outline = WallBorderShape.outline(WallBorderShape.start)
                $0.color = WallBorderShape.colour
            }
        }
        editor.endStep()
    }

    func remove() {
        guard canEdit, !isSaving, let session, let border else {
            return
        }
        session.endMove()
        session.model.notice = nil
        session.model.delete(border.id)
    }

    func undo() {
        session?.undo()
        pickBorder()
    }

    func redo() {
        session?.redo()
        pickBorder()
    }

    func discard() {
        editor?.discard()
        isUnsure = false
        pickBorder()
    }

    func save() async {
        guard canSave, let session else {
            return
        }
        session.endMove()
        session.model.notice = nil
        let points = border.map(WallBorderShape.points) ?? []
        guard points.count <= WallBorderShape.maxPoints else {
            failure = WallBorderText.tooMany
            return
        }
        isSaving = true
        defer { isSaving = false }
        do {
            let saved = try await source.send(points)
            canEdit = saved.canEdit
            answer.keep(saved.points)
            // Read from the answer: it becomes the saved border and ends the history.
            await session.model.load()
            pickBorder()
            isUnsure = false
            failure = nil
        } catch {
            isUnsure = isUnsure || !APIError.isRefusal(error)
            failure = WallBorderText.saveMessage(for: error)
        }
    }

    private func open(_ panelId: UUID) async {
        let answer = answer
        // The editor's own save is never asked for; see `save`.
        let holds = PanelHoldSource(load: { _ in answer.holds }, save: { _, _ in throw CancellationError() })
        let editor = HoldEditorModel(panelId: panelId, source: holds)
        await editor.load()
        let session = HoldEditorSession(model: editor, tools: nil, store: HoldLayers.store)
        session.choose(.shape)
        self.session = session
        pickBorder()
    }

    /// The border is always the picked hold, so that its points show: undo brings it back unpicked.
    private func pickBorder() {
        editor?.selectedId = border?.id
    }
}
